# Wave-2 adversarial verifier — player / AI (05+06)

**Status: COMPLETE** — all 3 Depth-2 leaves returned and incorporated
(A moth/roster `ses_da34fee7bffe46srvqmDCEGfjf`, B fairy
`ses_da34fee7affecfo4Bxt284gg5Z`, C turret/EvilEye/StateTree
`ses_da34fee70ffetzAmg7ZB5L1Ep0`). Interim §2 verdicts corrected by Leaf B
(extracted-JSON CDO) — amendments are marked 2a′/2b′ in §2.
**Verifier:** FRESH Depth-1, zero-trust of Wave-1 (`docs/audit_post_rewrite/05_*`,
`06_*`). Read-only re-verification at live `file:line` on HEAD `18d721b8` (dirty
tree as found) + UE5 dumps `tools/ue4ss/output/CXXHeaderDump/` and generated
tables. No edits, no make/Godot/CI/QA run by this verifier (not verified = so marked).
**Sole write target:** this file.

Verdict vocabulary: `CONFIRMED` (Wave-1 call correct at live HEAD) ·
`REFUTED` (Wave-1 wrong) · `PARTIAL` (core right, material qualifier wrong/missing) ·
`UNVERIFIED-NEEDS-UE5-DUMP` (current dumps cannot settle the authored value).

---

## 1. 05 moth survivors vs “Moth deleted” claim — is moth selectable?

Wave-1 (post-rewrite `05_player_gadgets.md:14`, row 05-03):
“**Moth/astral deleted** is overstated: `"moth"` still branches in remote-peer
rendering, HUD portrait, mobile UI, audio cue table, civilian comment; astral
*mechanic* dead but invented identity survives in 5 consumer files.”
Target claim: `docs/REWRITE_SUMMARY.md:118-120` — “**Moth/astral deleted** …
`astral_active` is never set true; guard/civilian gates are inert save-compat”.

**Verdict: PARTIAL** — Wave-1’s *survivor inventory* is CONFIRMED at live HEAD;
its framing that the identity “survives” as live gameplay is REFUTED on
selectability (see below). REWRITE_SUMMARY’s “deleted” is accurate for the
mechanic/roster, OVERSTATED only as a grep-clean claim.

Live survivors (independently re-read this pass, all exact):

| Site | Live code | Reachability |
|---|---|---|
| `game/src/core/net_manager.gd:527` | `if thief_id == "chameleon" or thief_id == "moth":` chameleon capsule colour | Remote-peer render fallback only (`packed == null` branch, :520-532) |
| `game/src/core/net_manager.gd:546-548` | `if key == "moth": # TAT-2's Moth has no authored outfit row; renders on Spider rig. key = "spider"` | Explicit moth→spider remap in `_find_remote_packed` |
| `game/src/ui/hud.gd:2059-2060` | `thief_id == "chameleon" or thief_id == "moth"` → chameleon portrait | HUD portrait |
| `game/src/ui/hud.gd:2064-2065` | `if thief_id == "moth": p_img.modulate = Color(0.75,0.65,1.0)` | Purple tint (only moth-only line) |
| `game/src/ui/mobile_touch_ui.gd:554-555` | `"moth": label.text = loc("Astral")` in `_refresh_ability_label` | Touch ability label |
| `game/src/core/audio_manager.gd:2935` | `"moth", "chime", "vision", "disguise": return "fairy"` (cue alias) | SFX tag alias, not a thief |
| `game/src/ai/civilian_npc.gd:689-691` | `# The Moth's astral form makes no noise` + `astral_active` gate | **Inert**: `astral_active = true` has **0 hits** in `game/src` (grep this pass) |
| `game/src/core/game_state.gd:217-219` | `"moth" (TAT-2) has no authored row… renders on Spider`; `OUTFIT_THIEVES = ["spider","chameleon"]` | Documents moth as non-authored shim |
| `game/src/core/vfx/*`, `sprite_masks.gd:54` | `T_Moths_N.png`, niagara `"moth" in name` | FX/texture names, not a thief |

Mechanic truly dead: `thief_character.gd:4019-4024` moth/unknown branch falls
through to spider-zipwire only; `:4027-4031` `_tick_astral` is a no-op seam
(“astral_active is never set true by any path”); grep `astral_active = true` = 0.

**Is moth selectable anywhere? NO (CONFIRMED by absence):**

- Character-select/wardrobe roster is exactly two: `wardrobe_ui.gd:99`
  `THIEF_IDS = ["spider","chameleon"]`, `:100` labels Spider/Chameleon,
  `:89-92` `SIGNATURES_BY_THIEF` has only spider/chameleon keys.
- Save-load sanitises: `wardrobe_ui.gd:1825-1827` `_thief_id` resets to spider
  unless `THIEF_IDS.has(saved_thief)`; a saved `"moth"` is dropped, never offered.
- `game_state.gd:219` `OUTFIT_THIEVES` = spider/chameleon only; `:188`
  `player_display_name()` maps everything non-chameleon to “The Spider”.
- No UI button, roster table, or generated character table offers moth
  (grep `thief_id =` sites all resolve to spider/chameleon defaults; leaf A
  pending for exhaustive generated-table sweep).

**Wrong Wave-1 call flagged:** 05-03’s severity framing (P1 “identity survives”
in 5 files) conflates *branch residue* with *live identity*. The branches are
unreachable through any shipped selection path except a hand-forged save/net
`thief_id == "moth"` — i.e. precisely the “save/net-compat shim” REWRITE_SUMMARY
:119-120 asserts. Correct severity is a hygiene/doc-accuracy defect (purge or
label the shims; fix “deleted” → “mechanic deleted, id shim retained”), not P1
live-gameplay. Wave-1’s requested fix (“Purge … or document as … shims”) is right;
its P1 grade is not.

---

## 2. 05 fairy provenance — `BP_PickpocketFairy_FollowActor` + `FAIRY_FAIL_RADIUS_M=8.0`

Wave-1 (post-rewrite `05:12-13`, rows 05-01/05-02): header cites CDO “verified”
for FairySpeed 450 / Life 20 s / 30° / chance 1.0/6.0 but “No such header exists
in CXXHeaderDump … = 0 hits”; `FAIRY_FAIL_RADIUS_M=8.0` invented, self-admitted.

**Verdict: PARTIAL (split)**
- 2a. CDO-numeric citation unverifiable in CXXHeaderDump: **CONFIRMED**.
- 2b. “No such header / tool unauthored” implication: **REFUTED in part** —
  the BP class *does* exist in generated data; only its CDO scalar fields are
  absent from the dumps available here.
- 2c. `FAIRY_FAIL_RADIUS_M = 8.0` invented (no UE5 source): **CONFIRMED**.

Evidence (this pass):

- Citation lives at `pickpocket_fairy.gd:5-10` (“Authored
  (BP_PickpocketFairy_FollowActor CDO, verified): FairySpeed 450 cm/s,
  FairyLifeDuration 20.0 s, MaximumFacingAngleToBlock 30 deg, DelayedStartTime
  0.2 s, Minor/Major chance 1.0/6.0 …”) mirrored as consts
  `pickpocket_fairy.gd:21-26` (`FAIRY_SPEED_M_S=4.5` “450 cm/s authored”, etc.)
  and `thief_character.gd:622` (`FAIRY_SPEED` “BP_PickpocketFairy_FollowActor
  FairySpeed 450 cm/s”).
- CXXHeaderDump (grepped this pass): **0 hits** for `FairySpeed`,
  `PickpocketFairy`, `BP_PickpocketFairy_FollowActor`,
  `MaximumFacingAngleToBlock`, `DelayedStartTime`. Only fairy-adjacent hits:
  `TAT.hpp:5776 _toggleableByFairy`, `TAT.hpp:8579 _skipIfFairyOutro`,
  `TAT.hpp:11819 FairyContractOutroScreen`, `TAT_enums.hpp:261 Fairy=2`,
  `AkComponent_Movement.hpp:88-89 Play_Ability_InsultFairy_*`. No
  `BP_PickpocketFairy*.hpp` file exists in the dump dir (only
  `BP_Pickpocketable_Component`, `GC_Pickpocket_*`).
- **Wave-1 missed generated provenance:** `game/data/generated/gameplay/timelines.json`
  contains key **`BP_PickpocketFairy_FollowActor_C`** (Scale/ScaleLoop
  timelines) — the class name *is* in shipped generated data; and
  `abilities_runtime.json` has `GE_PickpocketFairy_Deployed_C`;
  `DT_GearMetadata` (generated tables) carries the Pickpocket tool
  (`Tool.Type.Pickpocket`, SecondaryTool per Wave-1 itself); `ST_BlackMarket.json:19-20`
  “Gear.PickpocketFairy.Title/Description … flip switches at a distance.”
  So the *tool/class* is authored; the five *CDO scalars* are what no local
  dump evidences. The `timelines.json` entry contains no FairySpeed/life/
  angle fields (read this pass) — it does not rescue the numbers.
- `FAIRY_FAIL_RADIUS_M`: `thief_character.gd:182`
  `const FAIRY_FAIL_RADIUS_M: float = 8.0 # P2 dynamic fail radius: blocked-
  pickpocket noise was distance_to(mark)+2.0 … Fixed 8 m FailRadius replaces it.`
  Consumed at `:4815,4841` and via fairy `:158-167`. The repo’s own probe
  concedes the point: `game/tests/probe_fairy_fail_radius.gd:11-14` “There is
  **no authored fail radius** (BP_PickpocketFairy_FollowActor authors only
  MaximumFacingAngleToBlock 30.0, FairySpeed 450 cm/s, FairyLifeDuration 20 s),
  so the port's own documented 8 m must hold on both paths.” No UE5/KF source
  for 8.0 found in dumps/generated/docs-reference (grepped `FairySpeed` et al.
  over CXXHeaderDump + generated tables + `docs/reference/clip_20261203_steam_full/clean/`
  = 0). **Invented — CONFIRMED.** (It is at least a *consistent* invention:
  probe pins both failure paths to 8.0 — internal parity, not parity to UE5.)

**Leaf B amendment (supersedes 2a/2b above where they conflict):** the CDO
*values* are in fact verifiable — in the extracted JSON, not the CXX dump.
Independently re-grepped this pass:
`extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json`
CDO properties `:625-642` — `FairySpeed 450.0` (:625), `FairyLifeDuration 20.0`
(:626), `MaximumFacingAngleToBlock 30.0` (:627), `Minor Loot Chance 1.0` (:629),
`Major Loot Chance 6.0` (:630), `DelayedStartTime 0.2` (:641) — matching
`pickpocket_fairy.gd:5-10,21-26` verbatim. CXXHeaderDump is layout-only (offsets,
no values), so 0 CXX hits cannot impeach JSON-CDO numbers.
- 2a′. CDO values authored: **CONFIRMED** (extracted JSON CDO). Header
  citation defect is format-only: “CDO, verified” names no path and must cite
  the JSON CDO file, not imply a CXXHeaderDump source.
- 2b′. Class/tool existence: **CONFIRMED** authored (JSON CDO +
  `timelines.json:1734` `BP_PickpocketFairy_FollowActor_C` +
  `DT_GearMetadata` Pickpocket row). No-hit claims scoped to CXXHeaderDump
  or numeric fields in generated tables remain true but are the wrong corpus.
- 2c stands: `FAIRY_FAIL_RADIUS_M=8.0` **invented** — zero hits for
  failradius/radius/noise in the fairy BP JSON and sibling
  `BP_Pickpocket_Tool.json`/`GA_Pickpocket_AcquireTarget.json` (Leaf B);
  git origin `f8e42473` replaced `distance_to(mark)+2.0`; commit `6f17d475`
  (#321) admits “8 m is the port's P2 documented decision.” Not labelled
  `PORT_DECISION` at `thief_character.gd:182` (honest language exists only in
  the probe `probe_fairy_fail_radius.gd:11-14` and fairy resolver comment).
- **New divergence (Leaf B, verified live):** `pickpocket_fairy.gd:161`
  fallback `radius = 5.0` when thief invalid/typeless — the fairy actor’s own
  `_fail()` path can emit 5.0 m, contradicting the documented 8.0 the probe
  pins on the two *thief* paths. Probe static scan covers only
  `thief_character.gd`, missing this.

**Wrong Wave-1 calls flagged (fairy):** (1) the superseded UNVERIFIED draft of
05-01 (0 CXX hits ⇒ values unverifiable) is **REFUTED** — wrong corpus; the
current compiled `audit_post_rewrite/05:12` VERIFIED-CLEAN(values)/citation-flaw
is correct. (2) Reading the probe’s “both paths 8.0” as authored parity is
wrong; probe itself disclaims authorship. (3) Wave-1 05-02 (8.0 invented, P1)
is CONFIRMED and understated by one path (the 5.0 fallback).

---

## 3. 05 `is_tool_available` category-only vs per-character roster

Wave-1 (post-rewrite `05:16`, row 05-05): comment claims per-character roster
gate; code checks only global category sets `:513-514`. Leaf A independently
CONFIRMS; Leaf-C-target `audit_line_by_line/05:21` asked for per-character gating.

**Verdict: CONFIRMED (category-only) / overclaim REFUTED as stated /
UE5-side restriction UNVERIFIED-NEEDS-UE5-DUMP.**

- Definition `thief_character.gd:1902-1907` (read live):
  `if LOADOUT_PRIMARY_TOOLS.has(tool_id): return true` /
  `if LOADOUT_SECONDARY_TOOLS.has(tool_id): return true` / `return false`.
  Sets `:513-514`: primary `[zipwire, blackjack, disguise, vistara_diamond]`,
  secondary `[smoke_bomb, slithersap, fairy, dash]`. No thief parameter, no
  `GameState.thief_id` read, no seat/ownership check. Sole production caller:
  `equip_tool:1875`. Any thief can equip any of the 8 in its category seat.
- Per-character *defaults* exist but restrict nothing: `_apply_tuning`
  chameleon→disguise else→zipwire (`:792-797` per Leaf A); wardrobe signature
  locking (`wardrobe_ui.gd:89-92`) narrows UI offers, not `equip_tool`.
- Overclaim sites (Leaf A, spot-consistent with live comment `:1898-1901`
  headline “Authored roster gate” over its own truthful second sentence
  “both may equip any authored-category port tool”): `thief_character.gd:1867-1871`
  (“equip is GATED on the per-character roster”), refusal warning `:1876`
  (“not in this thief's authored loadout roster” — fires for any non-category
  string on any thief), `REWRITE_SUMMARY.md:111`.
- UE5 structure exists, values never extracted: `TAT.hpp:691`
  `FTATCharacterLoadoutConfig.AvailableLoadout`, `:646-652` entry type,
  `:8792 GetAvailableLoadoutInCategoryForCharacter` — types in header, DA
  asset values absent from `game/data/generated/` (no DA_CharactersMetadata
  table; `DT_GearMetadata` 26 rows category-only). Whether UE5 *restricts*
  per character is therefore **UNVERIFIED-NEEDS-UE5-DUMP** (DA extraction),
  not CONFIRMED. Note `ETATCharacter` (`TAT_enums.hpp:205-213`) slots
  Character0…4 — header alone cannot prove “exactly two thieves,” though all
  port data is consistent with two.

**Wrong Wave-1 call flagged:** *none on the code facts* — 05-05 is corroborated
on every checkable point (Leaf A). The wrong text is the shipped code comment +
REWRITE_SUMMARY, which Wave-1 correctly targeted. Only qualifier: 05-05’s
implied UE5 per-character *restriction* must not be stated as authored fact
until the DA dump lands (Wave-1 itself flags KF adjudication pending).

---

## 4. 06 turret `starts_on`, Evil Eye rotation, StateTree (Leaf C + own reads)

### 4a. Turret null→ON (#428) — `security_turret.gd:275,283`, `parse_devices.py`

**Verdict: CONFIRMED (code defect) / PARTIAL on scope+severity /
UE base default UNVERIFIED-NEEDS-UE5-DUMP.**

- Consumer (read live `:269-284`): `:275 starts_on = true if so_v == null`;
  `:280-281` variant metric; `:283` final fallback `starts_on = true`; field
  default `var starts_on: bool = true` (`:135`). Comment `:270-271` admits
  “then the base-class runtime fallback (on).”
- Producer does **not** invent ON: `parse_devices.py:1306-1311` emits
  `bool(bIsOn, False)` if State dict else `None`; per-instance emission only
  when State is a dict (`:1142-1145`); warning `:2486-2491` “params.starts_on
  stays null and the runtime fallback applies” (read live `:2481-2491`).
- Live scope overstatement flagged: generated census (Leaf C, direct read of
  `devices_runtime.json`): 478 turret records, 439 absent per-instance, 39
  explicit, **0 explicit nulls**; only base `BP_SecurityTurret_C` (variant
  `None` vs `_90/_180/_360=True`, `_180_Triggered=False`) falls through to
  `:283` — exactly **1/478** (`ftue…BP_SecurityTurret_C_3`). Absent-case on
  non-base variants correctly resolves via variant metric, incl. 181
  triggered instances OFF. `:275` null branch is latent today.
- #428 still open, absent from REWRITE_SUMMARY (grep) — Wave-1 post-rewrite
  F1 directionally right.

**Wrong Wave-1 calls flagged:** post-rewrite `06:26` F1 (“a null/absent
starts_on coalesces to ON”, P1) overstates the absent case and severity for
live data (latent defect, 1/478). No Wave-1 (`audit_line_by_line/06`) #428 row
exists to be wrong. Whether base ON matches native `AOSESyncedToggle` default:
**UNVERIFIED-NEEDS-UE5-DUMP**.

### 4b. Evil Eye rotate-to-target

**Verdict: PARTIAL — sweep CONFIRMED present (old Wave-1 REFUTED);
rotate-to-target CONFIRMED missing.**

- Sweep rotation exists: `alarm_eye.gd:224 rotation.y = _base_yaw +
  _swivel_offset_rad()` (read live `:216-224`), `_forward():278-290` base-basis
  reconstruction, `_swivel_offset_rad():293+` trapezoid. Wave-1 baseline
  `audit_line_by_line/06:35,140` (“no rotation writes / never rotates”, P1) is
  **stale/REFUTED** for sweep on current HEAD (fixed Wave-3 W2 #453).
- Rotate-to-target absent: zero `look_at|slerp|tracking|_timeToFullyRotate`
  hits in `alarm_eye.gd` (read+grep); `tick():216-255` sweep→`_sees`→alarm
  only. Admitted: `parser_ignored_params.json:157` (CDO 1.0 s carried, “No
  AI-camera consumer”), `REWRITE_SUMMARY.md:157-159` (“Rotate-to-target 1.0 s
  remains unimplemented (recorded)”). Field authored: `TAT.hpp:6825
  _timeToFullyRotateCameraToLookAtTarget` in `ATATVisionPerceptionDevice`
  (Leaf C). Post-rewrite `06:44` P2 re-rating is correct.
- Caveat: `_build()` empty (`alarm_eye.gd:177-180`), authored mesh is level
  geometry never adopted (unlike turret head) — whether visible mesh follows
  node rotation not verified this pass.

### 4c. StateTree shadow-only PORT_DECISION (#442)

**Verdict: CONFIRMED.**

- `AGENTS.md:38` “StateTree is shadow-only by PORT_DECISION (hand FSM ships; #442)”.
- `guard_ai.gd:5-12` (read live): hand FSM permanent; 21-tree/459-state
  StateTree shadow-only default-off; #442 event-bus gap blocks cutover.
- `shadow_runner.gd:46-48` `DEFAULT_MODE = MODE_OFF` (read live); shadow
  writes nothing back; `patrol` fails closed without opt-in writer spike
  (`_enabled`/`patrol_refusal`, Leaf C :107-119 read live).
- `guard_bindings.gd:197-198 mutates() → false`; `REWRITE_SUMMARY.md:154-156,286,301`.
- Stale-doc residue (Wave-1 `06` P3 still correct): `guard_bindings.gd:40-42`
  “16 of 17 tags, one live emitter” vs `events.gd:61-68` 6 emitters; nonexistent
  `guard_ai._set_alertness()` cited (actual `_set_state` :1486) — Leaf C.

**Wrong Wave-1 call flagged:** none substance-wise (P1 facts correct; status
changed from unlabelled defect to recorded PORT_DECISION). The stale baseline
wording in `audit_line_by_line/06` must not be quoted as current state.

---

## Summary verdict table

| # | Claim | Verdict | Key evidence |
|---|---|---|---|
| 1a | Moth branches survive at net 527/546, hud 2059/2064, mobile 554 (+audio 2935, civilian 689) | **CONFIRMED** | Live reads §1 table; Leaf A full grep (17 hits, 2 insect false-positives) |
| 1b | Astral mechanic deleted / never live | **CONFIRMED** | `thief_character.gd:4019-4031`; `astral_active=true` = 0 |
| 1c | Moth selectable somewhere | **REFUTED (not selectable)** | `wardrobe_ui.gd:99,162-164,1826`; 0 moth in `game/data`; only force-paths net peer (no whitelist `net_manager.gd:398-402`) + test pin (`run_tests.gd:967`) |
| 1d | Wave-1 05-03 P1 “identity survives” framing | **PARTIAL** (facts right, severity wrong) | Hygiene/doc defect, not live P1 gameplay |
| 2a | Fairy CDO values (450/20/30°/0.2/1.0/6.0) authored | **CONFIRMED** | Extracted JSON CDO `:625-642` (re-grepped); 0 CXX hits = wrong corpus |
| 2b | Header “verified” citation adequate | **PARTIAL** | Values right; must cite JSON CDO path, not CXX layout dump |
| 2c | `FAIRY_FAIL_RADIUS_M=8.0` invented | **CONFIRMED** | `:182` self-admitted; 0 hits fairy/BP/GA JSONs; `f8e42473`/`6f17d475`; + undisclosed `5.0` fallback `pickpocket_fairy.gd:161` |
| 3a | `is_tool_available` category-only, no per-character check | **CONFIRMED** | `:1902-1907` + `:513-514`; sole caller `:1875` |
| 3b | “Gated on per-character roster” (code comments/REWRITE_SUMMARY) | **REFUTED as stated** | `:1867-1871,:1876,:1898` headline vs `:1899-1901` truth; defaults/UI-lock ≠ gate |
| 3c | UE5 restricts tools per character | **UNVERIFIED-NEEDS-UE5-DUMP** | Structure `TAT.hpp:691,8792`; DA values never extracted |
| 4a | Turret null starts_on→ON (#428) | **CONFIRMED code / PARTIAL scope** | `:275,:283`; producer `parse_devices.py:1309,2488`; live 1/478 only |
| 4b | Evil Eye: no rotation (baseline Wave-1) | **REFUTED (sweep)** | `alarm_eye.gd:224` |
| 4c | Evil Eye rotate-to-target missing | **CONFIRMED** | 0 tracking hits; `parser_ignored_params.json:157`; `TAT.hpp:6825` field |
| 4d | StateTree shadow-only PORT_DECISION, FSM ships (#442) | **CONFIRMED** | `AGENTS.md:38`; `guard_ai.gd:5-12`; `shadow_runner.gd:48`; `mutates()=false` |

## Wrong Wave-1 calls (consolidated)

1. **05-01 superseded UNVERIFIED draft — REFUTED.** CXXHeaderDump absence
   misread as value absence; values are in extracted JSON CDO. (Current
   compiled 05-01 VERIFIED-CLEAN/citation-flaw is correct; do not ship draft.)
2. **05-03 severity — OVERSTATED.** Dead compat branches (reachable only via
   forged net id/test) framed as P1 live identity. Inventory correct.
3. **06 F1 scope/severity — OVERSTATED.** “Null/absent→ON” P1 vs live 1/478
   base-variant-only; latent `:275` branch real but no live nulls.
4. **Baseline 06 `:35,:140` Evil Eye “never rotates” — STALE/REFUTED** for
   sweep rotation (present `alarm_eye.gd:224`); rotate-to-target clause stands.
5. **Not wrong:** 05-05 category-only gate, 05-02 8.0-invented, 06 StateTree
   P1 facts, 06 stale-docs P3 — all corroborated live (Leaf A/C + own reads).
   UE5-side per-character restriction (3c) and turret base native default
   (4a) remain the only UNVERIFIED-NEEDS-UE5-DUMP items.

## Method / coverage / not verified

- Depth-2 leaves A/B/C all returned and are incorporated above (A moth+roster
  `ses_da34fee7bffe…`, B fairy `ses_da34fee7affec…`, C turret/eye/StateTree
  `ses_da34fee70ffetz…`). Depth-1 independently re-read every load-bearing
  `file:line` cited (net/hud/mobile/fairy/thief/wardrobe/game_state/
  security_turret/parse_devices/alarm_eye/shadow_runner/guard_ai headers) and
  re-grepped CXXHeaderDump + extracted fairy JSON + probe.
- **Not verified (no Godot/make/CI run, per brief):** runtime behaviour of any
  path; mesh-follows-node for Evil Eye; net-peer moth branch firing end-to-end;
  DA_CharactersMetadata values; native turret base default. Classified above
  rather than asserted.
- Tree was dirty at HEAD `18d721b8` (concurrent lanes editing
  `thief_character.gd`/`pickpocket_fairy.gd`); line numbers are as-read this
  session and may drift — re-grep anchors before acting.

