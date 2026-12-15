# Localizing the mod into a new language

This guide explains how to translate the Civilization VI accessibility mod (CAI)
into one of the game's supported languages. It combines the workflow from
`.claude/skills/localize-language/SKILL.md` with the mod's terminology,
register, formatting, and validation rules.

`en_US` is the source of truth for every tag. `cs_CZ`, `de_DE`, `es_ES`, `fr_FR`, `it_IT`, `ja_JP`, `ko_KR`, `pl_PL`, `pt_BR`, `ru_RU`, `zh_Hans_CN`, and `zh_Hant_HK` are complete translations.

## The language folders

Each language lives in `src/Text/<lang>/`, where `<lang>` is the Civ VI locale
code:

`cs_CZ` (Czech, unofficial — requires game-level registration), `de_DE` (German), `en_US` (English), `es_ES` (Spanish), `fr_FR` (French),
`it_IT` (Italian), `ja_JP` (Japanese), `ko_KR` (Korean), `pl_PL` (Polish),
`pt_BR` (Brazilian Portuguese), `ru_RU` (Russian), `zh_Hans_CN` (Simplified
Chinese), and `zh_Hant_HK` (Traditional Chinese).

## Files to translate per language

A fully localized language contains ten files, translated from the matching
`en_US` file in exact key order:

1. `cai_text_ui.xml` — the main string table (~2,735 entries): widget roles,
   screen labels, hotkey descriptions, spoken key names, settings, and feedback
   messages.
2. `AccessibilityPediaText_CAI.xml` — in-game Civilopedia articles (~289
   entries) documenting the mod's cursor, Surveyor, World Scanner, lenses,
   widgets, and key bindings.
3. `TutorialText_CAI.xml` — per-screen tutorial text (~310 entries).
4. `LeaderDescStrings_CAI.xml` — diplomatic leader scene descriptions (82
   entries), read on demand in the FrontEnd leader picker and InGame diplomacy
   views.
5. `GreatworkDescStrings_CAI.xml` — Great Work Showcase image descriptions (170
   entries).
6. `WonderDescStrings_CAI.xml` — World Wonder and Natural Wonder movie
   descriptions (87 entries).
7. `ReligionIconDescStrings_CAI.xml` — custom religion icon names (24 entries).
8. `hotkey_symbol_names.sql` — spoken names for symbol keys (12 `UPDATE`
   statements).
9. `tutorial_advisor_text_CAI.sql` — advisor callout text used by the on-rails
   tutorial (104 `UPDATE` statements).
10. `modinfo_CAI.xml` — mod Name, Teaser, Description, and Authors shown in
    Additional Content (already present for all 12 languages; verify against
    `en_US`).

## Rule 1: use Replace, not Row, in non-English XML

`en_US` defines each string with `<Row>`:

    <Row Tag="LOC_CAI_EXAMPLE" Language="en_US">
      <Text>English text</Text>
    </Row>

Every other language overrides that field with `<Replace>` and its own
`Language` code:

    <Replace Tag="LOC_CAI_EXAMPLE" Language="fr_FR">
      <Text>Texte français</Text>
    </Replace>

Use `<Replace>` (never `<Row>`) in every non-`en_US` XML file. Keep the `Tag`
set identical to `en_US`; a missing tag silently falls back to English.

## Rule 2: escape apostrophes in SQL

The `.sql` files use `UPDATE` statements:

    UPDATE LocalizedText SET Text = '...' WHERE Tag = '...' AND Language = 'fr_FR';

Double every apostrophe inside the text (`'` becomes `''`), set `Language` to
the target locale code, and keep an even number of single quotes on each
`UPDATE` line.

## Rule 3: preserve every token verbatim and join per locale

Localized strings contain markup and placeholders resolved by Civ VI at runtime.
Copy tokens intact; only translate surrounding words:

- Icon tokens: `[ICON_Gold]`, `[ICON_Faith]`, `[ICON_Production]`,
  `[ICON_Movement]`, etc.
- Formatting tokens: `[NEWLINE]`, `[COLOR_...]`/`[ENDCOLOR]`.
- Numbered placeholders: `{1_Name}`, `{2_Cost}`, `{1}`, etc. Reorder them in
  the sentence if target grammar requires it, keeping the parameter number and
  suffix unchanged.
- Plural syntax: `{1_Count : plural 1?item; other?items;}`. Use the target
  language's Civ VI plural branches as verified in `decompiled/Assets/Text/Vanilla_<lang>.xml`
  (for example, `1?`, `2?`, `other?` for Russian and Polish; `1?`, `other?` for
  German, Italian, French, Spanish, and Portuguese).
- Locale-appropriate joining: do not blindly copy English spaces or commas
  around `{1_...}` placeholders into CJK or other scripts; use the target
  language's spacing and punctuation.
- Gendered languages: never inflect a standalone adjective/status key for a
  runtime-supplied noun if those nouns vary in grammatical gender; use
  invariant phrasing or a head noun.

## Rule 4: screen-reader style and plain punctuation

- Keep UI labels, values, and feedback terse and spoken-first, with the
  distinguishing word first. Match the capitalization conventions of the English
  entry while respecting target-language orthography (such as German noun
  capitalization).
- Use plain punctuation only in mod-authored strings: no em-dashes (`—`),
  en-dashes (`–`), or typographic/curly quotes (`“ ” ‘ ’`). Use plain ASCII
  quotes or hyphens (or standard corner brackets `「」`/`『』` where appropriate in
  Japanese or Traditional Chinese).
- Write strings in logical character order.

## Rule 5: match the game's official terminology and register

Do not translate Civ VI terms from memory. Harvest official terminology from:

- Base game: `decompiled/Assets/Text/Vanilla_<lang>.xml` (and `en_US/`).
- Expansions and DLCs: `decompiled/DLC/*/Text/*_Translations_*.xml` (especially
  `Expansion1` and `Expansion2`) alongside `decompiled/DLC/*/Text/en_US/`.

For example, the French terms in this mod come from `Vanilla_fr_FR.xml` and
expansion translations:

- Amenities -> Activités (not "Équipements").
- Housing -> Habitations.
- Appeal -> Attrait (Époustouflant, Charmant, Moyen, Peu accueillant,
  Repoussant).
- Policy -> Doctrine; Civic -> Dogme.
- Great People -> Personnages illustres; Great Works -> Chefs-d'œuvre.
- City-States -> Cités-États; World Congress -> Congrès mondial.
- Governors -> Gouverneurs; Grievances -> Griefs; Favor -> Faveur.
- Key Bindings tab -> Assignations; World Builder -> Éditeur de monde.
- Expansion product names (Rise and Fall, Gathering Storm) stay in English when
  the game keeps them in English ("l'extension Gathering Storm").

Match the register Civ VI uses in `<lang>` (check `LOC_META_*` advisor tutorials
and `LOC_OPTIONS_*` in `Vanilla_<lang>.xml`, such as German `Ihr`/`Euer` in
advisor prose, French `vous`, Italian `tu`, Japanese `です・ます`, Russian `вы`).

The mod also defines names for its own features (`Navigation Cursor`,
`Surveyor`, `World Scanner`, `Message Buffer`, `Map Tac`, `Bookmark`). Translate
these once upfront per language and reuse them identically across every file.

## Rule 6: spoken key-name convention

`LOC_CAI_KEY_*` in `cai_text_ui.xml`, `hotkey_symbol_names.sql`, and all prose
naming keys in `AccessibilityPediaText_CAI.xml`, `TutorialText_CAI.xml`, and
`tutorial_advisor_text_CAI.sql` must announce each key identically.
`LOC_CAI_KEY_SLASH` stays literal `/`, and physical letter bindings (`Q`, `E`,
`A`, `D`, ...) stay as Latin letters.

For French the convention is:

- Enter -> Entrée; Escape -> Échap; Space -> Espace; Tab -> Tab.
- Up/Down/Left/Right -> Haut/Bas/Gauche/Droite.
- Home -> Début; End -> Fin; Page Up -> Page précédente; Page Down -> Page suivante.
- Delete -> Suppr; Backspace -> Retour arrière.
- Ctrl -> Ctrl; Shift -> Maj; Alt -> Alt; "plus" stays "plus".

## Rule 7: never use `%s` or `%S` on localized text in Lua

Civ VI's Lua treats `%s`/`%S` as locale-sensitive and under some languages
misclassifies UTF-8 continuation bytes (such as `0xA0` in Simplified Chinese),
corrupting multibyte text. Mod Lua uses explicit ASCII whitespace classes and
central `ProcessText()` formatting; translators only supply text with tokens
intact.

## Registering the files in `src/CivViAccess.modinfo`

Every translated language must register its 9 content files (`modinfo_CAI.xml`
is already registered for all 12 languages) in three blocks:

1. Top-level `<Files>` — all 9 content files.
2. `FrontEndActions` -> `UpdateText id="CAI_LOC_FrontEnd"` — 5 files only:
   `cai_text_ui.xml`, `AccessibilityPediaText_CAI.xml`, `TutorialText_CAI.xml`,
   `hotkey_symbol_names.sql`, and `LeaderDescStrings_CAI.xml`. Do **not** add
   `tutorial_advisor_text_CAI.sql`, `GreatworkDescStrings_CAI.xml`,
   `WonderDescStrings_CAI.xml`, or `ReligionIconDescStrings_CAI.xml` here.
3. `InGameActions` -> `UpdateText id="CAI_LOC_Ingame"` — all 9 content files.

## Verifying and reviewing a completed language

1. Run the mechanical validator:
   ```powershell
   python .claude/skills/localize-language/scripts/verify_language.py <lang>
   ```
2. Run the repository check:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/Verify-Repository.ps1
   ```
3. Run a clean-context fresh-eyes review comparing `src/Text/<lang>/*` against
   `src/Text/en_US/*` and the harvested official vocabulary to catch factual
   mistranslations, terminology mismatches, register breaks, or dropped
   information.
4. Perform a final in-game check with Civ VI set to `<lang>` to confirm menus,
   leader picker, Civilopedia, tutorials, descriptions, and spoken key names
   read cleanly with no English fallback.

## Unofficial language registration (Czech `cs_CZ`)

Front-end and in-game `UpdateText` actions load `src/Text/languages.sql` at
order `-100` before the mod's strings. The SQL fills missing Czech settings
and preserves existing rows. Front-end `UpdateDatabase` targets the configuration
database, which has no `Languages` table.

Earlier testing found that `UpdateText` ran after the game built its display
language list. The effect of order `-100` on that list still needs an in-game
check. The player confirmed that registration during game startup works.

With the game closed, **Register unofficial languages** (Alt+R) in the installer
adds a marked block to `Base/Assets/Text/LocalizationDatabase_Data.sql` in the
selected installation. The installer keeps a first-use `.cai-backup` and skips
an identical block. **Uninstall** removes only that block, preserving subsequent
edits outside it. A third-party Czech registration stays untouched. Modified or
incomplete CAI blocks require manual review.

During packaging, `scripts/Add-ManualLanguages.ps1` combines the original PC
language rows in `installer/Core/LocalizationDatabase_Base.sql` with the installer's
marked Czech block. The release ZIP keeps `Optional/Czech/LocalizationDatabase_Data.sql`
outside `Base` so ordinary manual installations leave the language list alone.
When game data changes, compare the baseline with the unmodified game file
and verify the generated SQL against the current localization schema.

Run `dotnet run --project scripts/InstallerTests` from the repository root for
temporary-file tests. To check in game, restart after registration, select
Čeština under Display Language and check Czech speech and English fallback.
Switch back to a built-in language before uninstalling and check that the
entry disappears on restart.

Because Civ VI ships no base `cs_CZ` rows in `LocalizedText`, `src/Text/cs_CZ/hotkey_symbol_names.sql`
and `src/Text/cs_CZ/tutorial_advisor_text_CAI.sql` use `INSERT OR REPLACE INTO LocalizedText`
instead of `UPDATE` so all 116 strings are inserted even without a separate
`cs_CZ` base-game pack.

The embedded `installer/Core/languages.sql` follows `pl_PL` structurally, sets Czech's 3-form
plural rule (`PluralRule = 9`: `1?`, `2?`, `other?`), uses `en_US` as the
fallback language (`LanguagePriorities`: `cs_CZ` at 100, `en_US` at 50) and
default audio language (`English(US)`), and uses `Civ6_FontStyles_EFIGS.xml`
with `MinionPro-Medium.otf`.

## Locale

- `Locale.Lookup(tag, ...)` — looks up a localized string by tag, with optional format args
- `Locale.ToUpper(str)` — uppercase
- `Locale.Compare(a, b)` — returns -1, 0, or 1
