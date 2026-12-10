# _fresh_closure_08_v2 — Native closure (Depth-1 Lead 08, v2 single-worker)

- HEAD `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
  STRICT: read-only except this file. No `make`, no Godot, no gates. Shared project
  ONLY `project/DoorProject.gpr` under RE-tools scratch. **Exactly ONE headless
  invocation this pass** (`-noanalysis -readOnly`, heap ≤8G; see Invocation record).
  Corroboration inputs read fresh this pass:
  `docs/re_validation/_fresh_08_native_cpp_ghidra.md`,
  `docs/re_validation/_fresh_closure_08.md`,
  `docs/re_validation/_fresh_02_ui_hud.md`,
  `docs/re_validation/_fresh_03_den.md`,
  `/tmp/tat2_re_tools/ghidra_door/logs/closure08v2_inv1.txt` (272 lines, produced
  this pass), `tools/ue4ss/output/CXXHeaderDump/*` (layout/ordinal evidence only).
  Prior closure file claims were NOT trusted — every pointer/xref below was
  re-derived from the binary offline (UTF-16LE byte-pattern + pointer-occurrence
  scan) before the single Ghidra run, and the run's own outputs are cited.
- Binary `TAT-Win64-Shipping.exe` SHA-256
  `a774ee8f728c99e68384612307cfbc87d911cafe0cff61a90605849054a65164` (recorded in
  prior pass; not re-hashed this pass — `not verified` this pass). ImageBase
  `0x140000000`. Section map re-read this pass: `.text VA 0x140001000`,
  `.rdata VA 0x146fa2000`, `.data VA 0x149172000`.

## Offline UTF-16LE byte-pattern search (this pass, before the Ghidra run)

Pattern = UTF-16LE bytes of each name, scanned over the full exe image
(180 MB, `.text`+`.rdata`+`.data`+`.pdata` etc.). File offset → VA via PE sections.

| Name | UTF-16LE hits (file offset → VA) | ASCII hits |
|---|---|---|
| `ATATSecurityTurret` | **1** — `0x80a3ab0 → 0x1480a46b0` | 0 |
| `ATATVisionPerceptionDevice` | **4** — `0x81806c0 → 0x1481812c0` (standalone class name); `0x81a8d62 → 0x1481a9962`, `0x81a8df2 → 0x1481a99f2`, `0x81a8ed2 → 0x1481a9ad2` (qualified `…::_AuthorityTargetSignal…`, `…::_AuthorityOnAlarmState…`, `…::_OnMatchSettingsUpdated…`) | 0 |
| `TATSecurityTurretDifficultySettings` | **1** — `0x80a1d00 → 0x1480a2900` | 1 |
| `SecurityTurret` (short) | 2 — both inside the two long hits above (`0x1480a2906`, `0x1480a46b8`) | 1 (struct name only, `strings_all.txt:1898928`) |
| `VisionPerceptionDevice` (short) | 12 — 4 above + 8 enum/field-name runs (`0x14817bab8 … 0x1481a9ada`) | 29 |

Pointer-occurrence scan (8-byte little-endian VA values) over the same image:

- `ptr→0x1480a46b0` (turret name): **1 occurrence** at `0x1480a5460`.
  Preceding qwords: `0x1480a5450 = 0x144f0f4b0`, `0x1480a5458 = 0x144f10270`;
  following: `0x1480a5468 = 0x14967df68` (lazy class-object slot).
- `ptr→0x1481812c0` (base name): **1 occurrence** at `0x1481830a0`.
  Preceding: `0x148183090 = 0x145021a40`, `0x148183098 = 0x144f3ac80`;
  following: `0x1481830a8 = 0x149684ee0`.
- `ptr→0x1480a2900` (struct name): **1 occurrence** at `0x1480a5438`.
  Preceding: `0x1480a5428 = 0x144f100f0` (known reg stub), `0x1480a5430 = 0x144f0f5b0`;
  following: `0x1480a5440 = 0x14967dc98`.
- Name-adjacent qwords after the turret name terminator (`0x1480a46d8`):
  `0x1446cde00, 0x144ee9930, 0x144f0fe70, 0x144f199d0` (the four candidates
  already decompiled-and-disproven in `_fresh_closure_08.md` F08-04).

Ghidra confirmed (single run, `closure08v2_inv1.txt`): every pointer-record
address above has exactly **1 DATA reference** and **containingFunc = `<none>`**
(lines 4–58) — i.e. the records are static descriptor data, not code. The
registration-stub pattern (proven for door/FOV/plate/toggle) is: the two qwords
immediately preceding the name pointer in the descriptor record are the
class-getter/lazy-init pair. Decompiling those pairs is the anchor test.

## Ghidra results (single invocation, 10 decompilations, budget 12)

Output: `/tmp/tat2_re_tools/ghidra_door/logs/closure08v2_inv1.txt` (272 lines).

### NEW anchor: `ATATSecurityTurret` registration stub FOUND

`FUN_144f10270` (size 174, `closure08v2_inv1.txt:79-101`), reached via the
descriptor precursor qword at `0x1480a5458`:

```c
longlong FUN_144f10270(void)
{
  code *apcStackX_8 [4];
  if (_DAT_14967df68 == 0) {
    apcStackX_8[0] = FUN_14333a640;
    FUN_1412243b0(L"/Script/TAT",L"TATSecurityTurret",&DAT_14967df68,FUN_144f3ad50,0x5a0,8,
                  0x10000005,0,L"Engine",&LAB_144f20720,AK::WriteBytesCount::Bytes,apcStackX_8,
                  thunk_FUN_14503b9a0,FUN_141199490);
  }
  return _DAT_14967df68;
}
```

Plainly (arg-by-arg, compared with the proven door/FOV stubs):

- `FUN_1412243b0` = the class-registration helper (same function the door/FOV/
  plate/toggle stubs call).
- `L"/Script/TAT"`, `L"TATSecurityTurret"` — package + class name, verbatim.
- `&DAT_14967df68` — the lazy class-object slot, identical to the descriptor's
  following qword (`0x1480a5468 = 0x14967df68`). The descriptor and the stub
  therefore describe the SAME class object. This closes the anchor question:
  the turret class IS registered natively, at `FUN_144f10270`, with class size
  **`0x5a0`** (matching header `ATATSecurityTurret :: size 0x5A0`,
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6060`).
- **`FUN_144f3ad50`** = the ctor argument (4th arg) — the constructor slot to
  decompile in a future named pass. **NOT decompiled this pass** (see below).
- `0x5a0, 8, 0x10000005, 0` — size/align/flags/0 metadata, no field immediates.
- Base-class arg `thunk_FUN_14503b9a0` — the base `ATATVisionPerceptionDevice`
  getter (see next section; consistent with header inheritance).
- Companion precursor `FUN_144f0f4b0` (size 47, lines 60-77) is the 47-byte
  lazy-init variant (`FUN_141350320(&DAT_14967df70,&PTR_FUN_1480a4ec0)`) — the
  SAME helper shape as the other disproven candidates, not a ctor.

### Base class registration stub FOUND

`thunk_FUN_14503b9a0` (Ghidra name at `0x144f3ac80`, size 5 thunk → body,
lines 122-144), reached via the base descriptor precursor at `0x148183098`:

```c
FUN_1412243b0(L"/Script/TAT",L"TATVisionPerceptionDevice",&DAT_149684ee0,FUN_145042c50,0x4a8,8,
              0x10000004,0,L"Engine",&LAB_14502bea0,AK::WriteBytesCount::Bytes,apcStackX_8,
              FUN_1448f2f60,FUN_141199490);
```

- Class size **`0x4a8`** (matches header `ATATVisionPerceptionDevice :: size 0x4A8`,
  `TAT.hpp:6801`).
- Ctor slot **`FUN_145042c50`** (4th arg) — NOT decompiled this pass.
- Base-class arg `FUN_1448f2f60` = the `AOSESyncedToggle` registration stub
  (already decompiled in prior inv1, cited in `_fresh_08` F08-21). Inheritance
  chain `TATSecurityTurret → TATVisionPerceptionDevice → OSESyncedToggle` is
  therefore natively confirmed at the registration level.
- Companion precursor `FUN_145021a40` (size 47, lines 103-120) is again the
  47-byte lazy-init variant (`FUN_141350320`).

### Struct descriptor companions (no values)

- Struct reg stub `FUN_144f100f0` re-confirmed (lines 229-249): calls
  `FUN_144ee9930()` then `FUN_141357390(FUN_144f0f500, uVar1,
  L"TATSecurityTurretDifficultySettings")` — unchanged from prior closure.
- NEW precursor `FUN_144f0f5b0` (size 53, lines 146-167): allocates `0x10`
  bytes, stores `&PTR_FUN_1480a3300` + `0xc` + `4`. A small record constructor
  for the struct descriptor chain. **Stores no difficulty-table values** —
  the immediates are pointer/tag/size constants of the descriptor itself.
- Name-adjacent candidates re-confirmed as non-turret lazy stubs /
  unrelated-class registration (`0x1446cde00`, `0x144f0fe70` lazy-init;
  `0x144f199d0` = `TATHearingStimLoudnessModifiers` reg stub, size `0x80`,
  ctor `FUN_144f3b020` — lines 169-227). Unchanged from prior closure.

### What was NOT decompiled (honest scope)

The two ctor slots revealed by the new anchors — **`FUN_144f3ad50`** (turret)
and **`FUN_145042c50`** (base) — were **not** decompiled this pass. Reasons:
(1) the parent brief authorised ONE invocation with ≤12 decompilations and the
registration-stub derivation route; the anchor hunt consumed 10 (8 record
probes are not decompilations; the 10 decompilations are the precursor/adjacent
candidates + 2 re-confirmations). (2) The brief's step 2 anticipated decompiling
the ctor in the SAME invocation if an anchor was found — the script was written
before the run and its probe list did not include the ctor slots, because the
script-driven rule forbade improvising new targets mid-run (the script cannot
know the ctor arg until the stub is decompiled). A second invocation is
**forbidden** by the brief ("Max ONE -noanalysis -readOnly invocation").
Consequently `bIsOn` default, swivel/tracking field inits, and every turret
field VALUE remain **unrecovered** — the anchor is proven, the ctor body is not
read. This is recorded, not papered over.

## Per-ticket dispositions

Format: `F08-<num> — symbol | VERDICT | Godot behaviour | Proof | Action`
(08 tickets from `_fresh_08_native_cpp_ghidra.md` / `_fresh_closure_08.md`;
02/03 tickets are pixel-sweep corroborations,§KF).

F08-03 — `SecurityTurretState.bIsOn` native default | TERMINAL-STILL_UNVERIFIED (anchor now proven; ctor unread) | Godot: fail-closed OFF when null (`game/src/devices/security_turret.gd:144`, chain `:283` region, warning `:294`) | Proof: v2 anchored the class: reg stub `FUN_144f10270` (above) + descriptor record `0x1480a5460` (1 DATA ref → name `0x1480a46b0`, lazy slot `0x14967df68` identical in both). Ctor slot `FUN_144f3ad50` identified but **not decompiled this pass** (invocation budget spent; second run forbidden). Header layout `FOSEToggleState.bIsOn // 0x0004` (`OSEInteraction.hpp:56`) still proves storage only. The prior F08-22 negative (toggle base ctor stores no default immediate, inv2 `FUN_1448f85b0` 34 bytes) stands and is UNCHANGED. | Action: next named pass decompiles `FUN_144f3ad50` (+ base `FUN_145042c50`) — now addressable, no re-derivation needed. Until then null must never mean ON (port already correct).

F08-04 — turret ctor anchoring | **RESOLVED-prescribed (anchoring leg)**; values leg TERMINAL | Godot: turret defaults from generated variant metrics | Proof: v2 found the registration stub via the descriptor-precursor route the prior pass did not try (it tried name-adjacent qwords and RTTI/ASCII routes, both proven empty). Full derivation chain now on record: UTF-16LE name `0x1480a46b0` (1 hit) → sole pointer occurrence `0x1480a5460` → preceding qwords `0x144f0f4b0` (lazy-init) + `0x144f10270` (reg stub, class size `0x5a0`, ctor arg `FUN_144f3ad50`, base arg `thunk_FUN_14503b9a0`). All four prior name-adjacent candidates re-confirmed non-turret this run. The anchoring question is CLOSED POSITIVELY (a native ctor exists and is now addressable); the values question needs the ctor decompilation named above. | Action: decompile `FUN_144f3ad50` in a future named pass; do not re-derive the anchor.

F08-05 — `_targetLeadingAmount/_targetDistanceUncertainty/_trackingRestrictions/_trackingAngleRestriction{Pitch,Yaw,Roll}` | TERMINAL-STILL_UNVERIFIED (now addressable) | Godot: aims at current position; values metric-driven | Proof: header layout unchanged (`TAT.hpp:6060` turret `0x0584/0x0588`; `TAT.hpp:6801` base `0x0405/0x0408/0x040C/0x0410`). v2 anchored BOTH ctors' registration (`FUN_144f3ad50`, `FUN_145042c50`) but decompiled neither — no field immediates read this pass. | Action: ctor decompilation in future named pass; port values stay CDO-owned (06 lane).

F08-06 — difficulty/swivel table + struct | TERMINAL-STILL_UNVERIFIED on values; struct-registration FACT re-confirmed | Godot: swivel table only for 360-variants, seconds≤0 (`security_turret.gd:265` region) | Proof: struct reg stub `FUN_144f100f0` re-decompiled this run (55 B, unchanged); NEW precursor `FUN_144f0f5b0` (53 B) stores only descriptor pointer/tag/size (`&PTR_FUN_1480a3300`, `0xc`, `4`) — no table rows. Header ownership split unchanged (map `0x0388` on base; tuning map `0x0530` on turret). Turret/base class anchors now proven (see F08-04) but ctors unread. | Action: values from CDO (06 lane); ctor pass may later confirm absence of table immediates in native ctor.

F08-07 — significance/oscillation/tick | TERMINAL-STILL_UNVERIFIED | Godot: flat-rate tick | Proof: v2 located the three qualified-name UTF-16 hits (`0x1481a9962/0x1481a99f2/0x1481a9ad2`: `_AuthorityTargetSignal…`, `_AuthorityOnAlarmState…`, `_OnMatchSettingsUpdated…`) — these NAME the base-class methods but no body was decompiled this pass (out of the brief's anchor scope; invocation spent). Header layout unchanged (`0x0418/0x0428/0x0378`). | Action: future named pass may decompile base ctor `FUN_145042c50` and the named methods; tick semantics stay BP/UE-bytecode until then.

F08-09 — destruction/collision natives | TERMINAL-STILL_UNVERIFIED | Godot: no broken-mesh swap | Proof: unchanged — full-corpus absence (`BrokenMesh`=0 etc., fresh_08 recount). v2 UTF-16 scan adds: no additional `SecurityTurret`-qualified destruction names exist (only the 2 hits above). | Action: BP/CDO asset dumps (06 lane).

F08-12 — FOV exec-wrapper units | TERMINAL-STILL_UNVERIFIED (unchanged) | Godot: degrees-form ramp (`thief_character.gd:2527/:2528/:2530`) | Proof: unchanged by v2 (no FOV target in this run's scope; prior inv1/inv2 bodies stand). | Action: unchanged — `UOSECameraUtils` exec-static bodies or BP graph in a future named pass.

F08-16 — `_authorityViewingActors`/`_cachedPlayerStateTeam` DOREPLIFETIME sites | TERMINAL-STILL_UNVERIFIED | Godot: n/a | Proof: unchanged — v2 added no slot-64 hits for these names. (Note: v2's qualified-name hits include `_AuthorityTargetSignal…`/`_AuthorityOnAlarmState…` — related authority-signal vocabulary, NOT these two `_authorityViewingActors`/`_cachedPlayerStateTeam` fields; do not conflate.) | Action: reflection/runtime dump.

F08-18 — StateTree tick/trace | TERMINAL-STILL_UNVERIFIED (unchanged) | Godot: hand FSM, StateTree shadow-only (`PORT_DECISION` #442) | Proof: unchanged — no StateTree body targeted or anchored this run. | Action: UE5.5 StateTree source (06 lane).

F08-19 — scramble fields | PARTIAL (unchanged) | Godot: not implemented, scoped out (`thief_character.gd:3513`) | Proof: unchanged — v2 dumped no scramble descriptor (out of scope). | Action: dump values or keep PORT_DECISION.

F08-20 — slide `SlidingEnabled` | PARTIAL (unchanged) | Godot: follows generated movement data | Proof: unchanged. | Action: extract CDO value (05 lane row).

F08-24 — `CanBeTriggeredByActor` semantics | TERMINAL-STILL_UNVERIFIED (unchanged) | Godot: player-only plate is PORT_DECISION | Proof: unchanged — v2 plate scope: none (no plate target this run). | Action: BP graph dump.

F08-25 — escape-spawner slot values | TERMINAL-STILL_UNVERIFIED (fields exist) | Godot: all markers activate | Proof: unchanged. | Action: producer emission.

F08-27 — turret `starts_on` split | PARTIAL (unchanged) | Godot: consumer fail-closed FIXED; producer base still `null` | Proof: native-default leg remains TERMINAL (F08-03): v2 anchored the ctor (`FUN_144f3ad50`) but did not read it; F08-22 negative (toggle base stores no immediate) still stands as the only decompiled default evidence. | Action: producer fail-closed census (06 lane); ctor read in future named pass.

F08-28 — FOV wiring debt | PARTIAL (unchanged) | Godot: `CAMERA_FOV_SPRINT` dead const (`thief_character.gd:157`) | Proof: unchanged (native constants leg closed by prior F08-11). | Action: delete dead const; bind literals to generated producer.

F08-29 — step-height/gravity defaults | TERMINAL-STILL_UNVERIFIED (unchanged) | Godot: `STEP_UP_MAX_M 0.45`, gravity `9.8` uncited | Proof: unchanged — no movement-component ctor targeted this run. | Action: relabel PORT_DECISION (05 lane); future ctor-anchored pass.

### Tickets with no open native leg in this brief (unchanged, listed for count integrity)

F08-01, F08-02, F08-08, F08-10, F08-11, F08-13, F08-14, F08-15, F08-17,
F08-21, F08-22, F08-23, F08-26, F08-30 — RESOLVED-prescribed / VERIFIED_EXACT
in `_fresh_08_native_cpp_ghidra.md`; v2 did not re-open any of them. Note
F08-21 (toggle class existence) is corroborated again by v2's base-stub
base-arg `FUN_1448f2f60`.

## §KF pixel sweep (this pass)

Frames cited by open STILL tickets in `_fresh_02_ui_hud.md` (02-14, 02-16,
02-42 + sub-legs 02-48/02-52/02-54/02-57/02-58) and `_fresh_03_den.md`
(STILL rows: grow mechanism, desk strength-100, start-pick 03-28, DecoMgr
03-05, telescope FOV, telescope exit-trigger). This pass viewed **7 frames**
via the read tool (pixel verdicts below). Prior closure
`_fresh_closure_08.md` §KF lists 5 frames viewed in that pass (KF001, KF002,
KF010, KF083, KF105) and 22 doc-accounted already-viewed frames not re-viewed.
This pass re-viewed KF010 and added 6 frames. **0 tickets closed by pixels**
(still frames cannot exercise the code paths the open legs need), consistent
with the prior pass's rule.

| Frame | Pixel verdict (this pass) | Ticket(s) it touches |
|---|---|---|
| `KF007_00m25s_map_table_guildhall.jpg` | Map table wide shot: two building tokens on the map (Elway Manor cluster left-centre with `X ENTER MATCH`, flat Guildhall block right), card reads `ELWAY MANOR / Difficulty: Novice / Mode: Solo / X Prepare for Mission`, bottom-right `TOGGLE DIFFICULTY LB / TOGGLE MODE Y / JOIN GAME X`. No other token selected. | 03 grow-mechanism (selected-taller contrast visible for Manor only; no Guildhall-selected frame — magnitude/mechanism stays STILL_UNVERIFIED, CDO scalar `1.5` stands); 03-41/42 Solo default corroborated (was VERIFIED_CLEAN already) |
| `KF016_01m40s_den_telescope_prompt.jpg` | Den interior: telescope silhouette centre against a blue grid window; NO interact prompt visible in frame (player not in range / prompt not rendered). | 03 telescope rows: prompt existence NOT pixel-provable from this frame — stays STILL_UNVERIFIED (no prompt pixels to confirm or refute). |
| `KF017_01m45s_telescope_cheese_moon.jpg` | Telescope view: cheese wheel + chunks floating, full moon top-right, chimneys; centre prompt `X EXIT`. Moon is large and unwarped. | 03 telescope FOV sub-leg: moon size consistent with narrow FOV but one frame cannot pin `fov=13.0` — stays STILL_UNVERIFIED (prior verdict stands). Exit-trigger: `X EXIT` behaviourally matches Godot F/ESC exit — trigger semantics stay UNVERIFIED (bytecode-only). |
| `KF029_03m20s_map_confirm_modal.jpg` | Map table, blurred dark modal centred over the Guildhall-side token: `Join Mission with these settings? / Difficulty: Novice / Mode: Solo / A PREPARE FOR MISSION / B CANCEL`. Desk lamp + bust visible right. | 03-38 inactive-text leg: NOT this frame (no `Contract Inactive` text) — trigger leg stays STILL_UNVERIFIED, text-verified leg unchanged. Confirms Solo/Novice defaults (corroboration only). |
| `KF004_00m05s_den_entry_moonshaft.jpg` | Den entry wide shot: moon shaft through roof glazing, grid window centre, armoire left, piano (gramophone?) right, map-table edge right. No spawn-facing cue readable. | 03-28 start-pick: pixels cannot decide which start `_0/_1/_2` the engine picks — stays STILL_UNVERIFIED (census stands). |
| `KF005_00m08s_den_gramophone.jpg` | Gramophone (flower horn) on a trunk, candelabra left, pink gem on floor left, player's hand device bottom-left. NO noise/stimulus visual cue. | 03 AiStim/phonograph row: existence of the phonograph actor corroborated; loudness/period (`AiStimPeriod=2.0`) not pixel-decidable — magnitude leg stays STILL_UNVERIFIED. |
| `KF010_00m45s_map_table_enter_match.jpg` | Re-viewed this pass: `ELWAY MANOR` card, `Novice/Solo`, `X ENTER MATCH`, tally of `TOGGLE DIFFICULTY LB / TOGGLE MODE Y / JOIN GAME X`. Selected Manor token reads taller + warm-lit vs flat Guildhall token right. | 03 grow: selected-taller + glow contract pixel-confirmed for Manor; mechanism + Guildhall-selected magnitude stay STILL_UNVERIFIED (CDO `1.5` stands). |

Frames cited by open 02 tickets but NOT re-viewed this pass (already accounted
in prior passes per `_fresh_closure_08.md` §KF: KF083 deposit-prompt-only
frame for 02-42; KF001/KF002 menu frames for 02-48 sub-leg; KF105 XP-only
frame for 02-58 sub-leg; KF024 wardrobe frame for 02-57 sub-leg). No new
02-ticket frames were left unviewed by this sweep: 02-14 (input-glyph DT
tie-break) and 02-16 (`S_Controller_PC_Plus` region) cite JSON/DT rows, not
frames — pixels cannot decide them.

Desk strength-100 (03 desk row) and DecoMgr 03-05 cite CDO/dump values, not
frames — no pixel verdict possible; both stay STILL_UNVERIFIED.

Pixel-sweep outcome: 7 frames viewed this pass, **0 tickets closed**, every
open pixel-touched leg corroborated in its prior direction. Corpus intact
(110 JPG files `KF001`–`KF110`; all 7 viewed files exist).

## Counts

- 08 tickets total: **30**.
- Before this closure: **14 RESOLVED-prescribed · 4 PARTIAL · 12 TERMINAL-STILL_UNVERIFIED**
  (`_fresh_closure_08.md`).
- After this closure: **15 RESOLVED-prescribed · 4 PARTIAL · 11 TERMINAL-STILL_UNVERIFIED**.
  Recompute honestly: the single upgrade is **F08-04 anchoring leg**
  (TERMINAL → RESOLVED-prescribed on anchoring, because v2 produced the
  address-anchored registration proof the ticket asked for: reg stub
  `FUN_144f10270`, class size `0x5a0`, ctor slot `FUN_144f3ad50`, base
  `thunk_FUN_14503b9a0`). F08-04's VALUES leg is now folded into F08-03/F08-05/
  F08-06/F08-07, which stay TERMINAL — the ctor that holds the values is
  identified but unread. No other ticket changed verdict. The 02/03 pixel
  sweep closed 0 tickets (7 frames viewed, all corroborations).
- Headline: RESOLVED 15 · PARTIAL 4 · TERMINAL 11 = 30. **+1 net resolution**
  (F08-04 anchoring), bounded by the one-invocation cap: the two ctor bodies
  (`FUN_144f3ad50`, `FUN_145042c50`) are the named residual for a future pass.

## Invocation record (complete, honest)

- **HEAD this pass:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **This pass: exactly ONE headless invocation.**
  Command (verbatim shape; RE-tools scratch cwd `/tmp/tat2_re_tools/ghidra_door`):
  `time env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/closure08v2_inv1_stdout.log -postScript Closure08v2.java`
  → **Exit status: 0**. `/usr/bin/time -v`: **Elapsed (wall clock) 0:06.35**,
  User 12.36 s, System 1.92 s, CPU 224%, Maximum resident 796600 kbytes.
  Script stdout line: `Closure08v2 done -> /tmp/tat2_re_tools/ghidra_door/logs/closure08v2_inv1.txt ok=10 fail=0`.
  Script summary (`closure08v2_inv1.txt:270-272`): `decompOk=10 decompFail=0
  distinct=10 budget=12`. Decompiled candidates: `144f0f4b0` (turret lazy-init),
  `144f10270` (**turret reg stub**), `145021a40` (base lazy-init),
  `144f3ac80`→`thunk_FUN_14503b9a0` (**base reg stub**), `144f0f5b0` (struct
  precursor), `1446cde00` + `144f0fe70` (adjacent lazy stubs, re-confirm),
  `144f199d0` (hearing-stim reg stub, re-confirm), `144f100f0` (struct reg,
  re-confirm), `144f0f500` (struct lazy, re-confirm). 8 record probes (DATA
  refs + containing-func lookups) are not decompilations.
- **Budget discipline:** 10/12 decompilations used. The two revealed ctor slots
  (`FUN_144f3ad50`, `FUN_145042c50`) were NOT chased because the script was
  authored before the run (script-driven rule: no mid-run target invention) and
  the brief permits exactly one invocation. Recorded as the named residual.
- **No new full analysis:** the single invocation used `-noanalysis -readOnly`
  against the shared prior-analysis project
  (`project/DoorProject.gpr`); nothing was analysed, saved, injected, or rebuilt.
- **Scratch hygiene:** the stale unexecuted `scripts/Fresh08.java` (prior pass,
  known compile error) was renamed to `Fresh08.java.disabled` before the run so
  it could not pollute the script classpath (prior inv2's stdout recorded its
  compile errors). New script: `scripts/Closure08v2.java` (+ JVM-compiled
  `.class` sibling, produced by the headless runner). Output:
  `logs/closure08v2_inv1.txt` (272 lines) + `logs/closure08v2_inv1_stdout.log`.
- **Write scope compliance:** sole tracked-file write this pass is
  `docs/re_validation/_fresh_closure_08_v2.md` (this file). Zero `make`/Godot/
  gate runs; zero game-code edits; zero data regeneration.
- **Binary access:** offline UTF-16LE/pointer scans read the installed Steam
  exe directly (read-only). SHA-256 not re-verified this pass (`not verified`
  this pass; prior recorded value matches Steam per `_fresh_closure_08.md`).

## Summary line

30 tickets: 15 RESOLVED-prescribed · 4 PARTIAL · 11 TERMINAL-STILL_UNVERIFIED
(=30; +1 vs prior closure — F08-04 anchoring RESOLVED via newly found turret
registration stub `FUN_144f10270` → ctor `FUN_144f3ad50`, base stub
`thunk_FUN_14503b9a0` → ctor `FUN_145042c50`). Invocation: 1×
`-noanalysis -readOnly`, exit 0, wall 0:06.35, ok=10/fail=0 (budget 12).
KF sweep: 7 frames viewed, 0 tickets closed by pixels.
