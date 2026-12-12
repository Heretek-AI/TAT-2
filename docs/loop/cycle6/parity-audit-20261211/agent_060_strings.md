# Agent 060 — Text/string fidelity and missing/placeholder copy (2026-12-11)

Scope: ROSTER row 060. Read-only except this file. Sources: ROSTER.md, r2wave
INDEX/LEDGER + shard agent_060 (slice 0x1442fb333–0x144418f85, GAS/Online —
no string-table code, noted only), extracted StringTables + locres,
generated tables/localization, `game/src/ui/ui_strings.gd`,
`game/src/core/localization.gd`, text consumers in `game/src/**`, footage
`STEAM Full Mission 2026-12-03 18-33-13.mp4` frames extracted to
`/tmp/opencode/parity-audit/agent_060/f_<sec>.jpg` (960x540, manual read; no
tesseract on PATH). Targeted r2: **not run** — no native address was needed
for a data-fidelity verdict; the one native question is marked
STILL_UNVERIFIED below instead of guessed.

## Census (all re-derived this session)

| Corpus | Count | Check |
|---|---|---|
| Extracted StringTables `extracted/json/StringTables/**` | 54 files, 1,687 keys | parsed `StringTable.KeysToEntries` |
| Generated `game/data/generated/tables/StringTables/**` | 54 files, 1,687 rows, 0 empty | **identical to extracted: 0 mismatched files** |
| StringTable template rows (value contains `{…}`) | 123 | e.g. `ST_HUD.RespawnTimer` = `Time Until Respawn: {Time}` |
| StringTable duplicate values | 83 values ×>1 (1,555 unique of 1,687) | reverse-map ambiguity (see F1) |
| Locres EN `extracted/raw/.../Game/en/Game.locres` | 3,404 entries, 0 empty | `parse_locres.py` decode |
| Locres non-EN (8 cultures total incl. en) | de-DE 2,053 / fr-FR 2,076 / ja-JP 2,099 / es-ES 2,084 / pt-BR 2,089 / zh-Hans 2,106 / zh-Hant 2,107 | generated CSVs match these counts exactly |
| `tools/parse_locres.py --check` | **PASS** (8 locales identical) | CSVs + `sources.json` in sync with locres |
| `game/data/generated/localization/sources.json` | 2,946 unique EN sources → candidate-key **lists** | 3,404 − 2,946 = 458 duplicate-valued entries |
| Port consumers (`UIStringsScript.`/`UIStrings.`) | 433 calls: st_text 140, st_upper 132, st_template 27, loc 123, loc_template 4, t 6, raw 1 | hud.gd 86, post_match_ui 53, mission_prep 33, wardrobe 31, ledger 29… |
| st_* unique (table,key,fallback) parsed | 166 unique / 284 calls | **0 missing from generated tables** |
| `## PORT COPY (no authored row)` markers | 70 lines in game/src | `game/data/expansion/st_port.json`: 100 entries, **0 with translations** |
| `tools/build_port_copy_table.py --check` | **FAIL** exit 1: "table out of sync … (expected 99 keys / 115 sites)" | F2 |
| Direct `.text = "…"` literals not via UIStrings/Loc | 50 lines, mostly `""`, `∞`, `?`/`!`/`ZZZ`; real copy: `settings_ui.gd:748` "RESET DEFAULTS", `review_mode.gd:532` dev hint | — |

`ui_strings.gd:5-6` claim (54 tables / 1,687 rows) is **correct**.

## Findings

### F1 (critical) — `sources.json` shape vs runtime loader: all non-EN localization silently dead
- Producer (B6-01): `tools/parse_locres.py:131-155` `build_sources()` emits
  `{english_source: [candidate_keys…]}` with authored `ST_*` keys first;
  `tools/test_parse_locres.py` asserts exactly this (suite passes).
- Runtime: `game/src/core/localization.gd:259-278`
  `_load_reverse_map_from_json()` expects the old `{key: source_string}`
  shape: `src = str(parsed[key_v])` on an **Array** value yields garbage
  keys like `["ST_Screens.Screen.MainMenu.Play"]`, keyed by the English
  text itself. It then returns `true` (`_en_key_count > 0`), which at
  `localization.gd:215` **blocks** the CSV and `.translation` fallbacks.
- `t()` (`localization.gd:143-165`) does a single-key
  `TranslationServer.translate(key)` — there is no candidate-list /
  first-translated consumer anywhere in `game/src` (grep: no hits).
- Net effect: English is masked by passthrough (`t()` returns the source,
  line 160), so the game *looks* correct in EN footage/parity, but every
  non-EN locale resolves nothing. Fix: teach
  `_load_reverse_map_from_json`/`t()` the source→[keys] contract (or
  regenerate a key→source map and accept GUID shadowing). This is the
  single largest string-fidelity defect found.

### F2 — Port-copy table drift, zero translations
`build_port_copy_table.py --check` FAILs (expected 99 keys/115 sites vs
100-entry `st_port.json`); all 100 entries have `"translations": {}`.
`ui_strings.gd:89-105` consults st_port first, but with no translations it
is currently a pass-through registry. Additionally `hud.gd:5897` `_loc()`
and `main_menu.gd:939` `_loc_upper()` call `Loc.t` directly, bypassing
`UIStrings` st_port routing (`mission_prep_ui.gd:1863` delegates correctly
via `UIStringsScript.t`).

### F3 — Template engine cannot render UE FText plural/ordinal forms
`ui_strings.gd:154-163` `st_template` only does `{name}` replacement.
Authored `ST_GeneralUI.Format.Ranking` =
`{RankNum}{RankNum}|ordinal(one=st,two=nd,few=rd,other=th) PLACE` (same
form in locres as `ST_InGameUI.Format.Ranking`) would leak the
`|ordinal(…)` syntax verbatim. No consumer of `Format.Ranking` exists in
`game/src` (only `Format.Distance` at `hud.gd:6766`) → ranking display is
**STILL_UNVERIFIED / unimplemented**, not merely mis-formatted.

### F4 — Placeholder copy shipped in authored data (port currently doesn't surface it)
- `ST_DialogueDefaults.json:6-7`: `Default` = `PLACEHOLDER DIALOGUE`,
  `LoremIpsum` = "Lorem ipsum dolor sit amet…". Grep of `game/src`: **0
  consumers** of `ST_DialogueDefaults`/`PLACEHOLDER DIALOGUE`.
- Locres/StringTables also carry `[TEMP] Guildhall RANDOM Heist [TEMP]` and
  `[TEMP] YOU'RE OFFLINE! … coming soon!` (`ST_Screens.Screen.MissionLobby.
  RandomQuestTitle/Description`), and a long lorem-ipsum clue text under a
  bare GUID (`sources.json` key `77F24536…`).
- Shipping-exe UTF-8 `strings.txt` grep for "PLACEHOLDER DIALOGUE" = 0
  hits, but StringTables are packed data assets, not exe strings — whether
  these rows are reachable in the shipped UI is **STILL_UNVERIFIED**.
  Parity risk is low (port doesn't consume them) but they must not be
  "cleaned up" as if proven dead.

### F5 — Minor fallback mismatches (11 st_* fallbacks ≠ authored)
10 are benign caps-only (`PLAY`/`MAP`/`[HOLD] PING MENU`… — `st_upper`
upper-cases the authored row anyway). 1 is real:
`ST_ThievesDen.CityMap.ConfirmJoinLobby` authored value contains `\r\n`
between sentences; the port fallback literal contains a literal `\\n` —
if the table row were ever missing, players would see `\n`. Key exists
today, so cosmetic only.

### F6 — "Mission: " objective prefix has no authored row
Footage HUD shows `Mission: Steal Warburg Effigy` (07:00 onward). No
StringTable value contains `Mission:` (verified). Authored objective is
`Steal {Item}` / `Purloin {Item}` (`ST_Quests_General.
StealItemObjective.Default/.Purloin`); port comments at `hud.gd:2382,5388`
reference the same formation. The prefix is almost certainly BP chrome
(locres has a generic `{Label}: {Objective Text}` GUID `E4665E71…`), but
the exact shipped format string is **STILL_UNVERIFIED**.

## Footage verification (manual read of extracted frames)

| t (s) | On-screen text read | Port/authored source | Verdict |
|---|---|---|---|
| 2 | `THICK AS THIEVES` / `PLAY SETTINGS CREDITS QUIT` | `ST_Screens.Screen.MainMenu.*` (`Play`…) + upper | match |
| 60 | Den: `✕ CHANGE DECORATION`, nameplate `Johnny Cipher` | `loc("Change Decoration")` `den_decoration_pedestal.gd:70`; EN locres ✓, no ST row (st_port) | match (locres-only copy, correctly routed) |
| 180 | Settings: `GENERAL VIDEO AUDIO CONTROLS`, `Display Monitor/Default_Monitor/Windowed/1920 x 1440/…`, `B BACK` | `ST_Settings` labels + `ST_Screens.Screen.Back` | match (values are runtime state) |
| 420 | `Mission: Steal Warburg Effigy`, `451`/`420` counters, `Guildhall Key`, `MAP [HOLD] PING MENU`, reticle `Already Have Key`, `LAUNCH`/`THROW` prompts | `ST_Interactables.ErrorDuplicateKey`, `ST_HUD.MapButtonLabel/PingButtonLabel`, `ST_Tools.Tools_Deploy_Launch` | match |
| 720 | Map: `CONSTABLES' GUILDHALL`, `AUTO/FIRST FLOOR/SECOND FLOOR/ROOFTOP/BASEMENT`, legend `Main Target/Contract/Escape Point/Clues/Loot Stash/Health Pickup/Ammo Cache`, `FLIP BETWEEN MAP AND CLUES RT` | `ST_MapTool.Guildhall.MapName`, `ST_MapTool.Legend.*`; flip line is locres-only EN | match |
| 1080/1800 | `£420`, `£1,355`, same mission line | runtime counters; port `hud.gd` `(£) %s` formats | shape match |
| 1440 | Map basement: `93:48`, `CONSTABLES' GUILDHALL BASEMENT`, `Kitchen/Office/???` | header = ST_MapTool; room labels/`???` are level-art text | header match; room labels STILL_UNVERIFIED provenance |
| 2100 | `Find the exit and escape with your loot!`, `2ND FLOOR EXIT`, `18:57`, `£4,855` | `ST_EndgameObjectives.EndgameObjective.EscapeWithLoot`, `ST_EscapeNames.GH.secondfloor` | match |
| 2240 | `MISSION SUCCESS!`, `Level 4`, `198/500`, `XP BREAKDOWN`, `Getaway Successful 100`, `Major Loot 0`, `Minor Loot`, `No Contract`, `Matchmaking Bonus`, `Difficulty Multiplier`, `Co-op Bonus`, `A CONTINUE` | `ST_PostMatch.XP.Breakdown` verified; remaining rows presumed ST_PostMatch (not each spot-checked) | match (partial spot-check) |

No placeholder/lorem text was observed on screen in any sampled frame.

## Unknowns (STILL_UNVERIFIED)
1. Native path by which ST_* keys become locres GUID namespaces in the
   shipping build, and whether shipped non-EN ever falls back to the
   untranslated bare-GUID keys (producer comment
   `parse_locres.py:138-145` asserts they ship untranslated; not re-proven
   here — no r2 run).
2. Reachability of `PLACEHOLDER DIALOGUE`, lorem clue, and `[TEMP]`
   RandomQuest copy in shipped UI.
3. `Format.Ranking` ordinal rendering in shipped UI (no footage frame
   sampled shows a rank).
4. Guard `?`/`!`/`ZZZ` indicators (`guard_ai.gd:2934,3203-3215`
   hardcoded) vs shipped faces — none observed in sampled frames.
5. `Johnny Cipher` nameplate = player handle, not authored copy; nothing
   to port-check.

## Bottom line
Generated StringTables and locres CSVs are byte-faithful to extracted data
(0 drift), and every footage-sampled English string has an authored row or
a correctly-routed locres-only/port-copy entry. The copy *data* is in
parity; the *runtime* is not: F1 (sources.json contract mismatch) breaks
all non-English display, F2 leaves port copy untranslated and drifted, and
F3 leaves ordinal/rank formatting unimplemented.
