"""Prepare ducked soundtracks for the two embedded-audio scenario movies.

After preparation, use RAD Video Tools 'Mix in sound' on each original BK2.
Choose work/<name>/mixed.wav, output work/<name>/CAI_<name>_en_US.bk2,
replace track 0 at compression level 4, and leave frame rate unchanged.
Run again with --verify to validate audio and lossless compressed-video copying.
The installed RAD 2026.06 CLI did not dispatch reliably; use its mixer UI.
"""

import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import wave
import zipfile

import numpy as np

spec = importlib.util.spec_from_file_location(
    "gs_audio", Path(__file__).with_name("Build-Exp2DescribedIntro.py"))
audio = importlib.util.module_from_spec(spec)
spec.loader.exec_module(audio)


def probe(path, *args):
    return json.loads(audio.run("ffprobe", "-v", "error", *args, "-of", "json", path).stdout)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--game-root", required=True, type=Path)
    parser.add_argument("--descriptions", required=True, type=Path)
    parser.add_argument("--work", required=True, type=Path)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    movies = args.game_root / "DLC/Expansion2/Platforms/Windows/Movies"
    work = args.work.resolve()
    work.mkdir(parents=True, exist_ok=True)
    reports = []
    for name in ("BlackDeath", "WarMachine"):
        original = movies / f"XP2Victory_{name}.bk2"
        item = work / name
        item.mkdir(exist_ok=True)
        info = probe(original, "-show_entries", "format=duration:stream=codec_type,codec_name,sample_rate,channels")
        tracks = [s for s in info["streams"] if s["codec_type"] == "audio"]
        if (float(info["format"]["duration"]), len(tracks)) != (15, 1):
            raise ValueError("Unexpected source movie duration/track layout")
        if (tracks[0]["sample_rate"], tracks[0]["channels"], tracks[0]["codec_name"]) != ("48000", 2, "binkaudio_dct"):
            raise ValueError("Unexpected source soundtrack format")
        description = item / "description.m4a"
        with zipfile.ZipFile(args.descriptions) as archive:
            description.write_bytes(archive.read(
                f"descriptions/xp2_XP2Victory_{name} description only.m4a"))
        mono = item / "description.f32"
        pan = "pan=mono|c0=0.5*c0+0.5*c1"
        audio.run("ffmpeg", "-v", "error", "-y", "-i", description, "-af", pan,
                  "-ar", "48000", "-f", "f32le", mono)
        samples = np.fromfile(mono, dtype="<f4")
        samples = np.pad(samples, (0, max(0, 720000 - len(samples))))
        gain, phrases = audio.description_envelope(samples, 720000, 48000, audio.EFFECTS_DUCK_DB)
        gain_file = item / "gain.f32"
        gain.tofile(gain_file)
        adjustment = -24.98 - audio.loudness(description, pan)
        filters = ("[0:a:0]apad=whole_len=720000,atrim=end_sample=720000[bed];"
                   "[1:a]pan=stereo|c0=c0|c1=c0[gain];[bed][gain]amultiply[duck];"
                   f"[2:a]volume={adjustment:.2f}dB,apad=whole_len=720000,atrim=end_sample=720000[desc];"
                   "[duck][desc]amix=inputs=2:duration=first:normalize=0,"
                   "alimiter=limit=0.95:level=false:latency=true[mix]")
        mixed = item / "mixed.wav"
        audio.run("ffmpeg", "-v", "error", "-y", "-i", original, "-f", "f32le",
                  "-ar", "48000", "-ac", "1", "-i", gain_file, "-i", description,
                  "-filter_complex", filters, "-map", "[mix]", "-ar", "48000",
                  "-ac", "2", "-c:a", "pcm_s16le", mixed)
        report = {"movie": name, "description_gain_db": round(adjustment, 2),
                  "target_lufs": -24.98, "duck_db": audio.EFFECTS_DUCK_DB, "phrases": phrases}
        if args.verify:
            replacement = item / f"CAI_{name}_en_US.bk2"
            packet_args = ("-select_streams", "v:0", "-show_packets", "-show_data_hash", "sha256",
                           "-show_entries", "packet=pts,duration,size,data_hash")
            before = probe(original, *packet_args)["packets"]
            after = probe(replacement, *packet_args)["packets"]
            if before != after or len(after) != 450:
                raise ValueError("Compressed video or timestamps changed")
            current = probe(replacement, "-show_entries", "format=duration:stream=codec_type,codec_name,sample_rate,channels")
            if current != info:
                raise ValueError("Replacement movie format/track layout changed")
            decoded = item / "decoded.wav"
            audio.run("ffmpeg", "-v", "error", "-y", "-i", replacement, "-vn", "-c:a", "pcm_s16le", decoded)
            with wave.open(str(decoded), "rb") as source:
                actual = np.frombuffer(source.readframes(source.getnframes()), dtype="<i2").astype(np.float64)
            with wave.open(str(mixed), "rb") as source:
                expected = np.frombuffer(source.readframes(source.getnframes()), dtype="<i2").astype(np.float64)
            length = min(len(actual), len(expected))
            correlation = float(np.corrcoef(actual[:length], expected[:length])[0, 1])
            if correlation < 0.98:
                raise ValueError("Replacement audio does not match prepared mix")
            report.update(video_packets_unchanged=True, frames=450, seconds=15,
                          mix_correlation=correlation,
                          sha256=hashlib.sha256(replacement.read_bytes()).hexdigest())
        reports.append(report)
        print(f"{name}: description gain {adjustment:+.2f} dB; verified={args.verify}")
    (work / "movie-build-report.json").write_text(json.dumps(reports, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
