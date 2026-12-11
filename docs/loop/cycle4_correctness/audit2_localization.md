# Cycle-4 audit-2 — Localization / strings (B6, read-only)

**HEAD** `4acab3c22161d2bd4781433b538641b4edb4e4a5`. Dirty tree untouched (18 modified files
pre-date this audit; nothing edited). Method: `tools/parse_locres.py:parse_locres` re-run
in-memory over `extracted/raw/TAT/Content/Localization/Game/<locale>/Game.locres` for all
8 cultures, diffed against `game/data/generated/localization/{en,de-DE,es-ES,fr-FR,ja-JP,
pt-BR,zh-Hans,zh-Hant}.csv` + `sources.json`; `build/qa/w9/p3_string_audit.py` re-run live
(+TSV); `tools/build_port_copy_table.py --check` re-run; fontTools cmap audit (leaf B6-font,
spot-verified `art_nouveau_theme.gd:106-144`, `npc_clue_dialogue.gd:28,73-78`).
Prior claim under test: user log "3404 keys / 2946 en.csv mapped".

## B6-01 [P1] The 458 "unmapped" keys are duplicate English values, not a producer gap —
## but first-key-wins silently picks the wrong translation for 5–7 UI literals per locale

- **Both sides.** Producer: `tools/parse_locres.py:82-128` decodes every locres entry
  (en = 3404 keys, 0 empty) and `:136-137` writes them all sorted. On disk all 8 CSVs are
  byte-faithful: re-parse == CSV for de/es/fr/ja/pt/zh-Hans/zh-Hant exactly; en differs only
  by CRLF normalisation (289 values, `csv` universal-newline read artefact — raw bytes
  contain `\r\n` in all 4073 rows, and `sources.json == locres` exactly).
  Runtime: `game/src/core/localization.gd:189-256` builds `source → GUID` reverse map,
  first key wins (`:231-232`, `:251-252`); its own banner prints `2946/3404`.
- **Cause of 458.** en has **2946 distinct values**; 253 values are duplicated, wasting
  exactly 458 keys (180×2, 34×3, 12×4, 8×5, … 2×15: `Failure`/`Success` under
  `ST_PostMatch.PostMatch.Contract.N.*`). No key is unmapped by the producer; 458 keys are
  shadowed by an earlier identical English source. **Not** "genuinely unlocalized" en keys.
- **Loss is real, not cosmetic.** Per non-en locale 23–26 of the 253 duplicate groups have
  *divergent present translations*, and 3–5 groups have the first (sorted) key untranslated
  while a sibling is translated (fallback = English shown instead). Among literals the
  string audit classes *authored* (136 distinct), **5–7 per locale** are dup-affected, e.g.
  `Constables' Guildhall`: first sorted key `EB31B4…` is missing in **every** non-en locale,
  siblings carry 3 distinct translations (es `Jefatura` / `Jefatura de la policía` /
  `Bóveda de la jefatura`); `Calling Card` resolves first-key to the Chameleon-specific
  `Tarjeta de presentación predeterminada del Camaleón` in es; `Play` → `Jouer`/`Lancer`
  split in fr. Sites using bare `Loc.t("…")`/`loc("…")` inherit this; sites using
  `st_text(table,key)` (`ui_strings.gd:128-129`) are immune because the table row pins the key.
  Audit kinds live: `st_text=120, st_upper=103, loc=89, st_template=19, _loc(_upper)=10,
  loc_template=3, glyph_prompt=3, literal=2` — the 89 `loc` rows are the exposed surface.
- **Closer:** prefer `ST_*` key-pinned routing for dup-valued copy (already the house rule,
  `ui_strings.gd:132-135`); or make `Loc._source_to_key` locale-aware (value → {key:first
  translated in active locale}) so a missing first key falls through to a translated sibling.
  Add a dup-divergent census to the string-audit gate. Severity P1: wrong-context
  translations shipped in 7 locales, never a crash/GUID leak (`localization.gd:142-150`).

## B6-02 [P1] `st_port.json` is stale vs its own fail-closed checker (99/115 ≠ 100/116);
## `mission_prep_ui.location` is an orphan row with no live call site

- **Both sides.** Table: `game/data/expansion/st_port.json` header `count=100, sites=116`
  (matches `len(strings)`=100 and Σsites=116). Producer `--check`
  (`tools/build_port_copy_table.py:438-481`) recomputes **99 keys / 115 sites → exit 1**
  (live run this audit). Diff: exactly one key exists only in the file —
  `mission_prep_ui.location` (`text:"Location"`, site `mission_prep_ui.gd:608`) — and
  **no `loc("Location")` exists anywhere in `game/src`** (grep, 0 hits); line 608 is now
  `left_scroll.add_child(left)`. 23 generated rows differ only by line drift (e.g.
  `hud.clue_s_s` 3524→3528, `hud.waypoint` 6237→6284, `settings_ui.bound` 1211→1221);
  `w3.` hand-rows (48 keys) are preserved verbatim by design (`build_port_copy_table.py:
  300-377`), so their recorded sites are stale by construction and never refreshed —
  78/116 sites do not contain their text within ±7 lines (w3 sites are pure provenance
  fiction after any edit above them; runtime keys off `text`, `ui_strings.gd:71-78`, so
  translation routing is unaffected).
- **Census still passes.** The same `--check` run's fail-closed leg
  (`census_unrouted`, `:147-218,458-478`) reports **0 strict-unrouted distinct literals**:
  every loc-family literal in `game/src` is either in st_port (normalised) or in the
  extracted StringTable corpus. So the failure is byte-sync + 1 orphan, not coverage.
- **Note on the brief's "59 keys/66 sites (suite 225)":** suite 225 is
  `game/tests/probe_port_copy_445.gd` via `run_tests.gd:12138-12141`; its caption still
  reads "(59 keys / 66 sites, translations slot)" — stale vs live 100/116. The probe asserts
  only `strings.size()==count` and first-row round-trip (`:48-84`); it never freezes 59/66
  and checks no site validity. 59/66 was the generated subset at an older HEAD
  (`build_port_copy_table.py:229-235`); live split is **52 generated + 48 `w3.`** keys.
- **Dead rows beyond the orphan (leaf-verified):** `w3.contract_table_ui.host_co_op`
  and `w3.contract_table_ui.co_op_mode_pending_host_join` — their texts (`"Host Co-op"`
  etc.) have 0 code hits; sites now point at unrelated lines. And a **spurious generated
  row**: `mission_prep_ui.st_screens` text=`"ST_Screens"` — the builder's marker lookback
  (`build_port_copy_table.py:261-270`) stole the *table-name* first argument of
  `st_text("ST_Screens",…)` at `mission_prep_ui.gd:1717` for the marker comment at `:1720`.
  Likewise `settings_ui.bound`'s second site is fabricated (line 1223 is `loc(str(…))`,
  no literal). Site validity overall: **only 26/116 literals sit exactly on their recorded
  line** (21 generated + 5 w3); 90 do not. Runtime is text-keyed so this is provenance
  fiction, not a translation break — but the table cannot be trusted as a site map.
- **Closer:** regenerate (`python3 tools/build_port_copy_table.py`), decide
  `mission_prep_ui.location` (delete row or restore its call site), and either refresh w3
  sites on regen or drop site-pinning for w3 rows. (`port-copy-check` IS enforced —
  `Makefile:171-173,334` in `check-fast` — so `make check-fast` is currently red on this
  leg at HEAD; that is the correct fail-closed behaviour, just unnoticed.)

## B6-03 [P2] Per-locale completeness: non-en locales are faithful ~60% subsets of en —
## missing keys are upstream-unlocalized, and 516 of them are engine/dev namespaces

- **Both sides.** en locres = 3404 keys. Each other culture's locres is a strict subset
  (0 keys not in en, 0 identical-to-en values, 0 empty values):
  de-DE 2053 (60.3%), es-ES 2084 (61.2%), fr-FR 2076 (61.0%), ja-JP 2099 (61.7%),
  pt-BR 2089 (61.4%), zh-Hans 2106 (61.9%), zh-Hant 2107 (61.9%). The shipped CSVs match
  their locres exactly → **zero producer loss**; the gap is in UE's own `Game.locres`.
- **Composition of the ~1300 missing per locale:** 515–516 keys in 83–84 namespaces that are
  *entirely* absent from every non-en culture (`Engine`, `Core`, `AkAudio`,
  `FGroomVisualizationData` 74, `FNaniteVisualizationData` 37, editor/dev strings —
  never user-visible, correctly English-fallback). The user-facing remainder is mostly
  bare-GUID keys (680–694 of 1027 missing) plus `ST_Tools` (45–47/82), `ST_Credits`
  (~27/190), `ST_Screens` (7–8/109), `ST_Settings` (4–7/76). Runtime fallback is
  source-unchanged (`localization.gd:148-150`), so these present as English in-locale —
  faithful to UE behaviour (UE falls back to en source likewise), recorded here so the
  "~60% coverage" in `GOALS.md:100` is not misread as a port defect.
- **Placeholder parity is clean:** `{Name}`/`{0}` placeholder multiset mismatch vs en =
  0 in ja/pt/zh-Hans/zh-Hant, 2–3 in es/fr (e.g. es `ST_Screens…TimeLimit` case-flips
  `{matchDurationInMinutes}`→`{MatchDurationInMinutes}`; fr briefing `{Item}`→`{item}`) —
  upstream translator typos; `st_template` substitution (`ui_strings.gd:148-151`) would
  leave the placeholder verbatim in those 5 rows. P2, upstream-owned.
- **locmeta trap (faithful exclusion):** `Game.locmeta` binary lists 9 cultures incl.
  `it-IT`, but `DefaultGame.ini:119-127 CulturesToStage` = the port's 8 and there is no
  `it-IT/` locres dir. Port correctly ships 8 (`localization.gd:28-37`,
  `parse_locres.py:33`). `manifest_audit.py:1255` hard-requires exactly 8 CSVs.

## B6-04 [P2] Invented strings: live census reproduces 347/273/76 exactly;
## 67/76 rows are legitimately st_port-tracked, 9 rows are neither — tag every row

Live re-run (`build/qa/w9/p3_string_audit.py`, no floors): `total=349 routed=347
authored=273 routed_authored=273 invented=76`, `routed/total=0.9943`. This matches the
ratchet pins exactly (`tools/gate_ratchet.json gates.string_audit = {routed:347,
authored:273, invented:76}`; Makefile `string-audit` floors at `:202` are the older
306/195/112 — ratchet is stricter on routed/authored, looser on invented ceiling).
**The routed 373→347 "drop" is explained, not lost coverage:** `hud.gd` alone went
85→83 counted rows in this scan set vs older logs because `_logical_lines` (`p3_string_audit.py:
259-282`) now joins gdstyle-wrapped calls — but total fell 399→349 since the 2026-12-07
log (397 routed) mainly because 50 former `st_*`/`loc` rows were reclassified/counted
differently when files moved out of the scan set and `review_mode.gd` is excluded
(`:52`). The `-26`
cause owed since Cycle-2 (ADV08-07, `gate_ratchet.json` note) remains **unattributed**;
no evidence this audit of strings becoming unrouted (only 2 unrouted rows exist, below).

### Invented rows and verdicts (76 rows / 65 distinct literals)

Classification rule (audit `authored_match` `:224-243`): literal ∈ extracted StringTables
or locres `sources.json` (+ALL-CAPS variants) = authored; else invented. "In st_port" =
normalised text ∈ `st_port.json` (the tracked PORT COPY table is the closer for most).

| # | Literal (distinct, rows) | Sites | Verdict |
|---|---|---|---|
| 1 | `Thieves' Den` (3) | contract_table_ui:395, hud:6168, map_clues_overlay:747 | **KEEP — port copy, documented.** No authored map-name row; long-standing sole justification for the invented ceiling (`p3_string_audit.py:29-32`). In st_port. |
| 2 | `MOBILE QUALITY: ` (3), `Deposit` (2), `TUMBLER %d / %d` (2), `CLUE — %s: %s` (2), `Objective` (2), `The Chameleon is locked…` (2), `Locked - ` (2) | settings_ui:420/683/724; hud:1633-34,2967/6040,3528/4067,5098/5108; wardrobe:562/1191,1249/1342 | **KEEP — st_port-tracked** (`w3.`/generated rows). Real UI copy with no UE row; translatable via table once translations land (currently `{}` for all 100 keys). |
| 3 | Format wrappers ×6: `Target: %s\nLocation: %s\n\n%s`, `%s: %s[%d/%d]\n (£) %d`, `%s: %s [%d/%d]%s\n%s`, `%s: %s%s\n %s`, ` — LV %d`, `Intel:\n` | contract_table_ui:374,382; hud:3513,5102,5116,4129 | **KEEP — st_port w3/generated** (verified normalised-in-table). Layout glue around authored heads; should never be translated word-by-word. Acceptable, but each is a permanent invented row. |
| 4 | Error/debug copy ×3: `The contract catalog could not be read… Run python3 tools/parse_contracts.py…`, `The Black Market catalog could not be read (%s)… parse_unlocks.py…`, `Black Market unavailable` / `The authored catalog is missing…` / `No item selected` / `Select an item from a table.` / `Insufficient funds…` | ledger_ui:700,862,1011-1023,1121 | **KEEP (error path) / STRIP-INSTR (see B6-06)** — st_port-tracked, only shown when generated data is missing; but telling players to run `parse_contracts.py` is developer copy in a shipped UI. Tag: closer = move to `push_warning`, keep neutral player text. |
| 5 | Credits inventions ×4: ` — OtherSide Entertainment / Megabit`, `Warren Spector — Studio Director`, `Paul Neurath — Executive Producer`, `Godot 4.7 Port — TAT-2` | main_menu:1061,1116-1118 | **KEEP — port credits, st_port-tracked.** No UE row exists (grep extracted ST: 0 hits for Spector/Neurath). `Godot 4.7 Port — TAT-2` is honest port attribution. |
| 6 | Free-play/prep copy ×4: `FREE PLAY: GUILDHALL CLEANOUT`, `DEPLOY CONTRACT`, `[H] Difficulty toggle · [R] Mode toggle · [SPACE/F] PREPARE`, `A shadowed mark in Kilcairn…`, `Time Limit: Unlimited`, `Free play: clean out the location…`, `Active contract: %s`, `Target: %s` | contract_table_ui:274,295,600; mission_prep_ui:1581,1638,1703,1721,1723 | **KEEP — st_port-tracked EXPANSION copy** (free-play has no UE contract row). `Time Limit: Unlimited` duplicates shipped `Unlimited` (locres) — re-route candidate, not a strip. |
| 7 | HUD one-offs: `Stashed`, `[LMB] PLACE WAYPOINT · [TAB] / [ESC] CLOSE MAP`, `Lockpicking`, `Esteemed Colleague -`, `NOTICE`, `Heist`, `Reach Escape Gate`, `Tactical Map`, `Waypoint` | hud:1615,1831,2954,3221,3528,5099,5115,6174,6280 | **KEEP — st_port w3 rows** (all normalised-in-table). `Esteemed Colleague -` is a prefix-shave of authored briefings (`extracted ST_Missions_*_LootTheRoom.json:11` etc.) — audit correctly refuses prefix inference (`:238-243`); keep as port copy or route to a briefing row. |
| 8 | Settings/mobile ×6: `x%.1f`, `Touch Look`, `Reset Bindings`, `Reset this binding`, `PRESS ANY KEY · [ESC] CANCEL`, `BOUND: ` | settings_ui:524,680,931,957,1192,1221 | **KEEP — st_port-tracked.** `x%.1f` is a format fragment presented as a copy row — harmless but noise; closer = exempt format-only literals in `is_copy` (`:205-213`). |
| 9 | Wardrobe ×7: `Loadout Slots`, `Drag to Rotate`, `Locked - not owned`, `Empty slot`, `Select a tool below to fill this slot`, `not owned`, `No outfits found for this thief.` | wardrobe_ui:728,819,1249,1333,1337,1343,1738 | **KEEP — st_port-tracked.** `Locked - not owned` (1249) + `Locked - `+`not owned` (1342-43) is one sentence split two ways — both tracked; untranslatable word order in every locale. Minor. |
| 10 | Loot-container ×6: `[Opened]`, `[Picking Lock...]`, `Display Safe`, `Locked Chest`, `Safe Lock`, `Noble Relic`, `Noble Relic #%d` | loot_container:483,510,637,639,642,859,869 | **KEEP — st_port-tracked** (generated rows). Generic container names; no UE row. |
| 11 | `[HOLD] ` (2) | loot_container:539,549 | **STRIP from invented count — false positive.** `glyph_prompt` kind: prefix glued to an `InputGlyphs.prompt` result; not copy. Audit counts group(2) as literal (`:316-326`). Closer = exclude glyph_prompt prefixes from `is_copy`, or accept as permanent +2. |
| 12 | `☠ %dm` (1, **unrouted literal**) | hud:5804 | **FIX (P2)** — plain `.text =` assignment, never enters `Loc`. Skull glyph needs SystemFont rescue (B6-05). Closer = route via `loc()` + st_port row, or exempt as HUD chrome. Only other unrouted row: hud:1612 format-only `%s: %s\n%s: %s\n%s %s` (stash-confirm wrapper around authored `st_text` heads at :1613-14) — **KEEP, false-positive class**: heads are routed, wrapper is layout. |
| 13 | `Contract` at contract_table_ui:397 is in st_port **and** in extracted ST values **and** en values | — | **TAG ERROR (P2):** st_port row `contract_table_ui.contract` duplicates authored copy (only such overlap; 18 other st_port texts coincide with en *values* via `w3.` rows e.g. `Cancel`, `Crank`, `First Floor` — those are locres-only sources the ST ruler refuses, `build_port_copy_table.py:161`). Runtime: `_port_translation` checks port first (`ui_strings.gd:111-114`) but translations are `{}`, so falls through to `Loc.t` — harmless today, first-wins trap tomorrow. Closer = delete the `Contract` st_port row, route via its ST key. |

**Net provenance verdict:** 74/76 invented rows are routed and st_port-tracked — invented ≠
smuggled; they are declared port copy. 2 rows are audit false positives (`[HOLD] ` ×2,
stash wrapper), 1 is a genuine unrouted literal (`☠ %dm`), 1 row double-classifies
(`Contract`). No invented string is presented as authored in code: every site carries
either `## PORT COPY (no authored row)` or a `w3.` table row. The exception class is
B6-06 wording, not provenance fraud.

### B6-04b [P1] ~24 display strings bypass BOTH audits entirely (const/return/concat/glyph paths)

The 349-row audit and the builder census only see loc-family first-arg literals and
`.text=` literals. Leaf grep census (verified sites below) found **17 invented + 7 authored
distinct display texts** that reach labels with no routing call — invisible to both gates,
which is why both report green. Spot-verified live:

| Literal | Site → consumer | Class |
|---|---|---|
| `"• Reconnoiter the landmark for clues."` | `contract_table_ui.gd:375` → `_intel_lbl.text :382` | invented, bare var |
| `"Requires Level %d and Contract %d"` / `"Requires Level %d"` / `"Requires Contract %d"` | `unlock_catalog.gd:323,325,327` (`lock_reason`) → `ledger_ui.gd:1063 _preview_status.text` | invented, bare returns |
| `"Location: %s\n"` | `ledger_ui.gd:776` inline `.text` concat | invented |
| `"XP earned"` const | `post_match_ui.gd:36` → `loc(PORT_XP_EARNED) :98` | invented; comment `:33-34` claims "census-visible" — false, both tools miss const args. Only 2 `loc(CONST)` sites exist |
| `PORT_OBJECTIVES/PORT_INFOGRAPHICS/PORT_VIDEO` consts | `tutorial_ui.gd:52,53,58` → `:369,371,474` bare returns | invented |
| `"Novice"/"Thief"/"Master Thief"` | `contract_table_ui.gd:518,520,521` bare returns into routed template `:522` (contrast routed `mission_prep_ui.gd:1821-1824`) | authored, unrouted |
| `DESKTOP_QUALITY_LABELS=["Low","Medium","High"]` | `settings_ui.gd:17` → `add_item` `:745,:1071` | authored (locres), unrouted |
| `"%s / %s SWITCH TAB · %s BACK"` | `settings_ui.gd:840` → `:849`; comment `:837` claims "audit counts no invented string" — that is the problem, not a pass | invented fragments |
| `" · [BACKSLASH] TO SWAP"`, `"[ UNBOUND ]"` | `settings_ui.gd:1168,1185` concats into routed buttons | invented fragments |
| `"That input cannot be bound here."` | `settings_ui.gd:1223` inside `loc(str(…))` — non-literal arg, census-invisible (also dup of `core/input_rebinder.gd:202`) | invented |
| `"(None)"`, `" · Lv "` | `wardrobe_ui.gd:1808,1396` → `btn.text :1413` | invented |
| `DEVICE_LABELS {"kb":"Keyboard / Mouse", … "touch":"Touch"}` | `input_glyphs.gd:30` → upper-cased at `settings_ui.gd:1162` (`"Gamepad"` is authored) | invented, glyph class |
| `PORT_DEN="Thieves' Den"` | `tutorial_ui.gd:54` → `:373` bare return; text IS in st_port (`w3.map_clues_overlay.thieves_den`) but no `loc()` here → no lookup | tracked-but-unrouted |

Closer: route these through `loc()`/st_port (consts → literals at call site or a census
rule for `loc(CONST)`), register the invented ones in st_port, and extend
`p3_string_audit.py`/`census_unrouted` with a return/const display rule. Until then
"routed=347/349" overstates true UI coverage by ~24 strings. Related structural blind
spots (leaf): `settings_ui._label(key,fallback)` helper (`:200-202`) hides ~40 call-site
fallbacks from the builder census; `hud.gd` local `_loc` (`:5536-5544`) skips the st_port
pre-pass (its strings are authored, so impact is nil today); `.t("…")` direct calls are
not matched by `LOC_RE`.

## B6-05 [P1/P2] Fonts: Latin fully covered; CJK tofu-free only on ThemeScript controls;
## no Arabic/bidi (faithful), one SystemFont dependency, ZWSP hole

- **No engine-level font config.** `game/project.godot` has **no `[gui]` section** (no
  `default_font`/`default_font_fallback`); only `locale/fallback="en"` (`:34-36`). The
  chain is code-side: `game/src/ui/art_nouveau_theme.gd:131-144` attaches
  `f.fallbacks=[HK,SC,JP]` (`:109-113`) to every display face. `set_locale`
  (`localization.gd:115-123`) never selects fonts per locale — one HK-first chain serves
  ja/zh-Hans/zh-Hant. Leaf fontTools cmap audit (not re-run here): all 8 locales' unique
  chars covered via primary+chain except U+200B.
- **CJK ordering risk (P2 fidelity, not tofu):** HK Serif alone covers 1242/1354 ja chars
  and 1345/1755 Hans chars → Japanese kana/Hans glyphs prefer Traditional forms; UE ships
  per-culture NotoSansJP×9 (on disk, unused — only 13 of 64 extracted TTFs are referenced
  in code). Closer = per-locale fallback order in `_port_translation`-style locale lookup.
- **Bypass paths lose the chain (P1 for CJK dialogue):**
  `game/src/quests/npc_clue_dialogue.gd:28,73-78` loads Alata raw, never sets
  `fallbacks` → NPC dialogue body (`:151,157`) tofu in ja/zh. Verified live.
  `main_menu.gd:682-683,742-743` direct Raleway/Serif load (buttons rescued at `:685-687`,
  logo-missing title path not). All `Label3D` set no font → engine fallback:
  `clue_item.gd:67-73` and `loot_item.gd:124-130` carry *localized* titles (CJK depends on
  built-in fallback, unverified); `guard_ai.gd:776-781` ASCII-only — safe.
  `ThemeDB.fallback_font` draw_string sites (`hud.gd:961,6495,6545`,
  `map_clues_overlay.gd:946,964`) likewise bypass the shipped chain.
- **ZWSP U+200B hole (P2):** 2 en rows (`Associate Community Manager\u200b` etc.) use a
  char absent from SerifBold/SpecialElite/Balthazar/Abel/PermanentMarker/Caveat/Faculty
  **and** all 3 CJK faces — present only in Raleway/Alata. Trailing zero-width → cosmetic.
- **Emoji/icons:** 0 emoji, 0 PUA (U+E000–F8FF) chars in any CSV; icons are textures
  (`input_glyphs.gd`). Sole symbol need `☠` U+2620 (`hud.gd:2002-2024`, and the unrouted
  `☠ %dm` at `:5804`) is absent from all 14 shipped faces → rescued by the game's only
  `SystemFont` (`hud.gd:2010-2012`, host-dependent names incl. `DejaVu Sans`). On a fontless
  host this glyph boxes. Closer = ship a symbols TTF or draw the skull procedurally.
- **Arabic/bidi: faithful absence, not a gap.** `DefaultGame.ini:119-127 CulturesToStage`
  = exactly the 8 shipped; no ar/he in locmeta, no `structured_text_bidi_override`/
  `TEXT_DIRECTION` anywhere in `game/src` (grep 0 real hits). If an Arabic locale is ever
  added it needs full bidi work — out of scope vs UE ground truth today.

## B6-06 [P2] Developer instructions shipped as player-visible error copy

`ledger_ui.gd:700` ("…Run python3 tools/parse_contracts.py and reload") and `:862`
("…Run python3 tools/parse_unlocks.py…") are loc-routed through st_port, so they translate
cleanly into 7 locales telling players to run pipeline scripts. Closer = player-neutral
text ("catalogue unavailable — restart the game") + `push_warning` with the command.
Grouped with rows 4 above; STRIP the instruction, keep the error state.

## B6-07 [P2] Audit scope holes (measurement, not strings)

- `p3_string_audit.py:52` excludes `review_mode.gd` outright (541 lines; its HUD strings
  at `:476,497,511,538` are debug chrome — exclusion is defensible but silent).
- Scan set = 27 files of 135 `game/src/**/*.gd`; outside it, only 6 `.text=` copy literals
  exist (guard `ZZZ` ×2, review_mode ×4) — verified census. But HUD-bound literals in
  unscanned files (`world_pickup.gd:264`, `loot_inventory.gd:337`,
  `mission_controller.gd:7103` `show_toast` calls with variable text) are invisible to
  both audits; `loot_inventory.gd` is **currently dirty in-tree** — its strings are
  unmeasured at this HEAD+worktree state.
- Ratchet staleness: Makefile floors (306/195/112) lag ratchet pins (347/273/76);
  `GOALS.md:100,126` quotes 389/285/104 from 2026-12-07. Three different "live" numbers
  in tree. Closer = single-source the floors from `gate_ratchet.json`.
- `ui_strings.gd:91-99` `_port_translation` calls `loc0.has_method("current_locale")` —
  no such method exists (`localization.gd` exposes `get_locale():94`); probe
  `probe_port_copy_445.gd:76-84` passes only because translations are all `{}`
  (falls to `OS.get_locale()` garbage like `en_US`, never matching a translated row).
  **Latent P1:** the moment any st_port translation is filled with codes like `de_DE`,
  it will never resolve. Closer = `get_locale()` + normalise `de_DE` code form
  (`localization.gd:28-37` codes use `_`, locres dirs use `-`). Consequence today:
  **100/100 keys carry `translations:{}`**; 19/100 fall through to `Loc.t` and translate
  via locres where the GUID exists in-locale (16–17 of 19 in de/fr/ja), **81/100 render
  English source in every locale** — by design until translators fill the slots, but the
  slots are currently unwritable-in-effect due to the `current_locale` bug. Suite 225's
  probe cannot catch any of this (dict-presence check only, `probe_port_copy_445.gd:61-68`).

## B6-08 Verified-clean (no defect)

- `parse_locres.py` reproduces all 8 CSVs from shipped locres (0 producer loss, above).
- `sources.json` == en locres exactly; `Loc` reverse map 2946/3404 explained, not a bug
  in the map builder (`localization.gd:237-256` JSON path, CSV fallback `:208-232`,
  `.translation` fallback `:262-280` all present).
- Placeholder `{}`/`%s` parity across locales: clean except 5 upstream rows (B6-03).
- No raw GUID ever returned to UI (`localization.gd:148-150`); `t_stats` instrumentation
  (`:164-177`) present.
- UTF-16 markup strings (`<img id="LStick"/>`, `<Highlight>` — 36 en rows) pass through
  `Loc.t` verbatim; whether UI BBCode strips them is a rendering-leaf question, not loc.

## Severity roll-up

| ID | Sev | One-liner |
|---|---|---|
| B6-01 | P1 | 458 = dup English values; first-wins picks wrong/missing translation for 5–7 literals/locale |
| B6-02 | P1 | st_port stale 100/116 vs checker 99/115; orphan + 2 dead w3 rows + spurious `ST_Screens` row; only 26/116 sites point at their literal |
| B6-04b | P1 | ~24 display strings (17 invented + 7 authored) bypass both audits via const/return/concat paths — gates green, strings English-only |
| B6-05a | P1 | CJK tofu on Alata dialogue, Label3D titles, fallback-font draw_string paths |
| B6-07d | P1(latent) | `_port_translation` probes nonexistent `current_locale()` — st_port translations can never resolve |
| B6-03 | P2 | ~60% non-en locres coverage is upstream; 516 dev-namespace keys correctly en-only |
| B6-04 | P2 | 76 invented = 65 distinct, 74 routed+tracked; 2 false positives, 1 unrouted `☠ %dm`, 1 double-classified `Contract` |
| B6-05b | P2 | HK-first CJK order (wrong regional forms), ZWSP hole, SystemFont skull dependency |
| B6-06 | P2 | `parse_contracts.py` instructions shipped as player copy (×2) |
| B6-07 | P2 | Audit scope/floor drift: 3 conflicting live numbers; review_mode excluded; unscanned HUD-bound files |

Not verified (no Godot run this audit): runtime `.translation` import equality vs CSVs,
built-in fallback font CJK coverage, BBCode/`<img>` rendering of locres markup rows.
