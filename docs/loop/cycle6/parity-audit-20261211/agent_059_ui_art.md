# Agent 059 — UI art direction, themes, icons, animation, feedback

Scope: shipped skin (text styles, border/button brushes, semantic colours,
icon sheets, `WidgetAnimation`s) vs port theme/icons/previews, checked
against footage. Read-only; frames under `/tmp/opencode/parity-audit/agent_059/frames/`.
No targeted r2 run: art direction here is cooked data/textures, not native
code (grep of `docs/loop/cycle5/r2wave/agent_*.md` found no UI-art anchors;
r2wave `agent_059` in LEDGER is a VA slice, unrelated numbering).

## Census

- Shipped dumps: `extracted/json/UI/` = **327 JSON**, incl. `Common/Text/`
  22 text styles, `Common/Borders/` 8 border styles, `Common/Buttons/` 3
  button styles + 3 button widgets, `Components/` 7 panel/divider widgets.
- Textures: `extracted/assets/Art/UI/` 300 PNGs (603 files incl. `.import`);
  port mirror `game/assets/ue/Raw/Art/UI/` 300 PNGs; fonts 38 TTFs on disk.
- Animation: **183 `WidgetAnimation` instances** in dumps (hover/press/
  selected, hotbar shake/cooldown, reticle hit/lootable, toast show,
  compass pulse, objective write-in/strikethrough, …). All sampled
  MovieScenes: `TickResolution 60000`, `DisplayRate 20`.
- Semantic palettes: `DA_UIColorsData` = 4 palettes × Light/Dark.
- Port: 27 GDScripts in `game/src/ui/` (26,968 lines; `hud.gd` 7,438,
  `art_nouveau_theme.gd` 939, `status_icon.gd` 236, `tool_preview.gd` 271).
  Theme used by 11 screens (authored-frame/filigree/modal grep).
- Footage sampled (s): 5, 30, 60, 90, 180, 300, 600, 1200, 1500, 1800,
  2100, 2240 of 2255.75 s, 3840×2160.

## Shipped skin (authored values)

| Element | Authored (dump) |
|---|---|
| Header | `BP_TextStyle_Header`: CF_Balthazar 54, `#99D8E5`, shadow (1,2) `#BF000000` |
| MenuButton | CF_Balthazar 48 (inherits Base colour) — `extracted/json/UI/Common/Text/BP_TextStyle_MenuButton.json` |
| Base | CF_Raleway 38, `#D6F7FE`, same shadow |
| Numbers / White | CF_FacultyGlyphic 32 `#99D8E5` / 55 `#FFFFFF` |
| Handwritten / Typed | CF_PermanentMarker, black, no shadow, **LetterSpacing 40** / CF_specialElite 42, black, **LS 32** |
| MapTool_Handwritten | CF_Caveat 28 |
| Session list | Abel-Regular 24 `#FEFEFE`; Small_Subdued `#969696`; Subdued/MenuHeadings `#668A8E`; PlayerReady `#B6EFB0` |
| Frame_Primary | Box, `T_PanelFrame_Primary` 1024², margins L/T/R/B 0.2/0.4/0.2/0.3, no tint |
| Frame_Ornate | Box, `T_boxFrame_ornate_2`, margins 0.22/0.32/0.22/0.22, tint **`#668A8E`** |
| Frame_Secondary / Simple / clueEntry / ledgerEntry / line / Smoke | margins 0.1-0.3, `T_boxFrame_ornate_3` / `S_ButtonFrame_Simple` tint `#7F74A6A8` / `T_clue_bg` tint `#EBEAE0` / `T_ledgerEntryBorder` / `T_lineBorder` tint `#668A8E` / `M_UI_Smoke` |
| Button Primary | `T_PanelFrame_Primary` Box margin 0.3, padding 32/48/32/32 |
| Button Base / Simple | Base: NoDraw brush + MenuButton text; Simple: `S_ButtonFrame_Simple` tint `#7F74A6A8`, padding 32² |
| Semantic colours | Success Light `#8BFF92`/Dark `#4D9754`; Error `#FF8773`/`#AF423A`; Caution `#F9F7AA`/`#B39F4A`; Processing `#85CCE2`/`#438FAC` (`extracted/json/UI/Data/DA_UIColorsData.json`) |
| Divider | `T_Divider` (`BPUI_DividerLine`) |

## Footage look & motion (timestamps)

- **00:30** Den: prompt = white circled `X` keycap + periwinkle text
  `TURN OFF`; thin purple compass line top-centre; lavender portrait card
  top-right (`Johnny Cipher`, level badge `4`).
- **01:30** Ledger/Journal: `LB`/`RB` white keycaps; active tab teal,
  inactive white; `YOUR TOTAL ASSETS: £26,275` inside thin **ornate oval
  frame**; preview card with scrollwork corners, green `✓ PURCHASED`,
  item name + italic description; tables = hairline teal rules only;
  **pink padlock** = locked, **green ✓** = owned, prices in
  FacultyGlyphic-like numerals; `BACK B` bottom-right. Preview shows the
  character portrait, not a spinning tool.
- **03:00** Settings: dark translucent panel, thin teal scrollwork corners
  (no inner hairline/diamond), `GENERAL` teal-active, white Raleway rows,
  triangle steppers, **diamond slider handles**, teal scrollbar,
  teal-checked Motion Blur box, `B BACK`.
- **05:00** HUD: italic lavender objective, `£0`, bottom-left hotbar =
  thin line icons with `+` pips, bottom-centre **Light Gem** = dark blue
  disc in ornate ring (unlit).
- **10:00** HUD feedback: slanted red health bar, skull compass POI,
  circle+cross zipwire reticle, red claw detection marks, gem lit cream.
- **20:00** Prompt: `X [HOLD] TAKEDOWN` + italic sublabel
  `Already Have Key`; key list bottom-left.
- **25:00**–**30:00**: gold diamond compass marker; paper map =
  handwritten titles, coloured legend glyphs, `???` room, floor selector
  with filled active dot (`BASEMENT`), white `93:48` timer.
- **35:00**: escape objective, orange-red `18:57` timer, purple exit-door
  compass icon `44 m`.
- **37:20** Mission Success: ivory serif headline, slanted XP bar (teal
  fill + glowing cursor), `XP BREAKDOWN` ornate-scroll frame, portrait
  level badge, outlined `A CONTINUE`.

## Findings (port vs shipped)

1. **Semantic palette never loads.** `game/data/generated/ui/ui_colors.json`
   is absent (`python3 tools/parse_ui_colors.py --check` → "not generated
   yet … run make normalize first"), so `ArtNouveauTheme.semantic()`
   (`art_nouveau_theme.gd:257-266`) always falls back to port tokens:
   Success→`GREEN_COMPLETED (0.45,0.90,0.65)` vs authored `#8BFF92/#4D9754`,
   Error→`RED_INSUFFICIENT (0.9,0.4,0.35)` vs `#FF8773/#AF423A` (used in
   `hud.gd:805,859,875,1289,3843`). Light/Dark selector is admitted
   `STILL_UNVERIFIED` (`art_nouveau_theme.gd:252-254`). Fix: generate the
   file; do not hand-tune fallbacks.
2. **Authored frames wired, tint wrong, plus invented filigree.**
   Margins/paths correct (`art_nouveau_theme.gd:89-94`, `add_authored_frame`
   :308-363), but port tints ornate `(0.72,0.92,0.94,0.85)` :330 vs
   authored `#668A8E`, and `add_teal_filigree` :759-828 adds an inner
   hairline + L-corners + centre diamond that footage/settings panels do
   not show (only the texture's own scrollwork). Double-ornament risk.
3. **Text sizes right, colours/letter-spacing drift.** `PX_*` 2/3 scaling
   (:100-109) is correct. But `TEAL_TITLE (0.76,0.94,0.95)` :15 vs authored
   Header `#99D8E5`; **no `letter_spacing` anywhere in `game/src/ui/`**
   (grep = 0) — Handwritten LS40 / Typed LS32 lost; drop-shadow only on
   `prompt_label` :744-746, while authored Base/Header/Numbers carry
   (1,2) 75% black shadow. HUD objective text is lavender in footage
   (00:30–35:00) vs teal menu text — port HUD colour for that role is
   `STILL_UNVERIFIED` against `BPUI_ObjectiveHUD_Line.json` (unresolved).
4. **Buttons are flat teal boxes, not authored brushes.** Shipped Primary
   uses the frame texture + 32/48 padding; Base draws nothing but text.
   Port `style_teal_button` :515-563 / tabs :568-596 use flat
   `StyleBoxFlat` radius-4 fills. Focus is **GOLD** (:486-510, admitted
   port reconstruction) — footage focus/active states read teal/white
   (01:30, 03:00); gold focus hue is unverified and probably wrong.
5. **Icons: sheets used selectively, rest procedural.** Authored-positive:
   input-glyph sheets (`input_glyphs.gd:362-368`), `T_CheckMark` /
   `T_Icon_Locked` (`ledger_ui.gd:25-26`), SafeRoom glyph, ability-sheet
   icons (`hud.gd:122-128`), POI/detection atlases (`hud.gd:2132,6129`).
   But `hud.gd` has 45 `draw_*` calls (gem ring, pips, arcs hand-drawn);
   `status_icon.gd` jaw-trap = authored `SM_JawTrap*` meshes forced
   unshaded white (:215-217) with invented `sin(t·0.9)·0.55` sway (:61),
   and the unconscious head is a procedural `xx` glyph, admitted
   `STILL_UNVERIFIED` (:10-12,152-155) with orange ring
   `(0.96,0.55,0.20)` that matches no DA palette. No status icon appears
   in any sampled frame — orientation/timing unverified.
6. **Tool preview is invented staging.** `tool_preview.gd:18-27` maps 8
   save-ids to authored gear GLBs (good), but warm env/lights/backdrop/
   camera (:58-114) and 0.55 rad/s auto-spin (:30-43) are port-invented;
   footer admits it (:38-39). Ledger footage (01:30) shows a portrait
   preview, so spin behaviour is at most a Wardrobe question —
   `STILL_UNVERIFIED` from dumps (no authored preview scene found).
7. **Animation: 183 shipped vs a handful of port tweens, durations off.**
   Tick-derived (60000 ticks = 1 s): Toast `Show` playback 12001 = **0.20 s**;
   `EyeCatchingShow` playback 150001 = 2.50 s, transform section 54000 =
   **0.90 s**; MenuButton HoverState 12000 = 0.20 s; Hotbar/ButtonSecondary
   sections 0.15–1.0 s. Port toast: show 0.22 s cubic-out +52 px
   (`ui_toast.gd:71-72,490-514`, close) but eye-catching pulse is
   0.12+0.16 s vs authored 0.90 s section, hold 3.6 s vs 2.50 s playback
   (mapping unverified). Buttons/tabs/options have **zero hover/press
   tweens** (grep) — colour swap only, vs authored Hovered/Pressed/
   PressAndHold anims. XP-bar sweep (`post_match_ui.gd:614-637`, 1.0 s)
   and contract splash pulse 1.08→1.0/0.25 s (`contract_table_ui.gd:442-455`)
   are labelled port glue. BuiltInEasing curves carry no properties in
   dumps → easing type `STILL_UNVERIFIED`; port cubic choice is a guess.
8. **Pink/green state colours match footage family but are port tokens.**
   `PINK_LOCKED/PINK_HINT/GREEN_*` (`art_nouveau_theme.gd:23-27`) were
   harvested from port call sites, not a cooked source (admitted
   :18-22,29-33); visually right at 01:30, numerically unverified.

## Unknowns (`STILL_UNVERIFIED`)

- Semantic Light-vs-Dark selection rule; generated `ui_colors.json` absent.
- Easing function types behind every `MovieSceneBuiltInEasingFunction`;
  exact per-section key values (only ranges read).
- Shipped focus/hover colour (gold port focus unverified).
- Unconscious-head + jaw-trap HUD icon art, sway, ring speeds.
- Tool-preview turntable/drag behaviour and Wardrobe staging.
- HUD lavender objective-text style role; authored drop-shadow coverage
  in port labels beyond prompts.
- Whether toast hold 3.6 s maps to EyeCatchingShow playback or Show.

## Priority fixes

1. Run `make normalize` to generate `ui_colors.json`; drop fallback drift.
2. Add letter-spacing + authored shadows/colours to handwritten/typed/
   header roles; resolve HUD objective style from its dump.
3. Replace flat button styleboxes with authored frame brushes (or document
   as cut); verify shipped focus colour from `BPUI_GamepadButton` anims
   before keeping GOLD.
4. Port tick-true durations for hover (0.20 s), hotbar shake/cooldown,
   reticle hit/lootable, objective write-in; fix toast eye-catching to
   the 0.90 s section. Remove/gate procedural filigree; use authored
   `#668A8E` tint. Capture status-icon + wardrobe-preview footage frames
   (agents 093/094 ranges) to replace procedural icon art.
