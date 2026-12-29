"""Build described cinematic audio and Wwise banks for a spoken language.

Mixes the description recordings in scripts/cinematic-audio/<locale> into the
game's own voice tracks and ducks a copy of its music and effects under them.
Needs numpy and FFmpeg. Media are encoded here, so Wwise is not required.
The game installation is only read.

The English assets duck the shared music and effects tracks. Another language
needs its own timing, so its speech bank carries its own music and effects
sound, and its copy of the play and stop events targets that sound. Every
cinematic event is defined in both banks and Wwise keeps the first definition
it loads. The shared MusicSFX banks therefore lose their copy of the events,
which leaves the definition in the spoken language's bank.

    python scripts/Build-LocalizedCinematicAudio.py --game-root <Civ VI folder>
"""

import argparse
import json
from pathlib import Path
import struct
import subprocess

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "src/Platforms/Windows/audio"
# key: (pack, bank stem, original music id, start of voices to duck, end)
MOVIES = {
    "base_intro": ("Base", "Cinematic_Intro", 217506807, (60, 1000)),
    "tut_intro": ("Base", "Cinematic_Tutorials", 658952642, None),
    "tut_outro": ("Base", "Cinematic_Tutorials", 624257274, None),
    "culture": ("Base", "Cinematics_Endgame", 858914778, None),
    "defeat": ("Base", "Cinematics_Endgame", 856351109, None),
    "domination": ("Base", "Cinematics_Endgame", 1003758460, None),
    "religion": ("Base", "Cinematics_Endgame", 647999551, None),
    "science": ("Base", "Cinematics_Endgame", 43049752, None),
    "time": ("Base", "Cinematics_Endgame", 599094822, None),
    "xp1_intro": ("DLC/Expansion1", "XP1_Cinematic_Intro", 758215605, (78, 81.6)),
    "xp2_intro": ("DLC/Expansion2", "XP2_Cinematic_Intro", 957103901, None),
    "diplomatic": ("DLC/Expansion2", "XP2_Cinematics_Endgame", 824760546, None),
    "climate": ("DLC/GranColombia_Maya", "XP3_DLC1_Cinematics_Endgame", 850088184, None),
}
LANGUAGES = {
    "es_ES": ("Spanish(Spain)", {
        "base_intro": 86570354, "tut_intro": 661782760, "tut_outro": 622765267,
        "culture": 789796729, "defeat": 290351078, "domination": 1029404746,
        "religion": 74758561, "science": 815961315, "time": 772769799,
        "xp1_intro": 347418041, "xp2_intro": 1070026399, "diplomatic": 790221192,
        "climate": 574758139}),
}
SOUND, ACTION, EVENT, MIXER = 2, 3, 4, 7
DUCK_DB = 18
STEP_INDEX = np.array([-1, -1, -1, -1, 2, 4, 6, 8] * 2)
STEPS = np.array([
    7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66,
    73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449,
    494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272,
    2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442,
    11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767])


# Wwise IMA ADPCM: 36 bytes per channel hold 64 samples, the first one raw.

def wem_layout(wem):
    """Return channels, rate and the offset and size of the sample data."""
    assert wem[:4] == b"RIFF" and wem[8:12] == b"WAVE"
    position, form = 12, None
    while position < len(wem):
        tag, size = wem[position:position + 4], struct.unpack_from("<I", wem, position + 4)[0]
        if tag == b"fmt ":
            form = struct.unpack_from("<HHIIHH", wem, position + 8)
        if tag == b"data":
            codec, channels, rate, _, block, bits = form
            if (codec, block, bits) != (2, 36 * channels, 4) or position + 8 + size != len(wem):
                raise ValueError("Unexpected WEM format")
            return channels, rate, position + 8, size
        position += 8 + size
    raise ValueError("WEM without data")


def step_delta(step, nibble):
    delta = (step >> 3) + (nibble & 1) * (step >> 2) + ((nibble >> 1) & 1) * (step >> 1) \
        + ((nibble >> 2) & 1) * step
    return np.where(nibble & 8, -delta, delta)


def decode(wem):
    channels, rate, start, size = wem_layout(wem)
    blocks = np.frombuffer(wem, np.uint8, size, start).reshape(-1, 36)
    value = blocks[:, :2].copy().view("<i2")[:, 0].astype(np.int64)
    index = np.clip(blocks[:, 2].astype(np.int64), 0, 88)
    nibbles = np.stack([blocks[:, 4:] & 15, blocks[:, 4:] >> 4], 2).reshape(-1, 64).astype(np.int64)
    output = np.empty((len(blocks), 64), np.int16)
    output[:, 0] = value
    for sample in range(63):
        nibble = nibbles[:, sample]
        value = np.clip(value + step_delta(STEPS[index], nibble), -32768, 32767)
        index = np.clip(index + STEP_INDEX[nibble], 0, 88)
        output[:, sample + 1] = value
    return output.reshape(-1, channels, 64).transpose(0, 2, 1).reshape(-1, channels), rate


def encode_blocks(target):
    """Encode rows of 64 samples, keeping the best of several start steps."""
    slope = np.abs(np.diff(target[:, :9], axis=1)).mean(1)
    guess = np.searchsorted(STEPS, slope)
    best = np.full(len(target), np.inf)
    result = np.zeros((len(target), 36), np.uint8)
    for offset in (-6, -2, 2, 6, 11):
        start = np.clip(guess + offset, 0, 88)
        index, value = start.copy(), target[:, 0].copy()
        nibbles = np.zeros((len(target), 64), np.int64)
        error = np.zeros(len(target))
        for sample in range(63):
            step, difference = STEPS[index], target[:, sample + 1] - value
            nibble = np.minimum(np.abs(difference) * 4 // step, 7) | np.where(difference < 0, 8, 0)
            value = np.clip(value + step_delta(step, nibble), -32768, 32767)
            index = np.clip(index + STEP_INDEX[nibble], 0, 88)
            nibbles[:, sample] = nibble
            error += (target[:, sample + 1] - value).astype(np.float64) ** 2
        better = error < best
        best[better] = error[better]
        result[better, :2] = target[better, :1].astype("<i2").view(np.uint8).reshape(-1, 2)
        result[better, 2] = start[better]
        result[better, 4:] = (nibbles[better, 0::2] | nibbles[better, 1::2] << 4)
    return result


def encode(samples, original):
    """Encode into the original's container, so format and length are kept."""
    channels, _, start, size = wem_layout(original)
    rows = samples.astype(np.int64).reshape(-1, 64, channels).transpose(0, 2, 1).reshape(-1, 64)
    data = np.concatenate([encode_blocks(part) for part in np.array_split(rows, len(rows) // 60000 + 1)])
    if data.nbytes != size:
        raise ValueError("Encoded length differs from the original")
    return original[:start] + data.tobytes()


# Banks

def read_bank(path):
    data, position, chunks = path.read_bytes(), 0, []
    while position < len(data):
        size = struct.unpack_from("<I", data, position + 4)[0]
        chunks.append((data[position:position + 4], data[position + 8:position + 8 + size]))
        position += 8 + size
    bank = dict(chunks)
    if len(bank) != len(chunks) or struct.unpack_from("<I", bank[b"BKHD"])[0] != 113:
        raise ValueError(f"Unsupported bank {path}")
    count, position, objects = struct.unpack_from("<I", bank[b"HIRC"])[0], 4, []
    for _ in range(count):
        kind, size = struct.unpack_from("<BI", bank[b"HIRC"], position)
        objects.append((kind, bank[b"HIRC"][position + 5:position + 5 + size]))
        position += 5 + size
    media = {}
    for entry in struct.iter_unpack("<III", bank.get(b"DIDX", b"")):
        media[entry[0]] = bank[b"DATA"][entry[1]:entry[1] + entry[2]]
    return bank, objects, media


def write_bank(path, bank, objects, media):
    chunks = {b"BKHD": bank[b"BKHD"]}
    if media:
        index, data = b"", b""
        for media_id in sorted(media):
            data += bytes(-len(data) % 16)
            index += struct.pack("<III", media_id, len(data), len(media[media_id]))
            data += media[media_id]
        # Wwise needs the media at a file offset that is a multiple of 16.
        header = 8 + 8 + len(index) + 8
        fields = bank[b"BKHD"][:20]
        chunks[b"BKHD"] = fields + bytes(4 + (-(header + len(fields) + 4)) % 16)
        chunks[b"DIDX"], chunks[b"DATA"] = index, data
    chunks[b"HIRC"] = struct.pack("<I", len(objects)) + b"".join(
        struct.pack("<BI", kind, len(body)) + body for kind, body in objects)
    chunks.update({tag: value for tag, value in bank.items() if tag not in (b"BKHD", b"DIDX", b"DATA", b"HIRC")})
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"".join(tag + struct.pack("<I", len(value)) + value for tag, value in chunks.items()))


def object_id(body):
    return struct.unpack_from("<I", body)[0]


def sound_fields(body):
    """Return stream type, media id, in-memory size and the language flag."""
    plugin, stream, media_id, size, flags = struct.unpack_from("<IBIIB", body, 4)
    if plugin != 0x00020001:
        raise ValueError("Unexpected sound codec")
    return stream, media_id, size, flags


def new_id(name):
    value = 2166136261
    for byte in name.lower().encode():
        value = (value * 16777619 & 0xFFFFFFFF) ^ byte
    return value & 0x3FFFFFFF


def without_events(objects):
    return [item for item in objects if item[0] not in (ACTION, EVENT)]


def localize_bank(locale, speech_objects, music_objects, bank_id):
    """Give a speech bank its own music sounds and point its events at them."""
    clones = without_events(music_objects)
    if {kind for kind, _ in clones} != {SOUND, MIXER}:
        raise ValueError("Unexpected music hierarchy")
    names = {object_id(body): new_id(f"cai_{locale}_{bank_id}_{object_id(body)}") for _, body in clones}
    media_names = {}
    cloned = []
    for kind, body in clones:
        body = bytearray(body)
        if kind == SOUND:
            media_id = sound_fields(body)[1]
            media_names[media_id] = new_id(f"cai_{locale}_media_{media_id}")
            struct.pack_into("<I", body, 9, media_names[media_id])
            body[17] |= 1  # Language folder.
        for old, new in names.items():
            body = body.replace(struct.pack("<I", old), struct.pack("<I", new))
        cloned.append((kind, bytes(body)))
    retargeted = 0
    result = [item for item in speech_objects if item[0] not in (ACTION, EVENT)] + cloned
    for kind, body in speech_objects:
        if kind == ACTION and struct.unpack_from("<I", body, 6)[0] in names:
            body = bytearray(body)
            struct.pack_into("<I", body, 6, names[struct.unpack_from("<I", body, 6)[0]])
            if body[5] == 4:  # Play actions also name the bank of their target.
                struct.pack_into("<I", body, len(body) - 4, bank_id)
            body = bytes(body)
            retargeted += 1
        if kind in (ACTION, EVENT):
            result.append((kind, body))
    sounds = sum(kind == SOUND for kind, _ in clones)
    if retargeted != 2 * sounds:
        raise ValueError(f"Expected {2 * sounds} music actions, found {retargeted}")
    return result, media_names, set(names.values())


# Mixing

def recording(path, rate, frames):
    result = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(rate),
                             "-f", "f32le", "-"], capture_output=True, check=True)
    samples = np.frombuffer(result.stdout, "<f4")
    if len(samples) > frames:
        if np.abs(samples[frames:]).max() > 1e-3:
            raise ValueError(f"{path.name} is longer than the movie's audio")
        samples = samples[:frames]
    return np.pad(samples, (0, frames - len(samples)))


def duck_envelope(path, rate, frames):
    """Lower by 18 dB from 100 ms before each phrase until 560 ms after it."""
    result = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", "48000",
                             "-f", "f32le", "-"], capture_output=True, check=True)
    samples = np.frombuffer(result.stdout, "<f4")
    samples = np.pad(samples, (0, -len(samples) % 480)).reshape(-1, 480)
    active = np.flatnonzero(np.sqrt((samples ** 2).mean(1)) > np.sqrt((samples ** 2).mean()) * 0.03)
    phrases = []
    for window in active:
        if phrases and window - phrases[-1][1] <= 50:
            phrases[-1][1] = window + 1
        else:
            phrases.append([window, window + 1])
    times, floor = np.arange(frames) / rate, 10 ** (-DUCK_DB / 20)
    gain = np.ones(frames)
    for start, end in ((a / 100, b / 100) for a, b in phrases):
        gain = np.minimum(gain, np.interp(times, [start - 0.1, start, end + 0.16, end + 0.56],
                                          [1, floor, floor, 1]))
    return gain, len(phrases)


def to_pcm(samples, name):
    peak = np.abs(samples).max()
    if peak > 32767:
        over = int((np.abs(samples).max(axis=1) > 32767).sum())
        print(f"  {name}: peak {20 * np.log10(peak / 32767):+.2f} dB, {over} frames limited")
    return np.clip(np.round(samples), -32768, 32767).astype(np.int16)


def original_media(folder, media_id, media):
    path = folder / f"{media_id}.wem"
    return path.read_bytes() if path.exists() else media[media_id]


def signal_to_noise(reference, result):
    noise = np.sqrt(((reference.astype(float) - result) ** 2).mean())
    return 20 * np.log10(np.sqrt((reference.astype(float) ** 2).mean()) / max(noise, 1e-9))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--game-root", required=True, type=Path)
    parser.add_argument("--locale", default="es_ES", choices=LANGUAGES)
    args = parser.parse_args()
    folder, voices = LANGUAGES[args.locale]
    recordings = ROOT / "scripts/cinematic-audio" / args.locale

    used = set()
    for path in args.game_root.glob("**/Platforms/Windows/audio/**/*.bnk"):
        try:
            used.update(object_id(body) for _, body in read_bank(path)[1])
        except (KeyError, ValueError):
            continue
    report = {}
    for stem in dict.fromkeys(movie[1] for movie in MOVIES.values()):
        keys = [key for key, movie in MOVIES.items() if movie[1] == stem]
        audio = args.game_root / MOVIES[keys[0]][0] / "Platforms/Windows/audio"
        speech_bank, speech_objects, speech_media = read_bank(audio / folder / f"{stem}_Speech.bnk")
        _, music_objects, music_media = read_bank(audio / f"{stem}_MusicSFX.bnk")
        events = [item for item in music_objects if item[0] in (ACTION, EVENT)]
        # Removing the shared copy is only safe while every language has it.
        for language in sorted(path.parent for path in audio.glob(f"*/{stem}_Speech.bnk")):
            other = read_bank(language / f"{stem}_Speech.bnk")[1]
            if [item for item in other if item[0] in (ACTION, EVENT)] != events:
                raise ValueError(f"{language.name} defines different events in {stem}")
        bank_id = struct.unpack_from("<I", speech_bank[b"BKHD"], 4)[0]
        objects, media_names, created = localize_bank(args.locale, speech_objects, music_objects, bank_id)
        if created & used:
            raise ValueError("New object id already used by the game")
        used |= created

        built = {}
        for key in keys:
            source = recordings / f"{key}.flac"
            voice_wem = original_media(audio / folder, voices[key], speech_media)
            music_wem = original_media(audio, MOVIES[key][2], music_media)
            voice, rate = decode(voice_wem)
            description = recording(source, rate, len(voice)) * 32767
            mixed = voice.astype(np.float64)
            if MOVIES[key][3]:
                gain = duck_envelope(source, rate, len(voice))[0]
                first, last = (int(limit * rate) for limit in MOVIES[key][3])
                mixed[first:last] *= gain[first:last, None]
            if voice.shape[1] == 6:
                mixed[:, 2] += description / np.sqrt(0.5)  # Center, as heard in stereo.
            else:
                mixed += description[:, None]
            music, music_rate = decode(music_wem)
            gain, phrases = duck_envelope(source, music_rate, len(music))
            results = {}
            for name, target, wem, media_id in (
                    ("voice", mixed, voice_wem, voices[key]),
                    ("music", music * gain[:, None], music_wem, media_names[MOVIES[key][2]])):
                target = to_pcm(target, f"{key} {name}")
                encoded = encode(target, wem)
                results[name] = round(signal_to_noise(target, decode(encoded)[0]), 1)
                built[media_id] = encoded
            report[key] = {"phrases": phrases, "encoding_snr_db": results}
            print(key, report[key], flush=True)

        cached = {}
        for kind, body in objects:
            if kind != SOUND:
                continue
            stream, media_id, size, _ = sound_fields(body)
            if stream != 2:  # Cached opening (1) or complete media (0).
                cached[media_id] = built[media_id][:size]
            if stream:
                path = OUTPUT / folder / f"{media_id}.wem"
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(built[media_id])
        write_bank(OUTPUT / folder / f"{stem}_Speech.bnk", speech_bank, objects, cached)
        shared = OUTPUT / f"{stem}_MusicSFX.bnk"
        bank, shared_objects, media = read_bank(shared)
        if len(without_events(shared_objects)) != len(shared_objects):
            write_bank(shared, bank, without_events(shared_objects), media)
    print(json.dumps(report))


if __name__ == "__main__":
    main()
