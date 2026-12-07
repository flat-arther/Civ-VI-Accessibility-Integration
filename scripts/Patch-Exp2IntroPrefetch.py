"""Build a GS intro bank/stream pair from a format-compatible replacement WEM.

This deliberately supports only the original, fixed-size prefetch layout.
It writes separate output files and never modifies the supplied originals.
"""

import argparse
import hashlib
import json
from pathlib import Path
import struct


def require(condition, message):
    if not condition:
        raise ValueError(message)


def chunks(data, start=0, riff=False):
    result = {}
    offset = start
    while offset < len(data):
        require(offset + 8 <= len(data), "Truncated chunk header")
        tag, size = struct.unpack_from("<4sI", data, offset)
        end = offset + 8 + size
        require(end <= len(data), "Truncated chunk body")
        require(tag not in result, "Duplicate chunk")
        result[tag] = (offset + 8, size)
        offset = end + (size % 2 if riff else 0)
    require(offset == len(data), "Invalid chunk alignment")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("original_bank", type=Path)
    parser.add_argument("original_wem", type=Path)
    parser.add_argument("replacement_wem", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--track", choices=("speech", "musicfx"), default="speech")
    args = parser.parse_args()
    bank_id, expected_media, bank_name = {
        "speech": (4209095829, 225557858, "XP2_Cinematic_Intro_Speech.bnk"),
        "musicfx": (919344873, 957103901, "XP2_Cinematic_Intro_MusicSFX.bnk"),
    }[args.track]
    bank = args.original_bank.read_bytes()
    original = args.original_wem.read_bytes()
    replacement = args.replacement_wem.read_bytes()
    parts = chunks(bank)
    header, _ = parts[b"BKHD"]
    require(struct.unpack_from("<I", bank, header)[0] == 113,
            "Expected Civ VI bank version 113")
    require(struct.unpack_from("<I", bank, header + 4)[0] == bank_id,
            "Unexpected Gathering Storm intro bank for selected track")
    index, index_size = parts[b"DIDX"]
    require(index_size == 12, "Expected exactly one prefetched media entry")
    media_id, media_offset, prefetch_size = struct.unpack_from("<III", bank, index)
    require((media_id, media_offset, prefetch_size) == (expected_media, 0, 324064),
            "Unexpected intro media/prefetch layout")
    audio, audio_size = parts[b"DATA"]
    require(audio_size == prefetch_size, "Unexpected bank audio size")
    require(bank[audio:audio + prefetch_size] == original[:prefetch_size],
            "Bank is not paired with the supplied original WEM")
    require(original[:4] == replacement[:4] == b"RIFF", "Expected RIFF WEMs")
    require(original[8:12] == replacement[8:12] == b"WAVE", "Expected WAVE type")
    require(len(original) == len(replacement), "Replacement length must match")
    original_parts = chunks(original, 12, riff=True)
    replacement_parts = chunks(replacement, 12, riff=True)
    require(original_parts == replacement_parts, "WEM chunk layouts must match")
    data_offset, _ = original_parts[b"data"]
    require(original[:data_offset] == replacement[:data_offset],
            "WEM format/header must match exactly; use original encoding settings")
    require(original != replacement, "Replacement audio is unchanged")
    # No index, HIRC, event, or size edits are needed with this exact layout.
    patched = bank[:audio] + replacement[:prefetch_size] + bank[audio + prefetch_size:]
    require(patched[:audio] == bank[:audio] and
            patched[audio + prefetch_size:] == bank[audio + prefetch_size:],
            "Unexpected modification outside cached audio")
    outputs = {
        bank_name: patched,
        f"{expected_media}.wem": replacement,
    }
    args.output.mkdir(parents=True, exist_ok=True)
    inputs = {p.resolve() for p in (args.original_bank, args.original_wem,
                                   args.replacement_wem)}
    for name in outputs:
        require((args.output / name).resolve() not in inputs,
                "Output would overwrite an input")
    for name, data in outputs.items():
        (args.output / name).write_bytes(data)
    report = {
        "media_id": media_id,
        "prefetch_bytes": prefetch_size,
        "bank_bytes": len(bank),
        "wem_bytes": len(replacement),
        "only_bank_DATA_changed": True,
        "prefetch_matches_replacement_prefix": True,
        "sha256": {name: hashlib.sha256(data).hexdigest()
                   for name, data in outputs.items()},
    }
    (args.output / f"verification-{args.track}.json").write_text(
        json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
