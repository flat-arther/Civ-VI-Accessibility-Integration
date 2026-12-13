"""Build remaining English cinematic WEMs and their native Wwise banks.

Uses the accepted GS loudness/ducking algorithm. Stages files without changing
the game installation, the existing GS mix, or the source authoring project.
"""

import argparse
from collections import defaultdict
import hashlib
import importlib.util
import json
import math
from pathlib import Path
import shutil
import struct
import wave
import xml.etree.ElementTree as ET
import zipfile

import numpy as np

spec = importlib.util.spec_from_file_location(
    "gs_audio", Path(__file__).with_name("Build-Exp2DescribedIntro.py"))
gs = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gs)

TRACKS = [
    ("base_civ6_cinematic", "Base", "Cinematic_Intro", 936544401, 217506807),
    ("base_TUT_INTRO", "Base", "Cinematic_Tutorials", 912706072, 658952642),
    ("base_TUT_OUTRO", "Base", "Cinematic_Tutorials", 495959861, 624257274),
    ("base_Culture", "Base", "Cinematics_Endgame", 979119695, 858914778),
    ("base_Defeat", "Base", "Cinematics_Endgame", 780825304, 856351109),
    ("base_Domination", "Base", "Cinematics_Endgame", 914755412, 1003758460),
    ("base_Religion", "Base", "Cinematics_Endgame", 596426551, 647999551),
    ("base_Science", "Base", "Cinematics_Endgame", 89301900, 43049752),
    ("base_Time", "Base", "Cinematics_Endgame", 257540, 599094822),
    ("xp1_Expansion1Intro", "DLC/Expansion1", "XP1_Cinematic_Intro", 369144808, 758215605),
    ("xp2_XP2Victory_Diplomatic", "DLC/Expansion2", "XP2_Cinematics_Endgame", 1019529763, 824760546),
    ("gcm_GranColombia_Maya_DefeatClimate", "DLC/GranColombia_Maya",
     "XP3_DLC1_Cinematics_Endgame", 207798086, 850088184),
]

BASE_VOCAL_DUCK_WINDOWS = ((68, 94), (123, 149))


def chunks(blob):
    result = {}
    offset = 0
    while offset < len(blob):
        tag, size = struct.unpack_from("<4sI", blob, offset)
        if tag in result or offset + 8 + size > len(blob):
            raise ValueError("Invalid bank chunk")
        result[tag] = blob[offset + 8:offset + 8 + size]
        offset += 8 + size
    if offset != len(blob):
        raise ValueError("Invalid bank boundary")
    return result


def media_entries(bank):
    index = chunks(bank).get(b"DIDX", b"")
    if len(index) % 12:
        raise ValueError("Invalid media index")
    return [struct.unpack_from("<III", index, pos) for pos in range(0, len(index), 12)]


def media_bytes(bank_path, media_id):
    loose = bank_path.parent / f"{media_id}.wem"
    if loose.exists():
        return loose.read_bytes()
    bank = bank_path.read_bytes()
    data = chunks(bank)[b"DATA"]
    _, offset, size = next(entry for entry in media_entries(bank) if entry[0] == media_id)
    result = data[offset:offset + size]
    if struct.unpack_from("<I", result, 4)[0] + 8 != len(result):
        raise ValueError("Embedded media is only a prefetch, not a complete WEM")
    return result


def patch_bank(original_bank, replacements):
    """Preserve events/routing; rebuild cached/full media and associated sizes."""
    parts = chunks(original_bank)
    if struct.unpack_from("<I", parts[b"BKHD"])[0] != 113:
        raise ValueError("Only inspected Civ VI bank version 113 is supported")
    hirc = bytearray(parts[b"HIRC"])
    count = struct.unpack_from("<I", hirc)[0]
    pos, sources = 4, {}
    expected = {mid: (old, new) for mid, (old, new) in replacements.items()}
    entries = {mid: (offset, size) for mid, offset, size in media_entries(original_bank)}
    for _ in range(count):
        kind, size = struct.unpack_from("<BI", hirc, pos)
        if kind == 2:
            plugin, stream, mid, memory = struct.unpack_from("<IBII", hirc, pos + 9)
            if mid in expected:
                if plugin != 0x00020001 or stream not in (0, 1, 2):
                    raise ValueError("Unexpected codec or stream mode")
                sources[mid] = stream
                if stream in (0, 1):
                    offset, cached_size = entries[mid]
                    old, new = expected[mid]
                    if parts[b"DATA"][offset:offset + cached_size] != old[:cached_size]:
                        raise ValueError("Original bank/media mismatch")
                    if memory != cached_size:
                        raise ValueError("Unexpected in-memory media size")
                    if stream == 0:
                        if cached_size != len(old):
                            raise ValueError("Expected complete embedded source")
                        struct.pack_into("<I", hirc, pos + 18, len(new))
                    elif len(new) < cached_size:
                        raise ValueError("Replacement shorter than prefetch")
        pos += 5 + size
    if pos != len(hirc) or set(sources) != set(expected):
        raise ValueError("Invalid hierarchy or missing media source")
    if entries:
        data, index = bytearray(), bytearray()
        ordered = media_entries(original_bank)
        for number, (mid, offset, size) in enumerate(ordered):
            content = parts[b"DATA"][offset:offset + size]
            if mid in expected:
                new = expected[mid][1]
                content = new if sources[mid] == 0 else new[:size]
            index.extend(struct.pack("<III", mid, len(data), len(content)))
            data.extend(content)
            if number + 1 < len(ordered):
                data.extend(b"\0" * ((-len(data)) % 16))
        parts[b"DIDX"], parts[b"DATA"] = bytes(index), bytes(data)
    parts[b"HIRC"] = bytes(hirc)
    return b"".join(tag + struct.pack("<I", len(data)) + data for tag, data in parts.items())


def base_battle_vocal_gain(mono, frames, rate):
    """Reduce background voices under description, preserving character dialogue."""
    full, _ = gs.description_envelope(mono, frames, rate, 18)
    gain = np.ones(frames, dtype=np.float32)
    fade = int(0.2 * rate)
    for start, end in BASE_VOCAL_DUCK_WINDOWS:
        first, last = int(start * rate), min(frames, int(end * rate))
        gain[first:last] = full[first:last]
        gain[first:first + fade] = 1 - (1 - full[first:first + fade]) * np.linspace(0, 1, fade)
        gain[last - fade:last] = 1 - (1 - full[last - fade:last]) * np.linspace(1, 0, fade)
    return gain


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("game-root", "descriptions", "vgmstream", "wwise-cli", "wwise-project", "work", "output"):
        parser.add_argument(f"--{name}", required=True, type=Path)
    parser.add_argument("--base-intro-only", action="store_true",
                        help="Rebuild only the base intro and its dedicated banks")
    args = parser.parse_args()
    work, output = args.work.resolve(), args.output.resolve()
    work.mkdir(parents=True, exist_ok=True)
    output.mkdir(parents=True, exist_ok=True)
    source_project = args.wwise_project.resolve()
    project_dir = work / "wwise-project"
    if source_project.parent == project_dir or source_project.parent in project_dir.parents:
        raise ValueError("Work must be outside original authoring project")
    for path in source_project.parent.rglob("*"):
        if path.suffix in (".wproj", ".wwu"):
            target = project_dir / path.relative_to(source_project.parent)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(path, target)
    sources = ET.Element("ExternalSourcesList", SchemaVersion="1", Root=str(work))
    records, pending = [], []
    with zipfile.ZipFile(args.descriptions) as archive:
        tracks = TRACKS[:1] if args.base_intro_only else TRACKS
        for key, pack, stem, speech_id, music_id in tracks:
            item = work / key
            item.mkdir(exist_ok=True)
            audio = args.game_root / pack / "Platforms/Windows/audio"
            banks = [audio / f"English(US)/{stem}_Speech.bnk", audio / f"{stem}_MusicSFX.bnk"]
            description = item / "description.m4a"
            description.write_bytes(archive.read(f"descriptions/{key} description only.m4a"))
            decoded, originals, formats = [], [], []
            for bank, mid in zip(banks, (speech_id, music_id)):
                original = media_bytes(bank, mid)
                originals.append(original)
                wem = item / f"original-{mid}.wem"
                wem.write_bytes(original)
                wav = item / f"original-{mid}.wav"
                gs.run(args.vgmstream.resolve(), "-o", wav, wem)
                with wave.open(str(wav), "rb") as source:
                    formats.append((source.getframerate(), source.getnchannels(), source.getnframes()))
                decoded.append(wav)
            rate, channels, frames = formats[0]
            if channels not in (1, 2, 6):
                raise ValueError("Unexpected cinematic channel layout")
            pan = {1: "pan=mono|c0=c0", 2: "pan=mono|c0=0.5*c0+0.5*c1", 6: "pan=mono|c0=c2"}[channels]
            # Base intro narration is spread over five speakers. Matching only
            # its center channel understates the perceived narration level.
            reference = "anull" if key == "base_civ6_cinematic" else pan
            duck_db = gs.EFFECTS_DUCK_DB
            mono_pan = "pan=mono|c0=0.5*c0+0.5*c1"
            voice_lufs = gs.loudness(decoded[0], reference)
            desc_lufs = gs.loudness(description, mono_pan)
            adjustment = voice_lufs - desc_lufs
            if not math.isfinite(adjustment):
                raise ValueError("Cannot measure narration/description loudness")
            probe = json.loads(gs.run("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "json", description).stdout)
            duration = max(float(probe["format"]["duration"]), *(n / r for r, c, n in formats))
            lengths = [math.ceil(duration * r / 64) * 64 for r, c, n in formats]
            layout = {1: "mono", 2: "stereo", 6: "5.1(side)"}[channels]
            center = ("pan=5.1(side)|FL=0*c0|FR=0*c0|FC=c0|LFE=0*c0|SL=0*c0|SR=0*c0"
                      if channels == 6 else "pan=stereo|c0=c0|c1=c0" if channels == 2 else "pan=mono|c0=c0")
            filters = (f"[0:a]apad=whole_len={lengths[0]},atrim=end_sample={lengths[0]},aformat=channel_layouts={layout}[voice];"
                       f"[1:a]{mono_pan},aresample={rate},volume={adjustment:.2f}dB,{center},apad=whole_len={lengths[0]},atrim=end_sample={lengths[0]}[description];"
                       "[voice][description]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95:level=false:latency=true[mix]")
            vocal_inputs = ()
            if key == "base_civ6_cinematic":
                vocal_mono_path = item / "vocal-description.f32"
                gs.run("ffmpeg", "-v", "error", "-y", "-i", description, "-af", mono_pan,
                       "-ar", rate, "-f", "f32le", vocal_mono_path)
                vocal_mono = np.fromfile(vocal_mono_path, dtype="<f4")
                vocal_mono = np.pad(vocal_mono, (0, max(0, lengths[0] - len(vocal_mono))))
                vocal_gain_path = item / "vocal-gain.f32"
                base_battle_vocal_gain(vocal_mono, lengths[0], rate).tofile(vocal_gain_path)
                vocal_inputs = ("-f", "f32le", "-ar", rate, "-ac", "1", "-i", vocal_gain_path)
                filters = filters.replace("[voice];", "[original];[2:a]pan=5.1(side)|FL=c0|FR=c0|FC=c0|LFE=c0|SL=c0|SR=c0[vocalgain];[original][vocalgain]amultiply[voice];", 1)
            mixed = item / f"{speech_id}.wav"
            gs.run("ffmpeg", "-v", "error", "-y", "-i", decoded[0], "-i", description,
                   *vocal_inputs, "-filter_complex", filters, "-map", "[mix]", "-ar", rate, "-c:a", "pcm_s24le", mixed)
            mr, mc, mf = formats[1]
            mono_path = item / "description.f32"
            gs.run("ffmpeg", "-v", "error", "-y", "-i", description, "-af", mono_pan,
                   "-ar", mr, "-f", "f32le", mono_path)
            mono = np.fromfile(mono_path, dtype="<f4")
            mono = np.pad(mono, (0, max(0, lengths[1] - len(mono))))
            envelope, phrases = gs.description_envelope(mono, lengths[1], mr, duck_db)
            gain_path = item / "gain.f32"
            envelope.tofile(gain_path)
            duplicate = ("pan=5.1(side)|FL=c0|FR=c0|FC=c0|LFE=c0|SL=c0|SR=c0"
                         if mc == 6 else "pan=stereo|c0=c0|c1=c0")
            ducked = item / f"{music_id}.wav"
            gs.run("ffmpeg", "-v", "error", "-y", "-i", decoded[1], "-f", "f32le", "-ar", mr,
                   "-ac", "1", "-i", gain_path, "-filter_complex",
                   f"[0:a]apad=whole_len={lengths[1]},atrim=end_sample={lengths[1]}[bed];[1:a]{duplicate}[gain];[bed][gain]amultiply[mix]",
                   "-map", "[mix]", "-c:a", "pcm_s24le", ducked)
            for bank, mid, original, wav, fmt, length in zip(banks, (speech_id, music_id), originals, (mixed, ducked), formats, lengths):
                ET.SubElement(sources, "Source", Path=str(wav.relative_to(work)), Conversion="ADPCM As Input", Destination=f"{mid}.wem")
                folder = "English(US)" if mid == speech_id else ""
                pending.append((bank, mid, original, folder, fmt, length, key))
            records.append({"cinematic": key, "voice_lufs": voice_lufs, "description_lufs": desc_lufs,
                            "description_gain_db": round(adjustment, 2), "duck_db": duck_db,
                            "narration_reference": reference,
                            "background_vocal_duck": {"windows_seconds": BASE_VOCAL_DUCK_WINDOWS, "depth_db": 18,
                                                  "description_only": True} if key == "base_civ6_cinematic" else None,
                            "phrases": phrases, "original_formats": formats, "target_frames": lengths})
            print(f"Prepared {key}: description {adjustment:+.2f} dB; {len(phrases)} ducking phrases", flush=True)
    encoded = work / "encoded"
    ET.ElementTree(sources).write(work / "sources.wsources", encoding="utf-8", xml_declaration=True)
    project = project_dir / source_project.name
    tree = ET.parse(project)
    for name, value in (("ExternalSourcesInputPath", work / "sources.wsources"), ("ExternalSourcesOutputPath", encoded)):
        tree.find(f".//Project/PropertyList/Property[@Name='{name}']/ValueList/Value").text = str(value)
    tree.write(project, encoding="utf-8", xml_declaration=True)
    gs.run(args.wwise_cli.resolve(), project, "-ConvertExternalSources", "-Platform", "Windows")
    bank_changes = defaultdict(dict)
    manifest = []
    for bank, mid, original, folder, fmt, length, key in pending:
        path = encoded / f"{mid}.wem"
        new = bytearray(path.read_bytes())
        # Keep the original opaque fmt extension; codec layout must already match.
        if original[12:20] != new[12:20] or original[20:38] != new[20:38] or original[40:44] != new[40:44]:
            raise ValueError(f"Incompatible converted WEM format: {mid}")
        new[38:40] = original[38:40]
        path.write_bytes(new)
        verify = work / key / f"verify-{mid}.wav"
        gs.run(args.vgmstream.resolve(), "-o", verify, path)
        with wave.open(str(verify), "rb") as source:
            if (source.getframerate(), source.getnchannels(), source.getnframes()) != (fmt[0], fmt[1], length):
                raise ValueError(f"Converted format/timing mismatch: {mid}")
        relative = Path(folder) / f"{mid}.wem"
        target = output / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(new)
        bank_changes[bank][mid] = (original, bytes(new))
        manifest.append({"path": relative.as_posix(), "sha256": hashlib.sha256(new).hexdigest(), "source": str(bank), "cinematic": key})
    for bank, changes in bank_changes.items():
        patched = patch_bank(bank.read_bytes(), changes)
        folder = "English(US)" if "English(US)" in bank.parts else ""
        relative = Path(folder) / bank.name
        (output / relative).write_bytes(patched)
        manifest.append({"path": relative.as_posix(), "sha256": hashlib.sha256(patched).hexdigest(), "source": str(bank)})
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    (output / "mix-report.json").write_text(json.dumps(records, indent=2) + "\n", encoding="utf-8")
    print(f"Built {len(tracks)} cinematics, {len(pending)} WEMs, {len(bank_changes)} banks: {output}")


if __name__ == "__main__":
    main()
