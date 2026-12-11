# _fresh_wave2 — 07 interactables/loot + 08 native C++/Ghidra (Depth-1 fresh verifier)

- HEAD: `32fd0e15d78570d2e807058356dea41b65c3e724` (lead-verified `git rev-parse HEAD`).
- Inputs: `docs/re_validation/_fresh_07_interactables_loot.md` (65 written rows / 56 distinct) and
  `docs/re_validation/_fresh_08_native_cpp_ghidra.md` (30 tickets), both at the same HEAD.
- Method: STRICT read-only except this file. No `make`, no Godot, no gates. **Zero new Ghidra
  invocations** (no `-noanalysis -readOnly` batch was needed: every 08 claim is settled by
  strings-corpus re-greps + prior pinned decompilation outputs `closure08_inv1.txt` (932 lines) /
  `closure08_inv2.txt` (349 lines) / `doorrefs.txt` (69) / `native_batch08.txt` (210) under
  `/tmp/tat2_re_tools/ghidra_door/logs/` + header-dump reads). Runtime behaviour **not verified**.
- Fan-out: 2 Depth-2 leaves (07 VE/FIXED/UNVER leg; 08 RESOLVED/TERMINAL leg), each independently
  re-grepping at this HEAD. Leaf claims were then **reproduced at Depth-1** before acceptance
  (zero-trust: no leaf verdict below rests on a leaf summary alone).

## Verdict summary (corrected)

| File | Written | Claimed VE/FIXED/RESOLVED | This pass |
|---|---|---|---|
| `_fresh_07` | 65 rows (56 distinct) | VE×1, FIXED×5, STILL_UNVERIFIED×4 | VE×1 **CONFIRMED**, FIXED×5 **CONFIRMED**, STILL_UNVERIFIED×4: 3 **CONFIRMED honest**, 1 **OVERSTATED** (07F-38: action already executed in code) |
| `_fresh_08` | 30 tickets | RESOLVED×14, PARTIAL×4, TERMINAL×12 | RESOLVED: 12 **CONFIRMED**, 2 **OVERSTATED** (F08-17 attribution, F08-30 native citation); PARTIAL×4 **CONFIRMED** (F08-27 producer leg now independently recounted); TERMINAL×12 **CONFIRMED** as terminal |

The dispatch brief's parenthetical "(07: VE1+FIXED5+UNVER4 legs; 08: VE14+UNVER8)" does not match
08's own tally (RESOLVED14 + TERMINAL12 + PARTIAL4). Brief shorthand noted, not used: all 30 F08
tickets were checked (14 RESOLVED-legs + 12 TERMINAL-legs = the exhaustive set the brief intends,
plus the 4 PARTIAL splits).

## 07 — VERIFIED_EXACT / FIXED_VERIFIED legs (6/6 CONFIRMED)

All six were re-derived live at Depth-1 (code + UE5 JSON census), agreeing with the leaf.

- **07F-01 FIXED_VERIFIED — CONFIRMED.** `game/src/interact/swinging_door.gd:286` captures
  `key_tag` unconditionally, `:293` captures `key_item_info`; `:320-335` the
  `CanBeLockpicked=false` + non-empty KeyTag branch sets `key_locked=true` (:335) with `locked`
  untouched (empty-tag branch fails closed at :322-329). `interact()` (:982-986) refuses unless
  `_actor_has_key()`; helper (:679-687) = `has_matching_key(key_tag)` OR
  `has_stolen_key(key_item_info)`. UE5: FTUE record #53 `BP_Manor_Doorway_4x6_C_2`
  `_locked=true, CanBeLockpicked=false, KeyTag=Item.Key.Buildings.Apartment,
  KeyItemInfo=BP_Key_Apartment_ItemInfo`; generated `swinging_doors[0..1]` mirror exactly
  (both pivot records). Door-side contract closed exactly as ticketed.
- **07F-27 FIXED_VERIFIED — CONFIRMED.** `_spawn_extra_item` (`loot_container.gd:908-934`)
  iterates every `row_slots` entry (:924-934); `_open_container` iterates all `extra_spawners`
  (:816-817); empty-row back-compat (:921-923) unreachable on live data. Depth-1 census of
  `game/data/generated/gameplay/containers.json`: ChestTrunk extras 2 slots, BookcaseMajor 3,
  SmallSafe 1, all `bucket="DA_SpawnBucket_MinorLoot"` — matches the BP dumps cited.
- **07F-28 FIXED_VERIFIED — CONFIRMED.** `_extra_tier_for_row` (:891-901) probes
  `bucket+" "+bucket_path` lowercased; `push_error` + labelled `"minor"` fallback fires only on
  a total miss; all live extras are `DA_SpawnBucket_MinorLoot`, so the fallback never fires.
- **07F-30 FIXED_VERIFIED — CONFIRMED (authored rows).** :806-811 authored-row + zero
  `slot_entries` → `push_error` + `slot_count=0`; residual `maxi(slot_entries.size(),1)` at :813
  is reachable only on the no-authored-row name-fallback path, as ticketed. Census: every
  major/minor class authors ≥1 slot (BookcaseMinor 4, DisplayCaseD 2, others 1).
- **07F-44 FIXED_VERIFIED — CONFIRMED (one dust note).** `escape_gate.gd:47-48`
  `SUMMON_BOX_EXTENT_CM=(350,350,150)` / `OFFSET_CM=(0,350,150)`; vars default to consts (:67-68);
  cfg-overridable (:145-155); `_apply_summon_box` (:181-192) builds (7.0,3.0,7.0)m at (0,1.5,3.5)m
  via `:171-178`. UE5 `BP_EscapePoint.json` `SummonBox_GEN_VARIABLE.BoxExtent=(350,350,150)`,
  `OverlapOnlyPawn`; NavCollision slab `(92.07361,12.25,119.341095)` correctly distinct;
  generated `escape.summon_box_extent_cm=[350,350,150]`. Dust: authored `RelativeLocation.X=
  7.6738615e-12` (mirrored in generated offset), so ticket's literal `(0,350,150)` is
  substantively exact, not bit-exact.
- **07F-59 VERIFIED_EXACT — CONFIRMED.** `vault_door.gd:112-113` duplicates `IncorrectKeyTags`;
  `_has_wrong_key()` → `GameState.has_incorrect_vault_key` (`game_state.gd:996-1011`: exact hold,
  then `Item.Key.Vault.*` bridge-skip, then `has_matching_key`); correct-key prompt branch
  precedes wrong-key `Locked.Vault.IncorrectKey` branch (:332-346); `interact()` refuses without
  the correct key (:388-389). UE5: `TAT.hpp:1527-1530` FTATLockConfig fields;
  `ST_Lockpicking.json:14` exact key + source string. Test pin
  `game/tests/test_batch2_b1_vault_goo_keys.gd` (wrong-key prompt exact string incl. trailing
  space; `interact` → not opening) reproduced live.

## 07 — STILL_UNVERIFIED legs (3 CONFIRMED honest, 1 OVERSTATED)

- **07F-38 kept-ratio — OVERSTATED (action already executed; source-absence leg itself true).**
  Depth-1 reproduce: `loot_inventory.gd:110-114` already carries the PORT_DECISION label the
  ticket asks for — *"kept ratios are PORT_DECISION (escape 1.0 / capture 0.0). No authored row
  was found in the dumps or loot_settings producer output (parse_settings hard-codes them);
  KF104 proves only the escape branch"* — with consts `KEPT_ON_ESCAPE:=1.0`/`KEPT_ON_CAPTURE:=0.0`
  at :35-36 and `tools/parse_settings.py` hard-coding both. The BREAKDOWN search half is genuine
  (`docs/reference/clip_20261203_steam_full/BREAKDOWN.md:210-220` KF099–KF105 records
  £4,855→£0, £0→£2,845, Cash-in-Hand £2,845 — no kept-ratio), so the honest verdict is
  **closed-by-labelling / PORT_DECISION**, not an open STILL_UNVERIFIED action. Correct this row;
  do not count it as unresolved work.
- **07F-43 HUD `_payout_applied` — CONFIRMED STILL_UNVERIFIED.** `grep hud.gd` = exactly 3 hits
  (`:400` decl-false, `:6598` guard, `:6608` set-true), zero resets; contrast
  `mission_controller.gd:1136` reset exists. HUD-instance lifecycle caveat is stated in-ticket.
- **07F-49 summon dwell — CONFIRMED STILL_UNVERIFIED.** `escape_gate.gd:346-365` emits
  `extracted` instantly; `TAT.hpp:4923,4927,4940` `_summonDuration/_summonState/
  _summonOverlapTrigger` exist; `_summonDuration` = 0 hits in `BP_EscapePoint.json`. Negative
  genuinely empty.
- **07F-53 KO 5-vs-10 — CONFIRMED STILL_UNVERIFIED.** `GA_MagicSlime_GuardKnockdown.json`
  `SlipDuration=10.0`; `GE_MagicSlime_Knockdown.json` `DurationMagnitude.Value=10.0`;
  `BP_MagicSlime_PuddleCluster.json` two `SetByCaller.Duration=5.0` rows (Knockdown +
  HauntstableBlockSenses). Port pins 10.0 with conflict-admitting comment (`slip_puddle.gd:26-30`).
  No precedence source in the dumps searched.
- Sub-legs **07F-05** (no FTUE-placed pickup: `BP_Key_Apartment` occurs 2× in the FTUE dump, both
  inside record #53's `_lockConfig.KeyItemInfo`; generated FTUE = 32 actors, door-only spawns) and
  **07F-34/36** (blank-id / zero-haul semantics absent from BREAKDOWN KF100–KF105 as claimed) —
  **CONFIRMED** at Depth-1 (`save_system.gd:746-749,1773,1865-1868` exact).

07 tally recount (machine): 65 rows = FIXED×5 · MISSING×15 · MISMATCH×34 · INVENTED×6 ·
STILL_UNVERIFIED×4 · VE×1 (Σ65 ✓); distinct 56 after the 9 stated folds. **Corrected distinct
tally: STILL_UNVERIFIED×3 + 1 closed-by-labelling (07F-38 → PORT_DECISION)**; all other counts stand.

## 08 — RESOLVED-prescribed legs (12 CONFIRMED, 2 OVERSTATED)

Corpus reproduced at Depth-1: `strings_all.txt` = 1,991,856 lines; log line counts 932/349/69/210
exact; `exe_sha256.txt` = `a774ee8f…a65164` matches the file's stated SHA;
`/tmp/tat2_re_tools/ghidra_door/logs/fresh08_inv1.txt` absent, `Fresh08.java` present (7,953 B) —
the zero-invocation appendix is honest.

- **CONFIRMED:** F08-01 (selector `FUN_1450414e0`: pos1→`+0x49c`, pos2→`+0x4a0`, default `+0x498`,
  axis byte `+0x4c8`; `swinging_door.gd:897` `_open_sign` target) — caveat: door ctor decomp is
  8000-char-truncated in both logs (`len=9254`, `...[truncated]`), so "decompiled in full" is
  wording, not evidence loss (all cited mappings precede the cut). F08-02 (wiring: `[0xaa]`
  PortalBoxTrigger, `[0x70]` PortalComponent attached to trigger, `[0x6a]` VisualBounds,
  NavLinkFront/Back flags 2/1 in inv2 §D; 70° sites `nav_runtime.gd:56,498` /
  `lockpick_table.gd:29`) — two slips: `*(param_1+0x99)=3` is on the door object, not
  "trigger-side"; the "no 70° constant (0 hits)" negative is unprovable by substring
  (`grep -c '70'` = 51,445) and should be struck. F08-08 (enum `1904031-37` + name `:1904039`;
  handlers `:1904170/:1904164/:1904203/:1904210/:1904230`; header `TAT.hpp:6816,6842-43`) — slip:
  bare `OnDeviceStateChanged` substring = 3 hits (`1904125` DelegateSignature, `1904150`
  `_OnDeviceStateChanged`, `1904203`), so "each 1 hit" holds only for the exact bare token.
  F08-10 (Flicker/GetLightFlickerInterval/ToggleLight = 0 — refutation stands). F08-11 (inv1
  `:273-277` immediates `0x40a00000`=5.0, `0x43480000`=200.0, `0x442f0000`=700.0,
  `0x3fc00000`=1.5, `0x41200000`=10.0, Enabled=1; reg stub size `0xa0`; header `OSECore.hpp:442,
  3015`; Godot ramp `thief_character.gd:2527-2530`; dead `CAMERA_FOV_SPRINT:157` with only the
  test pin reading it). F08-13/F08-15 (slot-64 chains `FUN_1447a2230/144f99660/1450b3f40` +
  helpers `FUN_143e213c0/143e212b0` in inv1; `GetLifetimeReplicatedProps`=0, `DOREPLIFETIME`=0).
  F08-14 (header `CoreUObject_enums.hpp:132-151`: 2=`COND_OwnerOnly`, 3=`COND_SkipOwner`,
  4=`COND_SimulatedOnly`; inv1 usage corroborates: qword-4 `pwStack_78=0x4` group
  `_isScrambling/_isWallClimbing/bIsSprinting/_mantleState/_ledgeState`, qword-3 `uStack_60=3`
  Remote* group, qword-2 groups; `Engine.hpp:1078`). F08-21 (reg stub `FUN_1448f2f60` size
  `0x2d8`, ctor slot; header `OSEInteraction.hpp:73-78`; ASCII `AOSESyncedToggle`=0,
  `OSESyncedToggle`=4). F08-22 (inv2 `FUN_1448f85b0` 34 B: reg-count 7 only, no default
  immediate — negative stands). F08-23 (1 hit `:1908970`; reg stub `FUN_145122c70` size `0x3a0`;
  header decls `TAT.hpp:4368,4374,5821`). F08-26 (`doorrefs.txt` FUNCTIONS-containing-SwingingDoor
  = 0; batch08 FUNCTIONS = 0; `.?AV`=752 with 0 TAT/OSE — reproduced).
- **F08-17 — OVERSTATED (attribution).** `FUN_1450b3f40` (ATATCharacter) registers only
  `_thiefVisionIndicators`, `_respawnPointActor`, `_currentRespawnAreaOverlapVolumes` (cond 2),
  `_aiDetectedInCurrentBestRespawnArea` (cond 2). `_individualAttitudes` (cond 2),
  `_unconsciousEffectInfo`, `_escalationState`, `_pickpocketableComponent`,
  `ItemInventoryComponent` (branch on `+0xcb8`) live in `FUN_144f99660` (ATATCharacterBase,
  inv1 `:464-533`). Union set is exact; retitle to chain-level, not ATATCharacter-level.
- **F08-30 — OVERSTATED (native citation).** Wiring leg CONFIRMED (`swinging_door.gd:47`
  `BROKEN_SWING_MULTIPLIER:=2.0`, `:898` scaling, `set_broken` zero production callers). But the
  claimed ctor immediate `0x40000000`=2.0 at `+0x4AC` appears in **none** of the four cited logs
  (Depth-1 `grep -rn "0x40000000"` over inv1/inv2/doorrefs/batch08 = exit 1; it derives from the
  prior-pass disasm note in `docs/re_validation/08_native_cpp_ghidra.md:40`, and the ctor tail
  that would hold it is inside the truncated region). `doorrefs.txt:23-25` proves only the
  descriptor `0x14818d658`; `TAT.hpp:6217` proves offset `0x04AC` only. Downgrade the native leg
  to "prior-pass disasm, not in cited logs" (value itself is not contradicted).

## 08 — TERMINAL-STILL_UNVERIFIED legs (12/12 CONFIRMED terminal)

All zero/count claims reproduced by Depth-1 full-corpus greps (1,991,856 lines): `bIsOn`=2
(`:1889376` + `bIsOneShot:1876549`), `ATATSecurityTurret`/`ASecurityTurret`=0, `SecurityTurret`=1
(`:1898928` struct name), `.?AV`=752/0 TAT-OSE, `BrokenMesh`/`DestroyedEvent`/`NS_SecurityTurret`/
`Capsule_Body`=0, `Flicker`/`GetLightFlickerInterval`/`ToggleLight`=0, `VelocityFOV`/
`OSECameraModifier` ASCII=0, `MaxStepHeight`=2, `GravityScale`=7, `_authorityViewingActors`/
`_cachedPlayerStateTeam`=1 each, `TATStateTree`=170, `StateTree`=563, `_scramble` family=11.
Header layouts verified (`TAT.hpp:6060/6072/6074-75`, `:6801/6816/6819/6830-36`;
`OSEInteraction.hpp:56`). Descriptor asymmetries re-read in inv1 §C (`bIsOn` desc `0x147e7e3c0`
`+0x38=0x1414088f0`; UTF-16 hits `0x1480a2906/0x1480a46b8` xref-less; candidate qwords
`0x1446cde00,0x144ee9930,0x144f0fe70,0x144f199d0` dump-only). One wording slip: F08-12's exec
slot 0 (`FUN_144781de0`) is function-assigned/decompiled (lazy stub), not "DATA-only" — terminal
conclusion unchanged. F08-18's "no body anywhere" is accepted as cited (body-absence over the
full prior logs was not exhaustively re-grepped; counts exact, direction unchanged).

## 08 — PARTIAL legs (4/4 CONFIRMED; F08-27 producer leg now independently recounted)

- F08-19 scramble / F08-20 slide: name/architecture legs CONFIRMED (`_scrambleEnabled:1884699`,
  `_scrambleSettings:1884700`, accessors `:1884354/:1884417`, `OSEScrambleSettings:1887583`,
  `SlidingEnabled:1884697` =1, header `OSECore.hpp:3055-3060`; Godot scoped-out comment
  `thief_character.gd:3513-3516` verbatim).
- **F08-27:** consumer fail-closed CONFIRMED (`security_turret.gd:144,283-295`). Producer leg —
  previously "cited, not re-run" — **recounted at Depth-1** from
  `game/data/generated/gameplay/devices_runtime.json`: 478 turret records, params `starts_on`
  absent 439 / true 17 / false 22 (Σ478); variant metrics base `None`, others as claimed.
  Exact match to `docs/audit_post_rewrite/_fresh_wave2_06_07.md` and F08-27.
- F08-28 FOV wiring: CONFIRMED on the native leg (F08-11 above); wiring debt is out of native scope.

## Fabricated-citation sweep

Automated sweep over both files: 143 repo-file `path:line` citations in `_fresh_07` and 24 in
`_fresh_08` resolved (bare basenames resolved via repo index). `_fresh_08`: **0 bad** — every
cited line exists at HEAD. `_fresh_07`: 5 initial misses all resolve to tracked/gitignored
evidence homes (`docs/reference/clip_20261203_steam_full/BREAKDOWN.md:211,214,219,220`;
`extracted/json/StringTables/ST_Lockpicking.json:14`) — after resolution, **0 out-of-range
citations**. Semantic spot-checks (the only fabrication class a line-range sweep cannot catch)
were re-derived live for all VE/FIXED/RESOLVED legs above: 2 semantic overstatements found
(F08-17 attribution, F08-30 citation provenance), 1 stale-action row (07F-38), 4 wording slips
(F08-01 "in full", F08-02 `+0x99` gloss + 70°-absence, F08-08 substring count, F08-12 slot-0,
07F-44 offset dust). **No invented numbers, phantom callers, or absent UE values were found in
either file**; the two overstatements misattribute real evidence rather than inventing it.

## Corrected counts (final)

- `_fresh_07`: 65 written / 56 distinct. VE×1 CONFIRMED · FIXED×5 CONFIRMED ·
  STILL_UNVERIFIED×3 CONFIRMED-honest + 07F-38 → **PORT_DECISION (closed-by-labelling)**.
  No REGRESSED rows surfaced in the checked legs.
- `_fresh_08`: 30 tickets. RESOLVED×12 CONFIRMED · OVERSTATED×2 (F08-17 → chain-level;
  F08-30 native leg → prior-pass disasm) · PARTIAL×4 CONFIRMED · TERMINAL×12 CONFIRMED.
  New this pass at Depth-1: F08-27 producer recount 478/439/17/22 reproduced exactly.
- **not verified:** runtime/GPU behaviour (read-only brief); F08-18 exhaustive body-absence;
  F08-30's 2.0 value itself (prior-pass disasm only — settling it needs a `-noanalysis
  -readOnly` batched re-decompilation of the door-ctor tail, out of scope here).
