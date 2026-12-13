"""Build GS description, matched speech bank, and ducked music/effects bank.

Requires FFmpeg, numpy, vgmstream-cli, and Wwise 2015.1.9. Outputs are staged;
this script never writes to the game installation or the source Wwise project.
"""

import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys
import wave
import xml.etree.ElementTree as ET
import zipfile

import numpy as np


JOIN_GAP_MS = 300
PREROLL_MS = 100
HOLD_MS = 160
RELEASE_MS = 400
EFFECTS_DUCK_DB = 18


def run(*args):
    result = subprocess.run([str(arg) for arg in args], capture_output=True, text=True)
    if result.returncode:
        raise RuntimeError(result.stdout + result.stderr)
    return result


def loudness(path, pan):
    result = run("ffmpeg", "-hide_banner", "-i", path, "-af",
                 f"{pan},loudnorm=print_format=json", "-f", "null", "-")
    start = result.stderr.rindex("{\n")
    end = result.stderr.index("}", start) + 1
    return float(json.loads(result.stderr[start:end])["input_i"])


def description_envelope(mono, frames, rate, attenuation_db):
    """Use phrase activity with preroll, hold, and release."""
    window = rate // 50  # 20 ms RMS windows.
    signal = mono[:frames]
    padded = np.pad(signal, (0, (-len(signal)) % window))
    rms = np.sqrt(np.mean(padded.reshape(-1, window) ** 2, axis=1))
    active = rms >= 10 ** (-42 / 20)
    edges = np.diff(np.r_[False, active, False].astype(np.int8))
    starts, ends = np.flatnonzero(edges == 1), np.flatnonzero(edges == -1)
    phrases = []
    for start, end in zip(starts, ends):
        if phrases and start - phrases[-1][1] <= JOIN_GAP_MS // 20:
            phrases[-1][1] = int(end)
        else:
            phrases.append([int(start), int(end)])
    phrases = [(start / 50, end / 50) for start, end in phrases if end - start >= 3]
    if not phrases:
        raise ValueError("No description speech detected")
    gain = np.ones(frames, dtype=np.float32)
    floor = 10 ** (-attenuation_db / 20)
    for start, end in phrases:
        ramp_start = max(0, start - PREROLL_MS / 1000)
        hold_end = end + HOLD_MS / 1000
        release_end = end + (HOLD_MS + RELEASE_MS) / 1000
        first, last = int(ramp_start * rate), min(frames, int(release_end * rate))
        times = np.arange(first, last) / rate
        curve = np.interp(times, [ramp_start, start, hold_end, release_end],
                          [1, floor, floor, 1])
        gain[first:last] = np.minimum(gain[first:last], curve)
    return gain, phrases


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--game-root", required=True, type=Path)
    parser.add_argument("--descriptions", required=True, type=Path)
    parser.add_argument("--vgmstream", required=True, type=Path)
    parser.add_argument("--wwise-cli", required=True, type=Path)
    parser.add_argument("--wwise-project", required=True, type=Path)
    parser.add_argument("--work", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    work, output = args.work.resolve(), args.output.resolve()
    work.mkdir(parents=True, exist_ok=True)
    audio = args.game_root / "DLC/Expansion2/Platforms/Windows/audio"
    speech, music = work / "original-speech.wav", work / "original-musicfx.wav"
    run(args.vgmstream.resolve(), "-o", speech, audio / "English(US)/225557858.wem")
    run(args.vgmstream.resolve(), "-o", music, audio / "957103901.wem")
    with wave.open(str(speech), "rb") as source, wave.open(str(music), "rb") as bed:
        frames, rate = source.getnframes(), source.getframerate()
        if (frames, rate, source.getnchannels()) != (8096000, 48000, 6):
            raise ValueError("Unexpected original GS speech format")
        if (bed.getnframes(), bed.getframerate(), bed.getnchannels()) != (frames, rate, 6):
            raise ValueError("Music/effects timeline does not match speech")
    description = work / "description-only.m4a"
    with zipfile.ZipFile(args.descriptions) as archive:
        description.write_bytes(archive.read(
            "descriptions/xp2_XP2_Opening description only.m4a"))
    mono_pan = "pan=mono|c0=0.5*c0+0.5*c1"
    voice_lufs = loudness(speech, "pan=mono|c0=c2")
    description_lufs = loudness(description, mono_pan)
    adjustment = voice_lufs - description_lufs
    mono_path = work / "description-mono.f32"
    run("ffmpeg", "-v", "error", "-y", "-i", description, "-af", mono_pan,
        "-f", "f32le", mono_path)
    mono = np.fromfile(mono_path, dtype="<f4")
    if len(mono) < frames:
        raise ValueError("Description recording shorter than movie timeline")
    envelope, phrases = description_envelope(mono, frames, rate, EFFECTS_DUCK_DB)
    gain_path = work / "musicfx-gain.f32"
    envelope.tofile(gain_path)
    center = "pan=5.1(side)|FL=0*c0|FR=0*c0|FC=c0|LFE=0*c0|SL=0*c0|SR=0*c0"
    speech_filter = (
        "[0:a]aformat=channel_layouts=5.1(side)[voice];"
        f"[1:a]{mono_pan},volume={adjustment:.2f}dB,{center}[description];"
        "[voice][description]amix=inputs=2:duration=first:normalize=0,"
        "alimiter=limit=0.95:level=false:latency=true[mix]")
    mixed = work / "mixed-speech.wav"
    run("ffmpeg", "-v", "error", "-y", "-i", speech, "-i", description,
        "-filter_complex", speech_filter, "-map", "[mix]", "-ar", "48000",
        "-c:a", "pcm_s24le", mixed)
    duplicate = "pan=5.1(side)|FL=c0|FR=c0|FC=c0|LFE=c0|SL=c0|SR=c0"
    ducked = work / "ducked-musicfx.wav"
    run("ffmpeg", "-v", "error", "-y", "-i", music, "-f", "f32le", "-ar",
        "48000", "-ac", "1", "-i", gain_path, "-filter_complex",
        f"[1:a]{duplicate}[gain];[0:a][gain]amultiply[mix]", "-map", "[mix]",
        "-c:a", "pcm_s24le", ducked)
    project_dir = work / "wwise-project"
    source_dir = args.wwise_project.resolve().parent
    # Clone authoring metadata only; all conversion paths target this workspace.
    if project_dir == source_dir or source_dir in project_dir.parents:
        raise ValueError("Work directory must be outside the source Wwise project")
    for path in source_dir.rglob("*"):
        if path.suffix not in (".wproj", ".wwu"):
            continue
        target = project_dir / path.relative_to(source_dir)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, target)
    encoded = work / "encoded"
    sources = ET.Element("ExternalSourcesList", SchemaVersion="1", Root=str(work))
    for path, media in ((mixed, 225557858), (ducked, 957103901)):
        ET.SubElement(sources, "Source", Path=path.name,
                      Conversion="ADPCM As Input", Destination=f"{media}.wem")
    ET.ElementTree(sources).write(work / "sources.wsources", encoding="utf-8",
                                  xml_declaration=True)
    project = project_dir / args.wwise_project.name
    tree = ET.parse(project)
    for name, value in (("ExternalSourcesInputPath", work / "sources.wsources"),
                        ("ExternalSourcesOutputPath", encoded)):
        tree.find(f".//Project/PropertyList/Property[@Name='{name}']/ValueList/Value").text = str(value)
    tree.write(project, encoding="utf-8", xml_declaration=True)
    run(args.wwise_cli.resolve(), project, "-ConvertExternalSources", "-Platform", "Windows")
    patcher = Path(__file__).with_name("Patch-Exp2IntroPrefetch.py")
    for track, folder, bank, media in (
        ("speech", "English(US)", "XP2_Cinematic_Intro_Speech.bnk", 225557858),
        ("musicfx", "", "XP2_Cinematic_Intro_MusicSFX.bnk", 957103901),
    ):
        original = audio / folder
        run(sys.executable, patcher, original / bank, original / f"{media}.wem",
            encoded / f"{media}.wem", output / folder, "--track", track)
    report = {
        "voice_center_lufs": voice_lufs,
        "description_mono_lufs_before": description_lufs,
        "description_gain_db": round(adjustment, 2),
        "musicfx_duck_db": EFFECTS_DUCK_DB,
        "activity_threshold_dbfs": -42,
        "activity_window_ms": 20,
        "join_gap_ms": JOIN_GAP_MS,
        "minimum_phrase_ms": 60,
        "preroll_attack_ms": PREROLL_MS,
        "hold_ms": HOLD_MS,
        "release_ms": RELEASE_MS,
        "fade_curve": "linear amplitude",
        "frames": frames,
        "rate": rate,
        "phrases": phrases,
        "speech_filter": speech_filter,
    }
    (output / "mix-report.json").write_text(json.dumps(report, indent=2) + "\n",
                                             encoding="utf-8")
    print(json.dumps({key: value for key, value in report.items() if key != "phrases"}, indent=2))
    print(f"Ducked {len(phrases)} description phrases; output: {output}")


if __name__ == "__main__":
    main()
