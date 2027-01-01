"""Build described copies of the two Gathering Storm victory movies.

Mixes the description recordings in scripts/cinematic-audio/<locale> into the
soundtrack inside each Bink 2 movie. The soundtrack is encoded here and put in
place of the original one, packet by packet with the same timing, and the
compressed video is copied unchanged, so RAD Video Tools is not required.
Needs numpy and FFmpeg. The game installation is only read.

    python scripts/Build-LocalizedCinematicMovies.py --game-root <Civ VI folder>
"""

import argparse
import importlib.util
from pathlib import Path
import struct
import subprocess

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
SOURCE = "DLC/Expansion2/Platforms/Windows/Movies"
OUTPUT = ROOT / "src/Platforms/Windows/Movies"
FRAME, OVERLAP, RATE, CHANNELS = 2048, 128, 48000, 2
HOP = FRAME - OVERLAP
BLOCK_BYTES = HOP * CHANNELS * 2
CRITICAL = [100, 200, 300, 400, 510, 630, 770, 920, 1080, 1270, 1480, 1720, 2000, 2320, 2700,
            3150, 3700, 4400, 5300, 6400, 7700, 9500, 12000, 15500, 24500]
# The most bytes per block in the game's own two movies.
PACKET_LIMIT = 28160 // 19
RUN_LENGTHS = [2, 3, 4, 5, 6, 8, 9, 10, 11, 12, 13, 14, 15, 16, 32, 64]


def band_edges():
    half = (RATE + 1) // 2
    count = 1
    while count < 25 and half > CRITICAL[count - 1]:
        count += 1
    return [2] + [(CRITICAL[i - 1] * FRAME // half) & ~1 for i in range(1, count)] + [FRAME]


BANDS = band_edges()


class Bits:
    """Little-endian bit writer."""

    def __init__(self):
        self.values, self.widths = [], []

    def put(self, value, width):
        self.values.append(int(value))
        self.widths.append(width)

    def data(self):
        total, position = 0, 0
        out = bytearray()
        for value, width in zip(self.values, self.widths):
            total |= value << position
            position += width
            while position >= 32:
                out += struct.pack("<I", total & 0xFFFFFFFF)
                total >>= 32
                position -= 32
        if position:
            out += struct.pack("<I", total)
        return bytes(out)


def put_float(bits, value):
    """Write a 29-bit float: exponent, 23-bit mantissa and sign."""
    magnitude = abs(float(value))
    power = 0
    while power < 31 and round(magnitude * 2 ** (23 - power)) >= 1 << 23:
        power += 1
    bits.put(power, 5)
    bits.put(min(round(magnitude * 2 ** (23 - power)), (1 << 23) - 1), 23)
    bits.put(value < 0, 1)


def encode_block(bits, spectrum, step_scale):
    """Encode one channel's DCT coefficients, in the decoder's own units."""
    put_float(bits, spectrum[0])
    put_float(bits, spectrum[1])
    levels = np.zeros(FRAME, np.int64)
    for low, high in zip(BANDS, BANDS[1:]):
        part = spectrum[low:high]
        wanted = max((part ** 2).mean() ** 0.25 * step_scale, np.abs(part).max() / 32000, 1.0)
        index = int(np.clip(np.ceil(np.log(wanted) / 0.15289164787221953823), 0, 95))
        bits.put(index, 8)
        levels[low:high] = np.round(part / np.exp(index * 0.15289164787221953823))
    # Eight levels at a time share a bit width, and runs of equal widths merge.
    groups = [levels[start:start + 8] for start in range(2, FRAME, 8)]
    widths = [int(np.abs(group).max()).bit_length() for group in groups]
    position = 0
    while position < len(groups):
        width, same = widths[position], 1
        while position + same < len(groups) and widths[position + same] == width:
            same += 1
        # A run may pass the end of the block, where the decoder stops anyway.
        if width == 0 and position + same == len(groups):
            code = next(code for code, length in enumerate(RUN_LENGTHS) if length >= min(same, 64))
        else:
            code = max((code for code, length in enumerate(RUN_LENGTHS) if length <= same), default=None)
        bits.put(code is not None, 1)
        if code is not None:
            bits.put(code, 4)
        bits.put(width, 4)
        run = 1 if code is None else RUN_LENGTHS[code]
        if width:
            for level in np.concatenate(groups[position:position + run]):
                bits.put(abs(level), width)
                if level:
                    bits.put(level < 0, 1)
        position += run


def dct(samples):
    """DCT-II scaled so that the decoder's inverse returns the samples."""
    order = np.concatenate([samples[::2], samples[::-1][::2]])
    turned = np.fft.fft(order) * np.exp(-1j * np.pi * np.arange(FRAME) / (2 * FRAME))
    return turned.real


def encode_packet(samples, first_block, blocks, unit, step_scale):
    out = struct.pack("<I", blocks * BLOCK_BYTES)
    for block in range(first_block, first_block + blocks):
        bits = Bits()
        bits.put(0, 2)
        for channel in range(CHANNELS):
            window = samples[block * HOP:block * HOP + FRAME, channel]
            spectrum = dct(window) * unit
            encode_block(bits, spectrum, step_scale)
        out += bits.data()  # Every block ends on a 32-bit boundary.
    return out


def read_movie(path):
    data = path.read_bytes()
    signature, size, frames, _, _, _, _, _, _, _, tracks = struct.unpack_from("<4s10I", data)
    if signature != b"KB2g" or size + 8 != len(data) or tracks != 1:
        raise ValueError("Unexpected movie format")
    index = 56
    offsets = struct.unpack_from(f"<{frames + 1}I", data, index)
    if offsets[0] & ~1 != index + 4 * (frames + 1) or offsets[-1] & ~1 != len(data):
        raise ValueError("Unexpected frame index")
    packets = []
    for start, end in zip(offsets, offsets[1:]):
        start, end = start & ~1, end & ~1
        audio = struct.unpack_from("<I", data, start)[0]
        packets.append((data[start + 4:start + 4 + audio], data[start + 4 + audio:end]))
    return data, offsets, packets


def write_movie(path, data, offsets, packets):
    frames = len(packets)
    body = [struct.pack("<I", len(audio)) + audio + video for audio, video in packets]
    if any(len(frame) % 4 for frame in body):
        raise ValueError("Frames must stay 32-bit aligned")
    header, position = bytearray(data[:offsets[0] & ~1]), offsets[0] & ~1
    for number, frame in enumerate(body):
        struct.pack_into("<I", header, 56 + 4 * number, position | offsets[number] & 1)
        position += len(frame)
    struct.pack_into("<I", header, 56 + 4 * frames, position | offsets[-1] & 1)
    struct.pack_into("<I", header, 4, position - 8)
    struct.pack_into("<I", header, 12, max(map(len, body)))
    path.write_bytes(bytes(header) + b"".join(body))


def decode(path, channels=CHANNELS):
    result = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-vn", "-ac", str(channels),
                             "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True)
    if result.stderr:
        raise ValueError(result.stderr.decode())
    return np.frombuffer(result.stdout, "<f4").reshape(-1, channels).astype(np.float64)


def calibrate(samples, packets, data, offsets, scratch):
    """Find the decoder's scale by encoding with a unit scale once."""
    trial = [(encode_packet(samples, 0, 19, 1000.0, 0.5) if number == 0 else b"", video)
             for number, (_, video) in enumerate(packets[:1])] + [(b"", video) for _, video in packets[1:]]
    write_movie(scratch, data, offsets, trial)
    result = decode(scratch)
    length = min(len(result), 18 * HOP)
    scale = (result[:length] * samples[:length]).sum() / (samples[:length] ** 2).sum()
    return 1000.0 / scale


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--game-root", required=True, type=Path)
    parser.add_argument("--locale", default="es_ES")
    parser.add_argument("--movie", choices=("BlackDeath", "WarMachine"), action="append")
    args = parser.parse_args()
    spec = importlib.util.spec_from_file_location("cinematic_audio", ROOT / "scripts/Build-LocalizedCinematicAudio.py")
    audio = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(audio)
    recordings = ROOT / "scripts/cinematic-audio" / args.locale

    for name in args.movie or ("BlackDeath", "WarMachine"):
        original = args.game_root / SOURCE / f"XP2Victory_{name}.bk2"
        data, offsets, packets = read_movie(original)
        counts = [struct.unpack_from("<I", packet)[0] if packet else 0 for packet, _ in packets]
        if any(count % BLOCK_BYTES for count in counts):
            raise ValueError("Unexpected audio packet length")
        blocks = sum(counts) // BLOCK_BYTES
        bed = decode(original)
        frames = max(len(bed), blocks * HOP) + FRAME
        bed = np.pad(bed, ((0, frames - len(bed)), (0, 0)))
        source = recordings / f"{name}.flac"
        gain, phrases = audio.duck_envelope(source, RATE, frames)
        mixed = np.clip(bed * gain[:, None] + audio.recording(source, RATE, frames)[:, None], -1, 1)

        target = OUTPUT / f"CAI_{name}_{args.locale}.bk2"
        unit = calibrate(mixed, packets, data, offsets, target)
        rebuilt, block = [], 0
        for (packet, video), count in zip(packets, counts):
            encoded = b""
            if packet:
                for step_scale in 0.5 * 1.25 ** np.arange(30):
                    encoded = encode_packet(mixed, block, count // BLOCK_BYTES, unit, step_scale)
                    if len(encoded) <= PACKET_LIMIT * (count // BLOCK_BYTES):
                        break
                else:
                    raise ValueError("Audio packet does not fit")
                block += count // BLOCK_BYTES
            rebuilt.append((encoded, video))
        write_movie(target, data, offsets, rebuilt)

        if [video for _, video in read_movie(target)[2]] != [video for _, video in packets]:
            raise ValueError("Compressed video changed")
        result = decode(target)
        length = min(len(result), len(mixed))
        noise = result[:length] - mixed[:length]
        snr = 10 * np.log10((mixed[:length] ** 2).sum() / (noise ** 2).sum())
        correlation = np.corrcoef(result[:length].ravel(), mixed[:length].ravel())[0, 1]
        print(f"{name}: {phrases} phrases, {len(result)} samples, SNR {snr:.1f} dB, "
              f"correlation {correlation:.5f}, largest audio packet {max(len(a) for a, _ in rebuilt)} bytes")
        if correlation < 0.98:
            raise ValueError("Movie audio does not match the mix")


if __name__ == "__main__":
    main()
