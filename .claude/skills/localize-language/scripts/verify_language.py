#!/usr/bin/env python3
"""Verify translated CAI language folder(s) against en_US.

Usage:
    python .claude/skills/localize-language/scripts/verify_language.py <lang> [--partial]
    python .claude/skills/localize-language/scripts/verify_language.py --all [--partial]

Run from the repository root. <lang> is a Civ VI locale code, e.g. de_DE.

Checks, for each target language:
  - Presence of all 10 files (7 content XML, modinfo_CAI.xml, 2 SQL).
  - XML well-formedness of all 8 XML files and src/CivViAccess.modinfo.
  - Non-en_US XML files use <Replace> (never <Row>), matching Language="<lang>".
  - Duplicate Tag detection within and across XML files.
  - Exact Tag parity with en_US and non-empty <Text> values.
  - Exact token parity ({N}, [ICON_*], [COLOR_*]/[ENDCOLOR], [NEWLINE], : plural).
  - Plain punctuation only: no em-dash, en-dash, or curly quotes unless in en_US.
  - SQL UPDATE parity with en_US, Language='<lang>', even quote parity, tokens.
  - src/CivViAccess.modinfo registration across <Files>, CAI_LOC_FrontEnd, and
    CAI_LOC_Ingame (omitting InGame-only files from FrontEnd).

Exits 0 if everything passes, 1 otherwise.
"""

import argparse
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

CONTENT_XML_FILES = [
    "cai_text_ui.xml",
    "AccessibilityPediaText_CAI.xml",
    "TutorialText_CAI.xml",
    "LeaderDescStrings_CAI.xml",
    "GreatworkDescStrings_CAI.xml",
    "WonderDescStrings_CAI.xml",
    "ReligionIconDescStrings_CAI.xml",
]
METADATA_FILE = "modinfo_CAI.xml"
ALL_XML_FILES = CONTENT_XML_FILES + [METADATA_FILE]
SQL_FILES = [
    "hotkey_symbol_names.sql",
    "tutorial_advisor_text_CAI.sql",
]
FRONTEND_CONTENT_FILES = {
    "cai_text_ui.xml",
    "AccessibilityPediaText_CAI.xml",
    "TutorialText_CAI.xml",
    "hotkey_symbol_names.sql",
    "LeaderDescStrings_CAI.xml",
}
MODINFO = Path("src/CivViAccess.modinfo")

FORBIDDEN_PUNCT = ("\u2014", "\u2013", "\u201c", "\u201d", "\u2018", "\u2019")
NUM_PARAM_RE = re.compile(r"\{(\d+)[^{}]*\}")
ICON_RE = re.compile(r"\[ICON_[^\]]+\]")
COLOR_RE = re.compile(r"\[COLOR_[^\]]+\]|\[ENDCOLOR\]")
SQL_UPDATE_RE = re.compile(
    r"^\s*UPDATE\s+LocalizedText\s+SET\s+Text\s*=\s*'((?:[^']|'')*)'\s+"
    r"WHERE\s+Tag\s*=\s*'([^']+)'\s+AND\s+Language\s*=\s*'([^']+)'\s*;\s*$"
)
SQL_INSERT_REPLACE_RE = re.compile(
    r"^\s*INSERT\s+OR\s+REPLACE\s+INTO\s+LocalizedText\s*"
    r"\(\s*Language\s*,\s*Tag\s*,\s*Text\s*\)\s+VALUES\s*"
    r"\(\s*'([^']+)'\s*,\s*'([^']+)'\s*,\s*'((?:[^']|'')*)'\s*\)\s*;\s*$"
)


def extract_tokens(text: str) -> tuple[list[str], list[str], list[str], int]:
    params = sorted(set(NUM_PARAM_RE.findall(text)))
    icons = sorted(ICON_RE.findall(text))
    colors = sorted(COLOR_RE.findall(text))
    newlines = text.count("[NEWLINE]")
    return params, icons, colors, newlines


def check_tokens(
    label: str, en_val: str, tg_val: str, problems: list[str]
) -> None:
    if en_val.strip() != "" and tg_val.strip() == "":
        problems.append(f"{label}: empty translated text")
    ep, ei, ec, enl = extract_tokens(en_val)
    tp, ti, tc, tnl = extract_tokens(tg_val)
    if ep != tp:
        problems.append(f"{label}: parameter ID mismatch: expected {ep}, got {tp}")
    if ei != ti:
        problems.append(f"{label}: [ICON_*] mismatch: expected {ei}, got {ti}")
    if ec != tc:
        problems.append(f"{label}: [COLOR_*] mismatch: expected {ec}, got {tc}")
    if enl != tnl:
        problems.append(f"{label}: [NEWLINE] count {tnl}, expected {enl}")
    for m in re.finditer(r"\{[^{}]*:\s*plural\s+([^{}]*)\}", tg_val):
        body = m.group(1)
        if "other?" not in body or ";" not in body:
            problems.append(f"{label}: malformed plural syntax {m.group(0)!r}")
    for ch in FORBIDDEN_PUNCT:
        if ch in tg_val and ch not in en_val:
            problems.append(
                f"{label}: contains forbidden typographic punctuation {repr(ch)}"
            )


def load_xml_entries(
    path: Path, lang: str, problems: list[str], is_source: bool = False
) -> dict[str, str]:
    entries: dict[str, str] = {}
    try:
        root = ET.parse(path).getroot()
    except ET.ParseError as exc:
        problems.append(f"{path}: XML parse error: {exc}")
        return entries

    for node in root.findall(".//LocalizedText/*"):
        if node.tag not in ("Row", "Replace"):
            continue
        if not is_source and node.tag != "Replace":
            problems.append(
                f"{path}: uses <{node.tag}> instead of <Replace> for Tag={node.attrib.get('Tag')}"
            )
        tag = node.attrib.get("Tag")
        if not tag:
            problems.append(f"{path}: <{node.tag}> missing Tag attribute")
            continue
        node_lang = node.attrib.get("Language")
        if node_lang != lang:
            problems.append(
                f"{path}: {tag}: Language={node_lang!r}, expected {lang!r}"
            )
        text_node = node.find("Text")
        if text_node is None:
            problems.append(f"{path}: {tag}: missing <Text> child")
            continue
        val = text_node.text or ""
        if tag in entries:
            problems.append(f"{path}: duplicate Tag {tag}")
        entries[tag] = val
    return entries


def load_sql_entries(
    path: Path, lang: str, problems: list[str]
) -> dict[str, str]:
    entries: dict[str, str] = {}
    for lineno, line in enumerate(
        path.read_text(encoding="utf-8").splitlines(), 1
    ):
        stripped = line.strip()
        if not stripped or stripped.startswith("--"):
            continue
        if line.count("'") % 2 != 0:
            problems.append(
                f"{path}:{lineno}: odd number of single quotes (unescaped apostrophe?)"
            )
            continue
        m = SQL_UPDATE_RE.match(line)
        if m:
            raw_text, tag, row_lang = m.group(1), m.group(2), m.group(3)
        else:
            m2 = SQL_INSERT_REPLACE_RE.match(line)
            if not m2:
                problems.append(f"{path}:{lineno}: unexpected SQL format")
                continue
            row_lang, tag, raw_text = m2.group(1), m2.group(2), m2.group(3)
        if row_lang != lang:
            problems.append(
                f"{path}:{lineno}: {tag}: Language={row_lang!r}, expected {lang!r}"
            )
        if tag in entries:
            problems.append(f"{path}:{lineno}: duplicate Tag {tag}")
        entries[tag] = raw_text.replace("''", "'")
    return entries


def check_modinfo(lang: str, problems: list[str]) -> None:
    if not MODINFO.is_file():
        problems.append(f"missing {MODINFO}")
        return
    try:
        root = ET.parse(MODINFO).getroot()
    except ET.ParseError as exc:
        problems.append(f"{MODINFO}: XML parse error: {exc}")
        return

    vfs_files = [
        (n.text or "").strip().replace("\\", "/")
        for n in root.findall("./Files/File")
    ]
    fe_files = [
        (n.text or "").strip().replace("\\", "/")
        for n in root.findall(
            "./FrontEndActions/UpdateText[@id='CAI_LOC_FrontEnd']/File"
        )
    ]
    ig_files = [
        (n.text or "").strip().replace("\\", "/")
        for n in root.findall(
            "./InGameActions/UpdateText[@id='CAI_LOC_Ingame']/File"
        )
    ]

    for fname in CONTENT_XML_FILES + SQL_FILES + [METADATA_FILE]:
        rel = f"Text/{lang}/{fname}"
        exp_vfs = 1
        exp_ig = 1
        exp_fe = 1 if (fname in FRONTEND_CONTENT_FILES or fname == METADATA_FILE) else 0
        if vfs_files.count(rel) != exp_vfs:
            problems.append(
                f"modinfo <Files>: {rel} count={vfs_files.count(rel)}, expected {exp_vfs}"
            )
        if fe_files.count(rel) != exp_fe:
            problems.append(
                f"modinfo CAI_LOC_FrontEnd: {rel} count={fe_files.count(rel)}, expected {exp_fe}"
            )
        if ig_files.count(rel) != exp_ig:
            problems.append(
                f"modinfo CAI_LOC_Ingame: {rel} count={ig_files.count(rel)}, expected {exp_ig}"
            )


def verify_language(lang: str, partial: bool = False) -> list[str]:
    en = Path("src/Text/en_US")
    tr = Path("src/Text") / lang
    problems: list[str] = []

    if not tr.is_dir():
        return [f"directory {tr} does not exist"]

    for name in ALL_XML_FILES + SQL_FILES:
        if not (tr / name).is_file() and not partial:
            problems.append(f"missing file: {tr / name}")

    seen_locale_tags: dict[str, str] = {}
    for name in ALL_XML_FILES:
        src, dst = en / name, tr / name
        if not src.is_file() or not dst.is_file():
            continue
        en_map = load_xml_entries(src, "en_US", problems, is_source=True)
        tg_map = load_xml_entries(dst, lang, problems, is_source=False)

        for tag in tg_map:
            if tag in seen_locale_tags:
                problems.append(
                    f"{dst}: duplicate Tag {tag} across locale (already in {seen_locale_tags[tag]})"
                )
            else:
                seen_locale_tags[tag] = name

        missing = sorted(set(en_map) - set(tg_map))
        extra = sorted(set(tg_map) - set(en_map))
        if missing and not partial:
            problems.append(
                f"{dst}: {len(missing)} missing tag(s) vs en_US, e.g. {missing[:5]}"
            )
        if extra:
            problems.append(
                f"{dst}: {len(extra)} unknown tag(s) not in en_US, e.g. {extra[:5]}"
            )
        for tag, tg_val in tg_map.items():
            if tag in en_map:
                check_tokens(f"{dst}:{tag}", en_map[tag], tg_val, problems)

    for name in SQL_FILES:
        src, dst = en / name, tr / name
        if not src.is_file() or not dst.is_file():
            continue
        en_sql = load_sql_entries(src, "en_US", problems)
        tg_sql = load_sql_entries(dst, lang, problems)

        missing = sorted(set(en_sql) - set(tg_sql))
        extra = sorted(set(tg_sql) - set(en_sql))
        if missing and not partial:
            problems.append(
                f"{dst}: {len(missing)} missing SQL tag(s) vs en_US, e.g. {missing[:5]}"
            )
        if extra:
            problems.append(
                f"{dst}: {len(extra)} unknown SQL tag(s) not in en_US, e.g. {extra[:5]}"
            )
        for tag, tg_val in tg_sql.items():
            if tag in en_sql:
                check_tokens(f"{dst}:{tag}", en_sql[tag], tg_val, problems)

    if not partial:
        check_modinfo(lang, problems)

    return problems


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("lang", nargs="?", help="Locale code to verify, e.g. de_DE")
    parser.add_argument(
        "--all",
        action="store_true",
        help="Verify all non-en_US locale folders that contain cai_text_ui.xml",
    )
    parser.add_argument(
        "--partial",
        action="store_true",
        help="Allow missing files/tags and skip modinfo registration (for drafts)",
    )
    args = parser.parse_args()

    if args.all:
        targets = sorted(
            d.name
            for d in Path("src/Text").iterdir()
            if d.is_dir() and d.name != "en_US" and (d / "cai_text_ui.xml").is_file()
        )
    elif args.lang:
        if args.lang == "en_US":
            print("en_US is the source locale; pass a target locale code.")
            return 2
        targets = [args.lang]
    else:
        parser.print_usage()
        return 2

    any_failed = False
    for lang in targets:
        problems = verify_language(lang, partial=args.partial)
        if problems:
            any_failed = True
            print(f"FAIL ({len(problems)} problem(s)) for {lang}:")
            for p in problems[:100]:
                print(f"  - {p}")
            if len(problems) > 100:
                print(f"  ... and {len(problems) - 100} more")
        else:
            print(f"OK: {lang} passes all checks.")

    return 1 if any_failed else 0


if __name__ == "__main__":
    sys.exit(main())
