# Agent 085 — UI/localization producers vs extracted tables

Scope: `tools/parse_umg.py`, `tools/parse_locres.py`, `tools/parse_tables.py`
(StringTable branch), `tools/parse_ui_colors.py` vs `extracted/json/UI/**`
(327 files, 225 `BPUI_*`), `extracted/json/StringTables/` (35),
`extracted/raw/.../Localization/Game/` (8 cultures), and the generated trees
under `game/data/generated/{ui,localization,tables}`. Read-only; no r2 run
(producer↔table diff is fully decidable from files; the r2wave shard for this
agent number, `agent_085.md` slice `0x145ee3733..0x146001385`, is OptimusCore —
not UI — and engine Slate style evidence already sits in r2wave `agent_018`
(`FCoreStyle::Create` `0x14148e6a0`, `FStarshipStyle` `0x1414ccc60`), which
covers engine styles, not TAT authored styles).

Verified live: `parse_umg --check` → `UMG_CHECK: files=225 ok`;
`parse_locres --check` → `CHECK PASS (8 locales identical)`;
`parse_ui_colors --check` → soft-pass "not generated yet" (see F5).

## Census (dropped / degraded, with examples)

### F1 — UMG layouts: 159/225 `reference_only`, only 66 consumable
All 225 extracted `BPUI_*` have a generated layout (225/225, 0 missing), but
`game/data/generated/ui/layout_dispositions.json` marks 159 reference-only
because their trees use widget types outside `UMG_BUILDABLE_TYPES`
(`tools/parse_umg.py:444-460`). Distinct types in trees: 147. Unsupported-type
layout counts (a layout counts once per type it contains): `CommonBorder` 29
(e.g. `BPUI_BlackMarket`), `BPUI_TutorialRichText_C` 20, `CommonLazyImage` 18,
`BackgroundBlur` 15, `BPUI_ButtonSecondary_C` 13, `Button` 10, `ScrollBox` 9,
`BPUI_InputActionIcon_C` 8, `BPUI_GamepadButton_C` 7, `CommonTileView` 6,
`CommonActionWidget` 6, `NamedSlot` 5, `ProgressBar` 4, `RetainerBox` 4.
Plus 15 layouts with no WidgetTree root at all (e.g. `BPUI_Reticle_Base`,
`BPUI_Reticle_Pickpocket`, `BPUI_Setting_Discrete`, `BPUI_BlackMarket_ItemBase`)
— documented absence in the cook, nothing to build from.
Consumers must hand-build these screens; the authored tree is reference only.

### F2 — UMG unknown fields: 1,990 dropped values (name kept, value discarded)
`parse_umg.py:8-11` records unknown properties by name in `unknown_fields`
and does **not** copy their values. Walking all 225 generated layouts: 1,990
unknown-field occurrences over 1,982 nodes; 162/225 layouts affected. Worst:
`bOverride_WidthOverride` 149, `bOverride_HeightOverride` 141 (low-loss —
flags whose values ride along in `WidthOverride`), then real authored values:
`Justification` 122 (text alignment, e.g. `BPUI_ConfirmationDialog`
`Text_Label`), `Padding` 116 (widget-level, e.g. `CommonBorder_2`),
`MobileFontSizeMultiplier` 104, `Background` 99, `TextTransformPolicy` 86,
`ShadowColorAndOpacity` 80, `VerticalAlignment` 50, `AutoWrapText` 48,
`MinDesiredWidth` 37 / `MaxDesiredWidth` 30 / `MinDesiredHeight` 24 /
`MaxDesiredHeight` 17, `Stretch` 32, `LineHeightPercentage` 28, `BrushColor` 27,
`bIsFocusable` 18, `BlurStrength` 15, `WrapTextAt` 14, `ScrollbarThickness` 11.
Known-set is `WIDGET_KNOWN`/`SLOT_KNOWN` (`parse_umg.py:39-89`).

### F3 — Styles: resolved style contents never emitted
- `Style` refs (152 widgets) are kept as name+path only (`parse_umg.py:354-356`);
  the referenced style asset's brushes/fonts/paddings are not inlined.
- Inline `WidgetStyle` on 29 widgets is unknown-field dropped wholesale:
  `Normal`/`Hovered`/`Pressed`, `BarThickness`, `Top/Bottom/Left/RightShadowBrush`,
  `NormalPadding`/`PressedPadding`, `BackgroundImage`, `FillImage`, `Disabled`.
- The 33 style Blueprints under `extracted/json/UI/Common/{Borders,Buttons,Text}/`
  (`BP_BorderStyle_Frame_*` ×8, `BP_ButtonStyle_*` ×4, `BP_TextStyle_*` ×21)
  have **no producer**: `parse_umg` reads only `BPUI_*`
  (`parse_ui_colors`/`parse_tables` do not match them either). Border/button/
  text style definitions exist only as name/path refs from F2/F3a.
- Font subfields dropped: `LetterSpacing` 37, `OutlineSettings` 31
  (`FONT_KEYS` keeps only FontObject/Typeface/Size/FontMaterial,
  `parse_umg.py:108`). Brush `OutlineSettings` dropped ×1 (trivial).
- Text: `Namespace` subkey dropped on 93/309 Text-bearing exports
  (`TEXT_KEYS` at `parse_umg.py:101-107` lacks `Namespace`; TableId/Key/
  SourceString/LocalizedString/CultureInvariantString are kept) — FText
  (locres, non-StringTable) widgets lose their namespace, so a
  `namespace.key` locres lookup cannot be reconstructed from the layout.
- Animations: 64 layouts carry 183 animation refs; only names survive
  (`parse_umg.py:546-558`) — tracks, curves, durations dropped.
- Slot-resolution failures are recorded as `slots_unresolved` (no content);
  cycle-guard nodes collapse to `{cycle: true, children: []}`.

### F4 — Localization: producer faithful; shipped gaps, not producer drops
`parse_locres.py` copies all 8 `Game.locres` verbatim (`--check` PASS):
en 3,404 keys; de-DE 2,053, es-ES 2,084, fr-FR 2,076, ja-JP 2,099, pt-BR 2,089,
zh-Hans 2,106, zh-Hant 2,107 (0 empty values anywhere). English keys absent
from non-en cultures: de 1,351, fr 1,328, ja 1,305 — overwhelmingly bare GUID
keys untranslated upstream; but 95–134 `ST_`-prefixed keys per culture are also
absent (e.g. `ST_BlackMarket.Gear.Glamour.Title`, `ST_Credits.Company.Aonic`)
and fall back to the English source at runtime. `sources.json`: 2,946 sources,
253 multi-candidate, **1,409 with no `ST_` candidate at all** (GUID-only ⇒
untranslated in every non-en culture; includes placeholder copy, e.g. the
lorem-ipsum source). Minor producer drop: `Game.locmeta` (138 B culture
metadata) is not read — `STILL_UNVERIFIED` whether anything consumes it.

### F5 — `ui_colors.json` missing from the generated tree (real gap)
`tools/parse_ui_colors.py` exists and is wired in `Makefile:147`, and the DA
is extracted (`extracted/json/UI/Data/DA_UIColorsData.json`: 4 palettes —
`UI.ColorPalettes.{Success,Error,Caution,Processing}` × Light/Dark), but
`game/data/generated/ui/ui_colors.json` **does not exist** in this tree
(generated `ui/` holds only `layouts/`, `layout_dispositions.json`,
`post_match_tips.json`, `stealthball_array.json`). `--check` soft-passes
(exit 0, "not generated yet"), masking the absence. Runtime
(`game/src/ui/art_nouveau_theme.gd:84,216-228`) therefore always takes the
fail-soft `_semantic_fallback` tokens — authored DA values never win.
The Light/Dark selection rule is honestly `STILL_UNVERIFIED` in both the
producer output and `art_nouveau_theme.gd:252`.

### F6 — StringTables: 35/35, 1,411/1,411 entries, no entry loss
`parse_tables.py:293-340` copies every extracted StringTable
(`extracted/json/StringTables/ST_*.json` → `generated/tables/StringTables/`):
1,411 `KeysToEntries` both sides. `KeysToMetaData` is `{}` upstream (checked
`ST_GeneralUI`) so generated `rows: 0` is not a loss. One join anomaly:
124 ST entry source strings are not found among en locres values, all
whitespace variants (e.g. `ST_MapTool` `Guildhall.ParadeSquare` =
`'Parade\r\nSquare'`, `Guildhall.MainOffice` = `"Chief\r\nConstable's\r\nOffice"`)
— source-string reverse lookup fails on these; why (locres holds a
space-joined twin, or ST-only) is `STILL_UNVERIFIED`.

### F7 — Stale generated dispositions vs producer HEAD
`layout_dispositions.json` (mtime 00:48) predates `tools/parse_umg.py`
(mtime 02:57): its census lacks `unknown_fields` and per-widget
`unknown_fields` that HEAD writes (`parse_umg.py:654,664-672`, A1-L3-12), so
the aggregate drop census (F2) had to be recomputed from the layouts
themselves. Layouts and dispositions share the 00:48 run — rerun
`make normalize` to refresh. (Cosmetic: the census dict at
`parse_umg.py:668-679` writes `layouts/consumable/reference_only` twice.)

### F8 — Non-BPUI UI assets with no UMG producer (102 files)
`extracted/json/UI/**` non-`BPUI_*`: 8 DataTables (covered → `generated/tables/UI/`,
10 files incl. curves), but no producer for: the 33 style BPs (F3),
`BP_CityMap`/`BP_MapNode` (world-space map widgets), `BP_Loadout_Entry`,
`RTM_LoadoutActor`/`RT_LoadoutActor` (render target), `BP_CinematicIntroLauncher`,
title-button materials (`M_/MI_TitleButton*`), `T_NewspaperMuseum_*` textures,
user enums/structs (`EControllerButtons`, compass sort struct). Fonts are
covered by a separate path (54 dumps in `extracted/json/Art/UI/Fonts/` →
`.ttf` under `game/assets/ue/fonts/` via `parse_tables.OUT_FONTS`).

## Unknowns
- Light/Dark semantic-palette selection rule: `STILL_UNVERIFIED` (F5).
- Whether the 124 whitespace-variant ST sources (F6) resolve in locres under
  a normalised form, and whether `Game.locmeta` is consumed (F4):
  `STILL_UNVERIFIED`.
- Footage cross-check of dropped style/widget fields (F1–F3) against the
  shipped screens: not done here — covered by agents 049/050/059/060 scopes.
- No targeted r2 was needed; engine-side style-set construction is already
  anchored by r2wave agent_018 (`0x14148e6a0` CoreStyle, `0x1414ccc60` Starship).
