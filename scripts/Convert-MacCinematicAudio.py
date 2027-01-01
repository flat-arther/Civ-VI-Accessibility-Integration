"""Convert a language's described cinematic audio into the Mac game's format.

Reads src/Platforms/Windows/audio/<folder> and writes mac/audio/<folder>. The
Mac game has a newer Wwise: its banks are version 140 instead of 113 and its
media are PTADPCM instead of IMA ADPCM. Both codecs hold 64 samples per channel
in 36 bytes, so sizes, lengths and timing do not change. Needs numpy only; no
game files and no Mac are required.

The shared MusicSFX banks in mac/audio lose their events when the Windows ones
have none, for the reason given in Build-LocalizedCinematicAudio.py.

    python scripts/Convert-MacCinematicAudio.py
    python scripts/Convert-MacCinematicAudio.py --check

--check writes nothing. It converts the structure of the Windows banks that
mac/audio already has and requires the Mac game's own structure, byte for byte,
then compares the decoded audio of both sets.
"""

import argparse
from concurrent.futures import ProcessPoolExecutor
import importlib.util
from pathlib import Path
import struct

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
WINDOWS = ROOT / "src/Platforms/Windows/audio"
MAC = ROOT / "mac/audio"
SPEC = importlib.util.spec_from_file_location("windows_audio", ROOT / "scripts/Build-LocalizedCinematicAudio.py")
windows = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(windows)
SOUND, ACTION, EVENT, MIXER = windows.SOUND, windows.ACTION, windows.EVENT, windows.MIXER

# PTADPCM: each nibble adds a step to the line through the two previous samples
# and picks the next step scale. Nibbles 8-15 are positive, 7-0 mirror them.
SCALES, BEAM = 12, 6
LEVELS = np.array([1, 3, 5, 7, 10, 14, 20, 28])
STEPS = np.array([[(level << scale) >> 1 for level in LEVELS.tolist()] for scale in range(SCALES)], np.int32)
NEXT = np.clip(np.arange(SCALES)[:, None] + np.array([-1, 0, 0, 0, 1, 1, 2, 2]), 0, SCALES - 1)


def nibble_table(values, sign):
    return np.concatenate([sign * values[:, ::-1], values], 1).astype(np.int32)


STEP_TABLE, NEXT_TABLE = nibble_table(STEPS, -1), nibble_table(NEXT, 1)


def mac_layout(wem):
    codec, channels, rate, _, block = struct.unpack_from("<HHIIH", wem, 20)
    if wem[:4] != b"RIFF" or codec != 0x8311 or block != 36 * channels or wem[56:60] != b"data":
        raise ValueError("Unexpected Mac WEM format")
    return channels, rate, 64


def decode(wem):
    channels, rate, start = mac_layout(wem)
    blocks = np.frombuffer(wem, np.uint8, offset=start).reshape(-1, 36)
    output = np.empty((len(blocks), 64), np.int32)
    output[:, :2] = blocks[:, :4].copy().view("<i2")
    scale = blocks[:, 4].astype(np.int32)
    nibbles = np.stack([blocks[:, 5:] & 15, blocks[:, 5:] >> 4], 2).reshape(-1, 62)
    for sample in range(62):
        nibble = nibbles[:, sample]
        output[:, sample + 2] = np.clip(
            2 * output[:, sample + 1] - output[:, sample] + STEP_TABLE[scale, nibble], -32768, 32767)
        scale = NEXT_TABLE[scale, nibble]
    return output.astype(np.int16).reshape(-1, channels, 64).transpose(0, 2, 1).reshape(-1, channels), rate


def encode_blocks(target):
    """Encode rows of 64 samples with a beam search over the nibbles."""
    target = target.astype(np.int32)
    rows = np.arange(len(target))[:, None]
    # Start one state at every scale; the search keeps the best ones.
    scale = np.tile(np.arange(SCALES, dtype=np.int32), (len(target), 1))
    first = scale.copy()
    older = np.repeat(target[:, :1], SCALES, 1)
    newer = np.repeat(target[:, 1:2], SCALES, 1)
    error = np.zeros(scale.shape, np.float32)
    history = np.zeros((62, len(target), BEAM), np.uint8)
    parents = np.zeros((62, len(target), BEAM), np.uint8)
    for sample in range(62):
        line = 2 * newer - older
        wanted = target[:, sample + 2, None] - line
        ratio = np.abs(wanted) * np.ldexp(np.float32(2), -scale)
        level = np.zeros(scale.shape, np.int32)
        for limit in (2, 4, 6, 8.5, 12, 17, 24):
            level += ratio > limit
        options = np.stack([level, np.maximum(level - 1, 0), np.minimum(level + 1, 7)], 2)
        nibble = np.where(wanted[:, :, None] < 0, 7 - options, 8 + options)
        value = np.clip(line[:, :, None] + STEP_TABLE[scale[:, :, None], nibble], -32768, 32767)
        cost = error[:, :, None] + (target[:, sample + 2, None, None] - value).astype(np.float32) ** 2
        cost[:, :, 1][level == 0] = np.inf  # The clamped option repeats the first.
        cost[:, :, 2][level == 7] = np.inf
        flat = cost.reshape(len(target), -1)
        pick = np.argpartition(flat, BEAM - 1, axis=1)[:, :BEAM]
        parent = pick // 3
        error = flat[rows, pick]
        nibble = nibble.reshape(len(target), -1)[rows, pick]
        older, newer = newer[rows, parent], value.reshape(len(target), -1)[rows, pick]
        scale = NEXT_TABLE[scale[rows, parent], nibble]
        first = first[rows, parent]
        history[sample], parents[sample] = nibble, parent
    result = np.zeros((len(target), 36), np.uint8)
    line = np.arange(len(target))
    state = error.argmin(1)
    result[:, :4] = target[:, :2].astype("<i2").view(np.uint8)
    result[:, 4] = first[line, state]
    for sample in range(61, -1, -1):
        result[:, 5 + sample // 2] |= history[sample][line, state] << (4 * (sample & 1))
        state = parents[sample][line, state]
    return result


def convert_media(wem, pool):
    channels, _, start, _ = windows.wem_layout(wem)
    mask = struct.unpack_from("<I", wem, 40)[0]
    if start != 64 or channels != bin(mask).count("1"):
        raise ValueError("Unexpected Windows WEM header")
    samples = windows.decode(wem)[0]
    blocks = samples.reshape(-1, 64, channels).transpose(0, 2, 1).reshape(-1, 64)
    encoded = np.concatenate(list(pool.map(encode_blocks, np.array_split(blocks, len(blocks) // 8000 + 1))))
    header = bytearray(wem[:64])
    struct.pack_into("<H", header, 20, 0x8311)
    struct.pack_into("<I", header, 40, mask << 12 | 1 << 8 | channels)
    result = bytes(header) + encoded.tobytes()
    if len(result) != len(wem):
        raise ValueError("Encoded length differs from the original")
    return result, windows.signal_to_noise(samples, decode(result)[0])


# Banks. Only the object layouts these banks use are known; others are refused.
PROPERTIES = {0x00: 0x00, 0x04: 0x04, 0x21: 0x06}
ACTION_PROPERTIES = {0x0F: 0x10}
NODE_TAILS = {bytes.fromhex(old): bytes.fromhex(new) for old, new in (
    ("c000000100000000000000000000", "00000000000000010000000000000000"),
    ("c000040101000000000000000000", "00000000000004010000000000000000"),
    ("c0000c0101000000000000000000", "0000000000000c010100000000000000"),
    ("c300000100000000000000000000", "0308000000000000010000000000000000"))}


def convert_properties(body, position, names):
    count = body[position]
    end = position + 1 + 5 * count
    names = bytes(names[name] for name in body[position + 1:position + 1 + count])
    return bytes([count]) + names + body[position + 1 + count:end], end


def convert_object(kind, body):
    if kind == EVENT:
        count = struct.unpack_from("<I", body, 4)[0]
        if count > 127:
            raise ValueError("Event with too many actions")
        return body[:4] + bytes([count]) + body[8:]
    if kind == ACTION:
        if body[5] == 4:
            return body
        properties, end = convert_properties(body, 11, ACTION_PROPERTIES)
        ranged, curve, rest = body[end], body[end + 1], body[end + 2:]
        if body[5] != 1 or ranged or rest != bytes(4):
            raise ValueError("Unknown action layout")
        return body[:11] + properties + bytes([0, curve, 6, 0])
    if kind not in (SOUND, MIXER):
        raise ValueError(f"Unknown object type {kind}")
    start = 18 if kind == SOUND else 4
    if body[start:start + 3] != bytes(3):
        raise ValueError("Object with effects")
    properties, end = convert_properties(body, start + 12, PROPERTIES)
    tail = body[end + 1:end + 15]
    children = body[end + 15:]
    if body[end] or tail not in NODE_TAILS or bool(children) != (kind == MIXER):
        raise ValueError("Unknown object layout")
    return body[:start] + bytes(5) + body[start + 3:start + 12] + properties + b"\0" + NODE_TAILS[tail] + children


def write_bank(path, chunks, objects, media, language):
    """Write a version 140 bank whose media start at a multiple of 16."""
    index, data = b"", b""
    for media_id in sorted(media):
        data += bytes(-len(data) % 16)
        index += struct.pack("<III", media_id, len(data), len(media[media_id]))
        data += media[media_id]
    bank_id, project = (struct.unpack_from("<I", chunks[b"BKHD"], at)[0] for at in (4, 16))
    header = struct.pack("<IIIII", 140, bank_id, language, 16, project)
    result = {}
    if media:
        header += bytes(4 + (-(8 + 8 + len(index) + 8 + len(header) + 4)) % 16)
        result = {b"DIDX": index, b"DATA": data}
    else:
        header += bytes(4)
    result = {b"BKHD": header, **result, b"HIRC": struct.pack("<I", len(objects)) + b"".join(
        struct.pack("<BI", kind, len(body)) + body for kind, body in objects), b"STID": chunks[b"STID"]}
    if set(chunks) != set(result):
        raise ValueError(f"Unexpected bank sections: {sorted(chunks)}")
    encoded = b"".join(tag + struct.pack("<I", len(value)) + value for tag, value in result.items())
    if path:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(encoded)
    return encoded


def language_id(folder):
    """Hash a language folder name as Wwise does; shared banks use SFX."""
    value = 2166136261
    for byte in folder.lower().encode():
        value = (value * 16777619 & 0xFFFFFFFF) ^ byte
    return value


def read_mac_bank(path):
    """Read a version 140 bank with the reader made for version 113."""
    data = path.read_bytes()
    chunks, position = {}, 0
    while position < len(data):
        size = struct.unpack_from("<I", data, position + 4)[0]
        chunks[data[position:position + 4]] = data[position + 8:position + 8 + size]
        position += 8 + size
    if struct.unpack_from("<I", chunks[b"BKHD"])[0] != 140:
        raise ValueError(f"Unsupported bank {path}")
    objects, position = [], 4
    while position < len(chunks[b"HIRC"]):
        kind, size = struct.unpack_from("<BI", chunks[b"HIRC"], position)
        objects.append((kind, chunks[b"HIRC"][position + 5:position + 5 + size]))
        position += 5 + size
    media = {entry[0]: chunks[b"DATA"][entry[1]:entry[1] + entry[2]]
             for entry in struct.iter_unpack("<III", chunks.get(b"DIDX", b""))}
    return chunks, objects, media


def convert_folder(folder, pool):
    source, target = WINDOWS / folder, MAC / folder
    target.mkdir(parents=True, exist_ok=True)
    streams = {}
    for path in sorted(source.glob("*.wem")):
        streams[int(path.stem)], noise = convert_media(path.read_bytes(), pool)
        (target / path.name).write_bytes(streams[int(path.stem)])
        print(f"{folder}/{path.name}: {noise:.1f} dB", flush=True)
    for path in sorted(source.glob("*.bnk")):
        chunks, objects, media = windows.read_bank(path)
        converted = {}
        for media_id, wem in media.items():
            if media_id in streams:
                converted[media_id] = streams[media_id][:len(wem)]
            else:
                converted[media_id], noise = convert_media(wem, pool)
                print(f"{folder}/{path.name} {media_id}: {noise:.1f} dB", flush=True)
        write_bank(target / path.name, chunks, [(kind, convert_object(kind, body)) for kind, body in objects],
                   converted, language_id(folder))


def strip_shared_events():
    for path in sorted(MAC.glob("*.bnk")):
        if any(kind == EVENT for kind, _ in windows.read_bank(WINDOWS / path.name)[1]):
            continue
        chunks, objects, media = read_mac_bank(path)
        if windows.without_events(objects) != objects:
            write_bank(path, chunks, windows.without_events(objects), media, language_id("SFX"))
            print(f"{path.name}: events removed")


def stream_noise(relative):
    if not (MAC / relative).exists():
        return None
    original, converted = (WINDOWS / relative).read_bytes(), (MAC / relative).read_bytes()
    if len(original) != len(converted):
        return 0.0
    return windows.signal_to_noise(windows.decode(original)[0], decode(converted)[0])


def check(pool):
    failures = 0
    for path in sorted(MAC.rglob("*.bnk")):
        relative = path.relative_to(MAC)
        folder = relative.parent.name or "SFX"
        chunks, objects, media = windows.read_bank(WINDOWS / relative)
        _, _, mac_media = read_mac_bank(path)
        expected = path.read_bytes()
        same = {key: len(value) for key, value in media.items()} == {key: len(value) for key, value in mac_media.items()}
        built = same and write_bank(None, chunks, [(kind, convert_object(kind, body)) for kind, body in objects],
                                    mac_media, language_id(folder))
        streamed = all((path.parent / f"{key}.wem").read_bytes().startswith(value) for key, value in mac_media.items()
                       if (path.parent / f"{key}.wem").exists())
        failures += built != expected or not streamed
        print(f"{relative}: {'identical structure' if built == expected and streamed else 'DIFFERENT'}")
        for key in media:
            if not (path.parent / f"{key}.wem").exists():
                noise = windows.signal_to_noise(windows.decode(media[key])[0], decode(mac_media[key])[0])
                failures += noise < 20
                print(f"{relative} {key}: {noise:.1f} dB")
    streams = sorted(path.relative_to(WINDOWS) for path in WINDOWS.rglob("*.wem"))
    for relative, noise in zip(streams, pool.map(stream_noise, streams)):
        failures += noise is None or noise < 20
        print(f"{relative}: {'missing' if noise is None else f'{noise:.1f} dB'}", flush=True)
    listed = {path.relative_to(WINDOWS) for path in WINDOWS.rglob("*.*")}
    if listed != {path.relative_to(MAC) for path in MAC.rglob("*.*")}:
        failures += 1
        print("The two folders do not hold the same files")
    raise SystemExit(f"{failures} problems" if failures else 0)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--folder", default="Spanish(Spain)", help="language folder to convert")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    with ProcessPoolExecutor(6 if args.check else None) as pool:
        if args.check:
            check(pool)
        convert_folder(args.folder, pool)
    strip_shared_events()


if __name__ == "__main__":
    main()
