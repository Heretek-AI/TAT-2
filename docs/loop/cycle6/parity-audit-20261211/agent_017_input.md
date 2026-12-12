# Parity audit 017 — Input actions/contexts, rebinding, glyphs, devices (2026-12-11)

Scope: Enhanced Input actions + mapping contexts, triggers/modifiers/chords,
rebinding + persistence, prompt glyphs, hardware-device tracking.
Sources (owner-approved): shipping exe via existing r2wave shards/strings +
CXX header dump (no new r2 needed — see §7), `extracted/json/` dumps,
`game/data/generated/gameplay/input_actions.json` (`tat2.input_actions/1`,
producer `tools/parse_input.py`), port consumers, and footage
`STEAM Full Mission 2026-12-03 18-33-13.mp4` (3840×2160, 60 fps, 2255.75 s).
Frames extracted only under `/tmp/opencode/parity-audit/agent_017/`.
Note: r2wave `agent_017.md` is an unrelated nanosvg slice (0x1412fb170) —
do not confuse with this audit number.

## 1. Census (generated table vs dumps — agrees)

`input_actions.json` counts: 5 contexts, 3 shipping, **237 mapping rows,
91 shipping mappings, 52 shipping `IA_*`, 54 distinct IA over all contexts,
65 IA assets, 2 curves, 0 unresolved**. Producer test fixtures pin the same
shapes (`tools/test_parse_input.py:364-366`: DA_Character 5 slots,
DA_EnhancedAbility 38 rows incl. the `None`/AbilityCancel row).

| Context | Priority | Rows | Distinct IA | Shipping? |
|---|---:|---:|---:|---|
| `IMC_Character` | 0 (Default) | 76 | 44 | yes |
| `IMC_Radial` | 90 (Blueprint_0) | 11 | 6 | yes |
| `IMC_MapTool` | 1 (Items, via BP_Map_Tool) | 4 | 2 | yes |
| `IMC_Character_ClimbTest` | 1 (Items) | 69 | 40 | **skipped-and-counted (146 rows with Testing)** |
| `IMC_Character_Testing` | 0 | 77 | 41 | **skipped-and-counted** |

Priorities match `OSECore_enums.hpp:164-173` as recorded at
`game/src/core/input_actions.gd:48-54` / `input_context.gd:85-91`.
Producer `shipping_contexts` flag is authoritative
(`input_actions.gd:31-42,42`); both non-shipping contexts nevertheless ship
in the pak and are listed by `BP_Player_Base` CDO
(`extracted/json/Character/Player/BP_Player_Base.json:1588-1619`).
Port binds only the three shipping IMCs flattened into one always-live
InputMap; the Items-context runtime push is `STILL_UNVERIFIED`
(`input_actions.gd:33-41`). ClimbTest differs from Character (no
Lean/Traversal/Vistara/prevent rows; no `IA_AbilityLoadout_01`/
`IA_Ability_SpecialAttack`, which are Testing-only).

Shipping trigger census (91 rows, verified from generated JSON):
76× None, 3× Hold 0.2 s (`IA_Ability_Action_Primary_Hold` LMB/RT,
`IA_ControllerLeftShoulder`), 3× Tap (`_Tap` LMB/RT, `IA_DisplayInputCycle`),
3× Pressed (`IA_MissionPanelToggle` ×2, `IA_Ability04`), **6×
ChordAction(`IA_ControllerLeftShoulder`)** (PreventLook/Move sticks,
tool-cycle stick dirs, lean stick dirs). `EnhancedInput.OnlyTriggerLastActionInChord=True`
(`extracted/raw/TAT/Config/DefaultInput.ini:127`).

Modifiers shipped (row-carried): IA_Move kb Swizzle/Negate ×3 + pad
DeadZone 0.18/0.98 + `OSEInputModifierResponseCurveAbsolute`
(keys 0,0 / .25,.1 / .5,.2 / 1,1) + GamepadMoveSensitivity;
`IA_LookMouseKeyboard`: Negate + MouseSmooth + InvertMouseLook +
FOVScaling + TAT MouseLookSensitivity ×2;
`IA_LookGamepad`: InvertGamepadLook + DeadZone 0.12/0.98 +
`OSEInputModifierGamepadLookSpeed` 90/52 °/s + EdgeAcceleration
(`Curve_GamepadLookEdgeBoost` 1.0→1.5 over 0.4 s, threshold ≈0.95);
wheel `OSEEnhancedInputModifierRequireSign` ×2. Constants are carried in
`input_actions.gd:69-82,388-398`; falls-backs exist for producer-less boot.

## 2. Actions → port ids, merges, unbound set

- `PORT_ID_FOR_IA` (`input_actions.gd:250-288`) maps authored IA → port id;
  `IA_Move` absent (split into 4 ids). Coverage rows (`id==""`) keep the
  diff/rebind UI complete (`input_actions.gd:18-21,220-224`).
- **10 port ids deliberately unbound** (`UNBOUND_PORT_IDS`,
  `input_actions.gd:58-65`): attack, block, ranged_attack, ranged_reload,
  traversal, melee_toggle, mission_panel, display_input_cycle,
  display_input_debug, secondary_interact — erased even from `project.godot`
  fallback. Evidence (per-action, `input_actions.gd:318-327`): DA maps them
  but no granted AbilitySet binds them (Combat set carries only
  `GA_Melee_DealDamage` `bBindToInput=false`); debug/Den-only consumers.
  Footage never exercises them. Verdict: honestly unbound, native GA-input
  dispatch itself remains `STILL_UNVERIFIED` (§7).
- `PORT_DECISIONS` (`input_actions.gd:343-387`) = 6 entries: IA_Move split,
  sprint merge (Run+L3 RunToggle), primary_action merge (Primary+Tap+Hold
  0.2 s), tool_4 pick (Vistara over Ability06 — both bind `Four`),
  LB chord source, legacy `Pause`. **Finding F1 (label legitimacy):**
  every entry is self-labelled `STILL_UNVERIFIED` — these are RE gaps
  (port-shape adaptations of shipped behaviour), not owner-rule
  `PORT_DECISION`s (expansion / never-implemented only). They must be
  relabelled `STILL_UNVERIFIED`/RE-gap, not decisions. The one genuinely
  expansion-flavoured item — "ability" thiefsign slot X
  (`input_actions.gd:310`, shipped radial unimplemented) — lives in
  `PORT_NOTES`, outside the decisions table, and is a port-only ability
  pressed into a shipped slot; classed expansion, keep visible as such.
- **Finding F2 (citation drift):** `PORT_CONSUMERS`
  (`input_actions.gd:292-305`) cites `thief_character.gd:866-1742` and
  `hud.gd:2435,2447`, all stale. Current consumers (verified):
  `thief_character.gd:2152` sprint toggle, `:2161/:2168` crouch-hold/crouch,
  `:2796,:3230,:5948,:6060` `get_vector` move, `:3112` lean,
  `:3172,:3335` jump; `hud.gd:5050` map_toggle, `:5149,:5179` ping_menu.
  Functional wiring exists; the anchor strings do not. Refresh or drop lines.

## 3. Contexts in play (runtime semantics)

Shipped classes: `UTATEnhancedInputComponent : UOSEEnhancedInputComponent`
(`TAT.hpp:9540`), `DefaultPlayerInputClass=EnhancedPlayerInput` +
`DefaultInputComponentClass=TATEnhancedInputComponent` (`DefaultInput.ini:114-115`).
Port has no context stack: contexts flattened, priority ordering enforced
only as modal gates (§3a) — recorded honestly at `input_context.gd:72-84`.

### 3a. Chord + modal gating (port)
`InputContext` (autoload) implements: LB chord with authored Hold 0.2 s
accumulation (`input_context.gd:403-445`, `_pad_sourced` device attribution
for merged kb/pad actions); lockpick tag set from `GA_Lockpick` CDO
(`input_context.gd:34-40`, 200 cm walk-away cancel `:67`); MAP/LETTER/PING
disabled sets (`:44-65`); focus-loss release of all gameplay actions
(`:95-104`, `_input` release-on-press `:131-155`). CommonUI side: shipped
`BP_UI_DefaultInputData` → `DT_UI_DefaultInputActions` 13 rows
(`GenericAccept` SpaceBar, `GenericBack` Escape, TabPrev Q / TabNext E,
pad face/trigger rows `None`) — port reconstructs focus/glyph layer only
(`docs/PLUGIN_AUDIT.md:188-194`); no `UCommon*` hierarchy. **Finding F3:**
footage map overlay shows shipped multi-floor selector + RT flip (§5),
while `IA_MapSwitch_Prev/Next` have *no port consumer*
(`input_actions.gd:335-336`) — port floor-cycling is reimplemented inside
`map_clues_overlay.gd:146-175,352-365` on raw joypad events (RT axis >
0.5, LB/RB, DPad), so the authored `IMC_MapTool` rows (DPad Up/Down pad,
R/F kb) are bypassed. Behaviourally close, architecturally off-table.

## 4. Rebinding

Shipped: `bEnableUserSettings=True`,
`UserSettingsClass=/Script/TAT.TATEnhancedInputUserSettings`
(`DefaultInput.ini:120-125`; class `TAT.hpp:9564`), conflict sentence
authored `ST_Settings_Input.InputSetting.Input.RebindSameKey` =
"{InKey} is already bound to {ActionNames}." (dump
`extracted/json/StringTables/ST_Settings_Input.json`).

- **Census:** shipping `player_mappable` = **17 mapping rows**
  (Primary ×3 variants, Jump, Crouch, CrouchHold, Run, Move ×4,
  Ability03/04/05→Tool_1/2/3, OpenRadial→Ping, EquipMap→Toggle Map,
  Vistara→Tool_4). After port merges these collapse to **15 rebind cells**
  in 4 categories — exactly what `settings_ui.gd:700-702` and
  `InputGlyphs.rebindable_by_category()` (`input_glyphs.gd:340-355`, fed by
  per-row `mappable{category,label}` from `_mappable_of`,
  `input_actions.gd:1088-1100`) build. Verified against generated JSON.
- Port service `input_rebinder.gd` (290 lines): override-only persistence
  under `SaveSystem.data.settings.bindings` (+ `bindings_schema=1`),
  UE key names never Godot ints (`:11-16`); conflict = refusal, never
  steal (`:206-256`); device-checked, unknown-key dropped (`:40-74`);
  failed `write_save` rolls back and counts `settings_persist_failures`
  (`:107-121`). All functions self-label "Port-only … no Script rebinder"
  — accurate: shipped rebinder is C++ `UTATEnhancedInputUserSettings`,
  port re-implements its contract.
- Settings UI (`settings_ui.gd:939-1000`): device-toggle button + rows in
  authored category order Movement/Interaction/Tools/Primary Fire, ladder
  step rows, Reset Bindings (port copy, flagged `settings_ui.gd:990`).
  Footage CONTROLS tab (§5) instead uses persistent `LT KEYBOARD MAPPING
  GAMEPAD RT` header (triggers switch sub-tab) and right-aligned `REBIND`
  per row. **Finding F4 (presentation):** port device button ≠ shipped
  LT/RT header; functionally equivalent toggle exists
  (`IA_ChangeInputMapping` Backslash also drives it,
  `input_context.gd:137-144`; row `IA_ChangeInputMapping: Backslash` in
  generated JSON). Key display: shipped prints long text ("Middle Mouse
  Butt", truncated) — port `KEY_LABELS` prints `MMB`
  (`input_glyphs.gd:38-39`). Minor text-fidelity diff.

## 5. Footage evidence (pad player throughout; sprite glyphs)

| ts | Observed | IMC/port reading |
|---|---|---|
| 01:30 (90 s) | Wardrobe: `LB`/`RB` pills flanking `JOURNAL BLACK MARKET`, `B BACK` (circled-B sprite) | CommonUI tab switch (DT TabPrev/Next are Q/E kb, pad `None` in dump — pad LB/RB source `STILL_UNVERIFIED`) |
| 03:00 (180 s) | Settings VIDEO tab: `LB GENERAL VIDEO AUDIO CONTROLS RB`, `B BACK` | same |
| 03:15 (195 s) | CONTROLS: `LT KEYBOARD MAPPING GAMEPAD RT`; Movement rows W/S/A/D, Left Shift/Ctrl/Alt, Space + REBIND; Interaction Tab / "Middle Mouse Butt" / F | = the 17-row mappable census above (Tools/Primary Fire below fold, not observed scrolled) |
| 03:30 (210 s) | Prep: READY state; bottom-right sprite `UNREADY`(X) / `B BACK` | cf. GOALS:50 prep glyph spec |
| 04:00–28:00 (240/840/1200/1680 s) | Persistent mission legend: View-icon `MAP` + `RB [HOLD] PING MENU` | `IA_ToolSelect_EquipMap` pad=`Gamepad_Special_Left` (View), `IA_Ability_OpenRadial` pad=`Gamepad_RightShoulder` (RB) — matches generated rows exactly. Port renders same legend as text keycaps (`hud.gd:2844-2870`) |
| 14:00 (840 s) | Centre: circled-`X TURN OFF`, pill `RT CRANK`; bottom-right bright `[HOLD] CRANK [RT]`, dimmed `LAUNCH [RT]` | `IA_Interact` pad X (FaceButton_Left), `IA_Ability_Action_Primary` pad RT — port hint rows `thief_character.gd:2898-2899`, crank `hud.gd:2703`. **Order diff:** shipped puts glyph *after* verb bottom-right; port `white_keycap(key)` precedes label (`hud.gd:6102`) |
| 20:00 (1200 s) | Circled-`X [HOLD] TAKEDOWN`, sub "Already Have Key" | matches `InputGlyphs.prompt("interact","[HOLD] TAKEDOWN")` composition (`thief_character.gd:5200`) but shipped glyph is a sprite, not `[X]` text |
| 30:00 (1800 s) | Map open, floor selector AUTO…BASEMENT right edge; footer `FLIP BETWEEN MAP AND CLUES [RT]` | **Discrepancy:** `IMC_MapTool` pad rows are DPad Up/Down (Prev/Next), no RT row. RT flip binding source `STILL_UNVERIFIED` (local BP_Map_Tool handling? `BP_Map_Tool.hpp:36-39` binds only Prev/Next events). Port already implements RT flip (`map_clues_overlay.gd:146`) citing "KF037" — footage confirms the KF037 claim |

No KB-device frames, no device-switch event, no ping-wheel opening, no
LB-chord lean/cycle use, and no GAMEPAD sub-tab (player stayed on
KEYBOARD MAPPING at 03:15 while playing pad) were observed in sampled
frames — all `STILL_UNVERIFIED` from footage. Device-at-boot and
auto-switch timing therefore rest on dumps/headers only.

## 6. Glyphs & devices

- Shipped resolution: `UOSEInputFunctionLibrary::GetKeyTextForInputAction`
  (`OSECore.hpp:3698-3706`, chord variants `:3703-3706`; exe string
  `GetKeyTextForInputAction` at fileoff `0x7df3058`,
  `/tmp/opencode/r2wave/strings.txt:1886385`) resolves the *currently
  bound* key; `BPUI_InputActionIcon::_OnInputHardwareTypeChanged`
  (`extracted/json/UI/HUD/BPUI_InputActionIcon.json`, header
  `BPUI_InputActionIcon.hpp:16`) re-renders on device change;
  `DT_InputKeysToGlyphs` = **132 rows / 125 distinct keys**
  (`extracted/json/Art/UI/Icons/DT_InputKeysToGlyphs.json`, verified).
- Devices: `EOSEInputHardwareType` has only KeyboardMouse/Gamepad
  (`OSECore_enums.hpp:202-205`; exe strings `0x7def430/0x7def458`).
  Port adds `touch` as an explicit port-only third surface returning ""
  (callers hide keycap) — legitimate expansion labelling
  (`input_glyphs.gd:23-30`), shipped build is Windows-pak-only despite
  `DefaultTouchInterface` (`DefaultInput.ini:116`).
- Port glyph layer (`input_glyphs.gd`, 613 lines): text formatter
  (`text/bracket/prompt`, chord-aware `:198-233`) is used everywhere;
  sprite path (`icon_name :289ff`, `icon_texture :568`, transcribed
  XBOX/KBM/PAD sheet regions `:357-560`, sheets present under
  `game/assets/ue/Raw/Art/UI/Icons/Input/`) is wired to **exactly one
  surface**: the Den-card pad badge (`hud.gd:4698`, comment `:658`).
  **Finding F5:** centre prompts, bottom-right hints, MAP/PING legend,
  settings BACK all render shipped *sprite* glyphs (circled X/B, RT/LB/RB
  pills) in footage but *text keycaps* (`ThemeScript.white_keycap`,
  `hud.gd:2587,2660,2805,2844,2864,3598,6102`) in the port. GOALS:98
  ("shipped Xbox glyph sheet authored but port-unused") is now partly
  stale — used for Den badge only. Wire `icon_texture` into prompt/hint
  rendering or correct the goal text.
- Device tracking: last-input-wins via `InputGlyphs.note_event`
  (`input_glyphs.gd:140-146`) + manual `IA_ChangeInputMapping` toggle
  (`input_context.gd:137-144`); HUD re-renders on `device_changed`.
  Headless joypad suppression (`input_glyphs.gd:141-142`) is test glue.
  `GetKeyText…` native behaviour (long display, chord text) — header-only,
  **native body `STILL_UNVERIFIED`** (§7).

## 7. r2 status

No new r2 run: census parity is fully decididable from dumps + generated
JSON + footage, and no shard anchors a TAT gameplay input function.
Existing applicable shards (all coordinator-verified, `LEDGER.md`):
agent_061 `0x14451ee90` `UInputTriggerPressed` UClass stub (EnhancedInput,
`/Script/EnhancedInput`, package "Input"); agent_062 EnhancedInput head —
`0x144536d00` array walker (+0x538/+0x540 stride-80 table), `0x14453b8b0`
teardown giant, `0x144541cd0` validation giant ("No enhanced player input
action mappings have been applied…"); agent_064 OSECore stubs
`0x1447cd500` `OSEInputTriggerDirection`, `0x1447d3620`
`OSEEnhancedInputModifierWallClimbLookWallAssist`. All three report
`TAT.hpp` grep = 0 for their strings — Engine/OSE-plugin machinery only.
`GetKeyTextForInputAction` and `UTATEnhancedInputUserSettings` native
bodies have **no VA anchor in any shard** → `STILL_UNVERIFIED`; a targeted
`r2` string-xref hunt is the follow-up if native rebinding semantics
(e.g. conflict arbitration, profile switching) ever need proof beyond
the authored string table. Not run here (not needed for this audit).

## 8. Verdict

Input data producer is faithful (237/91/52/65 census, 17 mappable rows,
triggers/chords/deadzones/curves all dump-backed); rebinding contract
(conflict refusal, override-only persistence, rollback) matches the
authored settings class contract at the observable level; device model
matches (2 shipped devices + labelled port touch). Open work, priority
order: **F1** relabel the 6 `PORT_DECISIONS` (RE gaps, not decisions) →
**F5** sprite glyphs on prompts/hints/legend (footage-proven visual diff)
→ **F3** route map floor/flip through authored `IMC_MapTool` actions or
anchor the RT flip → **F2** refresh stale `PORT_CONSUMERS` line cites →
**F4** LT/RT settings header + long key names. Unknowns stay
`STILL_UNVERIFIED`: ClimbTest/Testing Items push, native
GetKeyText/user-settings bodies, RT map-flip source action, ping-wheel
opening gesture in footage, pad tab-switch source action.
