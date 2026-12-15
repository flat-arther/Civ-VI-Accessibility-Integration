---
name: localize-language
description: >
  Translate the Civilization VI accessibility mod (CAI) into one of the game's
  supported languages end to end, or verify/repair an existing language:
  harvest the game's official vocabulary from decompiled text, align register
  with vanilla localization, draft all 10 src/Text/<lang>/ files, register
  entries in CivViAccess.modinfo, validate mechanically, run a clean-context
  review, and hand off for in-game verification. Locale codes: de_DE, en_US,
  es_ES, fr_FR, it_IT, ja_JP, ko_KR, pl_PL, pt_BR, ru_RU, zh_Hans_CN,
  zh_Hant_HK.
---

# Localizing the CAI mod into a language

`docs/localization.md` is the full reference. This skill is the phased working
procedure and guardrails. `en_US` is the source of truth; `fr_FR`, `es_ES`,
`pl_PL`, `pt_BR`, and `zh_Hans_CN` are complete existing translations.

Work through the phases in order. Each depends on the one before it.

## The ten files per language (all under `src/Text/<lang>/`)

Translate each content file from its `en_US` counterpart in exact key order:

1. `cai_text_ui.xml` — main string table (~2,684 entries).
2. `AccessibilityPediaText_CAI.xml` — in-game Civilopedia articles (~289).
3. `TutorialText_CAI.xml` — per-screen tutorial text (~303).
4. `LeaderDescStrings_CAI.xml` — diplomatic leader scene descriptions (82).
5. `GreatworkDescStrings_CAI.xml` — Great Work Showcase image descriptions (170).
6. `WonderDescStrings_CAI.xml` — World/Natural Wonder movie descriptions (87).
7. `ReligionIconDescStrings_CAI.xml` — custom religion icon names (24).
8. `hotkey_symbol_names.sql` — spoken symbol-key names (12 `UPDATE` statements).
9. `tutorial_advisor_text_CAI.sql` — advisor callouts (104 `UPDATE` statements).
10. `modinfo_CAI.xml` — mod Name/Teaser/Description/Authors (4; already present
    for all 12 languages — verify against `en_US` and keep accurate).

## Phase 0 - Preconditions

1. Confirm the target locale code from: `de_DE`, `es_ES`, `fr_FR`, `it_IT`,
   `ja_JP`, `ko_KR`, `pl_PL`, `pt_BR`, `ru_RU`, `zh_Hans_CN`, `zh_Hant_HK`.
2. Confirm the game's vanilla text exists at
   `decompiled/Assets/Text/Vanilla_<lang>.xml` alongside expansion/DLC text at
   `decompiled/DLC/*/Text/*_Translations_*.xml`.
3. Inspect `src/Text/<lang>/modinfo_CAI.xml` if it already exists.

## Phase 1 - Harvest the game's vocabulary

Do not translate Civ VI terms from memory. Query the game's own localized text
in `decompiled/Assets/Text/Vanilla_<lang>.xml` and
`decompiled/DLC/*/Text/*_Translations_*.xml` (especially `Expansion1` and
`Expansion2`) alongside `decompiled/Assets/Text/en_US/` and
`decompiled/DLC/*/Text/en_US/`:

- Core mechanics and UI: Food, Production, Gold, Science, Culture, Faith,
  Tourism, Power, Amenities, Housing, Appeal + Appeal bands, Policy, Civic,
  Technology, Eureka, Inspiration, Great People, Great Works, City-States,
  Envoy, Suzerain, World Congress, Governors, Loyalty, Grievances, Diplomatic
  Favor, Era Score, Golden/Dark/Heroic/Normal Age, District, Improvement,
  Wonder, Unit, Terrain/Features, Key Bindings tab, World Builder, Map
  Pins/Tacs, and expansion names (`Rise and Fall`, `Gathering Storm` — check
  whether the game keeps them in English in `<lang>`).
- For `*DescStrings_CAI.xml`: harvest official localized names of Leaders,
  World Wonders, Natural Wonders, Great Works/Artists (where referenced), and
  Religions.
- Establish CAI's own coined terms (`Navigation Cursor`, `Surveyor`, `World
  Scanner`, `Message Buffer`, `Map Tac`, `Bookmark`) and spoken key names
  (`LOC_CAI_KEY_*` and `hotkey_symbol_names.sql`) upfront so every file uses the
  exact same wording.

These harvested terms are authoritative for the entire translation. Do not
commit stale harvested dumps to the repo; query live from `decompiled/`.

## Phase 2 - Register and voice

Decide formality and register BEFORE drafting by checking how
`Vanilla_<lang>.xml` (e.g. `LOC_META_*` advisor tutorials and `LOC_OPTIONS_*`)
addresses the player in `<lang>`:

- Match the game's own register in the target language (for example, German
  `Ihr`/`Euer` in advisor/tutorial prose and infinitive/impersonal in UI
  actions, French `vous`, Italian `tu`, Japanese `です・ます`, Russian `вы`,
  Korean `하십시오체`/`해요체` as used by vanilla, Chinese `你`).
- Keep `LeaderDescStrings_CAI.xml`, `GreatworkDescStrings_CAI.xml`,
  `WonderDescStrings_CAI.xml`, and `ReligionIconDescStrings_CAI.xml` in clear,
  objective present-tense visual description prose matching the `en_US`
  description style (no subjective praise or filler).

## Phase 3 - Draft `src/Text/<lang>/*`

Translate all entries in exact key order, keeping `en_US` section comments:

- **Screen-reader style:** terse, spoken-first phrasing for UI labels, values,
  and statuses, distinguishing word first, matching capitalization conventions
  of the English entry (while respecting target-language orthography such as
  German noun capitalization).
- **Replace, not Row:** in every non-`en_US` XML file, use
  `<Replace Tag="..." Language="<lang>">` — never `<Row>`.
- **Escape apostrophes in SQL:** in `.sql` files, double every apostrophe (`'`
  becomes `''`), set `Language = '<lang>'`, and ensure every `UPDATE` line has
  an even number of single quotes.
- **Plain punctuation only:** NO em-dashes (`—`), en-dashes (`–`), or
  typographic/curly quotes (`“ ” ‘ ’`). Use plain ASCII quotes or hyphens (or
  standard CJK corner brackets `「」`/`『』` where appropriate in `ja_JP` /
  `zh_Hant_HK`).
- **Locale-appropriate joining:** do not blindly copy English spaces or commas
  around `{1_...}` slots into CJK or other scripts; use the target language's
  own punctuation and spacing.
- **Gendered languages:** never inflect a standalone adjective/status key for a
  runtime-supplied noun if those nouns vary in grammatical gender; use invariant
  phrasing or a head noun.
- **Preserve every token verbatim:** `[ICON_Gold]`, `[NEWLINE]`,
  `[COLOR_...]`/`[ENDCOLOR]`, numbered placeholders (`{1_Name}`, `{2_Cost}`,
  `{1}`), and Civ VI plural syntax `{1_Count : plural 1?item; other?items;}`
  (using `<lang>`'s Civ VI plural branches as verified in `Vanilla_<lang>.xml`,
  e.g. `1?`, `2?`, `other?` for Russian/Polish, keeping `plural`, `?`, and `;`
  intact).
- **Spoken key names consistency:** `LOC_CAI_KEY_*`, `hotkey_symbol_names.sql`,
  and prose in `AccessibilityPediaText_CAI.xml`, `TutorialText_CAI.xml`, and
  `tutorial_advisor_text_CAI.sql` must name every key identically.
  `LOC_CAI_KEY_SLASH` stays `/`; physical letter bindings (`Q`, `E`, `A`, `D`,
  ...) stay as Latin letters.
- **Safe large-file writing:** `cai_text_ui.xml` is ~8,159 lines. Write via UTF-8
  file tools or chunked Python/Write scripts — never shell heredocs that break
  on apostrophes or encoding.

## Phase 4 - Register in `src/CivViAccess.modinfo` and validate mechanically

1. Register all 9 content files in `src/CivViAccess.modinfo` (`modinfo_CAI.xml`
   is already listed for all 12 languages):
   - Top-level `<Files>` — all 9 content files.
   - `FrontEndActions` -> `UpdateText id="CAI_LOC_FrontEnd"` — 5 files only:
     `cai_text_ui.xml`, `AccessibilityPediaText_CAI.xml`,
     `TutorialText_CAI.xml`, `hotkey_symbol_names.sql`, and
     `LeaderDescStrings_CAI.xml`. Do **not** add `tutorial_advisor_text_CAI.sql`,
     `GreatworkDescStrings_CAI.xml`, `WonderDescStrings_CAI.xml`, or
     `ReligionIconDescStrings_CAI.xml` here (InGame-only).
   - `InGameActions` -> `UpdateText id="CAI_LOC_Ingame"` — all 9 content files.
2. Run the bundled validator from the repo root:
   ```powershell
   python .claude/skills/localize-language/scripts/verify_language.py <lang>
   ```
   And run the repository static/Lua checks:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/Verify-Repository.ps1
   ```
   Fix every reported error until both pass cleanly.

## Phase 5 - Fresh-eyes review

Spawn ONE clean-context review subagent comparing `src/Text/<lang>/*` against
`src/Text/en_US/*` and the harvested official vocabulary. Instruct it to report
ONLY factual mistranslations, terminology mismatches, register breaks, or
dropped information (not stylistic preferences). Apply fixes, then re-run
`verify_language.py <lang>` and `Verify-Repository.ps1`.

## Phase 6 - In-game handoff and commit

The mod cannot be launched from here, so tell the user what still needs a human
in-game check with Civ VI set to `<lang>` (front-end menus/leader picker,
in-game screens/tutorials/advisor, Wonder/Great Work/Religion descriptions, and
spoken key/command names with zero English fallback). Commit per repository
workflow when ready.

## When adding new `LOC_CAI_*` tags to the mod

Whenever `en_US` gains a new tag, add it to **every** shipped language folder
(using `<Replace>` in non-`en_US`), not just `en_US` — a missing tag silently
falls back to English.
