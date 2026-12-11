# Anim Proof Census — cycle4 C2 (animation)

- **HEAD:** `7497e52f` (verified live; dirty tree preserved — this census's edits are listed in §7).
- **Method:** Python census only (no Godot run for this document). Command:
  `python3 /tmp/opencode/anim_census.py` (regenerates this file).
- **Ground truth:** `game/data/generated/anims_meta.json` + `anims_manifest.json` (995 clips each) cross-checked against raw CUE4Parse dumps under `extracted/json/Art/Animation/**`.

## 1. Counts (measured)

- Meta clips: **995**; manifest clips: **995**.
- Distinct clips named in port tables (CLUB/HA/LANTERN/FP/FP_TOOL/TP_CRANK/GEAR/TP_TAKEDOWN/TP_KNOCKDOWN/TP_COMBAT): **93**; present in meta+manifest: **92**; absent: **1** ['AN_GuardEnforcer_Lantern_VigilantSuspicious_Search'].
- `CLUB_CLIPS`: 16 clip references (16 distinct).
- `HA_CLIPS`: 16 clip references (16 distinct).
- `LANTERN_CLIPS`: 19 clip references (19 distinct).
- `FP_CLIPS`: 3 clip references (3 distinct).
- `FP_TOOL_CLIPS`: 49 clip references (48 distinct).
- `TP_CRANK_CLIPS`: 1 clip references (1 distinct).
- `GEAR_CLIPS`: 2 clip references (2 distinct).
- `TP_TAKEDOWN_CLIPS`: 3 clip references (3 distinct).
- `TP_KNOCKDOWN_CLIPS`: 2 clip references (2 distinct).
- `TP_COMBAT_CLIPS`: 2 clip references (2 distinct).
- Thief `_fp_play_action("…")` literal roles: 13 ['blackjack_swing', 'climb_wall', 'dash', 'disguise_apply', 'dodge', 'fairy_deploy', 'jump_dodge', 'jump_inair', 'jump_land', 'slithersap_throw', 'smoke_throw', 'vistara_equip', 'zipwire_cast']; dynamic role: `_mantle_clip_role` (mantle_050..300).
- Guard play roles (clip_for_role/_play_guard_clip): ['attack', 'knockdown', 'search', 'slip', 'takedown_vic'].
- `PLAYED_MONTAGE_LENGTHS` table: 14 entries; lengths match meta: **14/14**.
- AnimationPlayer `.play(` sites (grep `game/src`, player vars only): **25** lines (see §4).
- Raw root-motion census over 983 dumped AnimSequence/AnimMontage exports: `bEnableRootMotion=True` **414**, explicit False **0**, absent (UE default) **569**.
- Raw `bLoop` present on only **6** clips: [('AN_InsultFairy__Gear_InsultFairy_StandIdle', True), ('AN_Zipwire_Travel_1P', True), ('AN_Climb_Ledge_Idle_Montage', True), ('AN_Hauntstable_Damage_Gas_Montage', True), ('AN_GuardEnforcer_Damage_Gas_Montage', True), ('AN_CivMale_Cower', True)].
- BlendSpace sample RateScale: 112 samples across 14 assets; non-1.0: **5** [('BS_HitReactAdd', "AnimSequence'AN_HitReactAdd_R'", 0.5), ('BS_Ladder', "AnimSequence'AN_Ladder_Move_Down'", 1.5), ('BS_Ladder', "AnimSequence'AN_Ladder_Move_Up'", 1.5), ('BS_Pipe', "AnimSequence'AN_Pipe_Move_Down'", 1.5), ('BS_Pipe', "AnimSequence'AN_Pipe_Move_Up'", 1.5)] (quoted live fields — see §5).

## 2. Per-table clip provenance (duration / rate / loop / root-motion)

Duration = meta `length` = raw `SequenceLength` = GLB length copied by `_retarget_general` (`out.set_length(src.get_length())`) → **DUMP-VERIFIED** wherever the clip is in meta. Rate: no raw clip carries PlayRate/RateScale (census: 0 clips with RateScale in raw props) → authored rate **1.0 DUMP-VERIFIED**; FP/civilian/TP players never set `speed_scale` (grep: only guard sets it). Loop: raw `bLoop` exists on 6 clips only → every port loop flag is **PORT-ASSIGNED** (state-machine decision, §3 closer). Root-motion: `bEnableRootMotion` raw flag per clip below.

### CLUB_CLIPS (guard roles; loop=LOOP_ROLES, strip=STRIP_ROOT_TRANSLATION)

| Clip | Duration | Rate | Loop (raw) | Root motion (raw) | Notifies |
|---|---|---|---|---|---|
| 10.0333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| 0.6667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 2 notifies |
| 2.1333s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 3 notifies |
| 1.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 6.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| 5.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| 3.3000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 6 notifies |
| 5.8333s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 17 notifies |
| 5.9000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| 2.2000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 4 notifies |
| 3.5000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 3.5000s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 5 notifies |
| 1.6667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 1.6667s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 7 notifies |
| 1.6667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 1.6667s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 5 notifies |

### HA_CLIPS (guard roles; loop=LOOP_ROLES, strip=STRIP_ROOT_TRANSLATION)

| Clip | Duration | Rate | Loop (raw) | Root motion (raw) | Notifies |
|---|---|---|---|---|---|
| 10.0667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.6667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 2 notifies |
| 5.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 3.3000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 8 notifies |
| 5.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 2.2000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 6 notifies |
| 2.1333s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 3 notifies |
| 1.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 5.8333s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 17 notifies |
| 6.0000s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| 3.5000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 3.5000s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 5 notifies |
| 1.6667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 1.6667s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 7 notifies |
| 1.6667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 1.6667s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 5 notifies |

### LANTERN_CLIPS (guard roles; loop=LOOP_ROLES, strip=STRIP_ROOT_TRANSLATION)

| Clip | Duration | Rate | Loop (raw) | Root motion (raw) | Notifies |
|---|---|---|---|---|---|
| 2.1333s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 3 notifies |
| 1.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 10.0333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.7333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 0 notifies |
| 1.4667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 4 notifies |
| 9.3333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| 5.9333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| 3.3000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 6 notifies |
| 5.9333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| 1.1000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 0 notifies |
| 9.3333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| `AN_GuardEnforcer_Lantern_VigilantSuspicious_Search` | **ABSENT** | — | — | — | — |
| 5.8333s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 17 notifies |
| 3.5000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 3.5000s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 5 notifies |
| 1.6667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 1.6667s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 7 notifies |
| 1.6667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 1.6667s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 5 notifies |

### FP_CLIPS + FP_TOOL_CLIPS (thief 1P; strip_root=true always, loop per table `loop` flag)

| Clip | Duration | Rate | Loop (raw) | Root motion (raw) | Notifies |
|---|---|---|---|---|---|
| 0.6667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 11 notifies |
| 2.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 1.0000s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.9667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 1.5667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 2.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 0 notifies |
| 2.0667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 0 notifies |
| 0.9833s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 0 notifies |
| 0.9000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 0 notifies |
| 0.9000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 1.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 3.3333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 3.3333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.7333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.9667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 2.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 2.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.7000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.8000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.7500s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 0 notifies |
| 1.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 0 notifies |
| 1.1667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 1.7500s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 2.2500s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 2.5833s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw `bEnableRootMotion=True` | 1 notifies |
| 4.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 1.9833s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 2 notifies |
| 3.7833s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.4833s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.5000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.9667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 2.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| 0.8333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |
| 0.6333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 2.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 4.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 2.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 4.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.9833s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 1.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 1.3333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 4.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 2.9000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 7.5667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.9667s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.9000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.0833s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | raw `bLoop=True` | raw absent (UE default false) | 0 notifies |
| 0.3333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.8333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.3500s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 0.9000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |

### TP_CRANK_CLIPS

| Clip | Duration | Rate | Loop (raw) | Root motion (raw) | Notifies |
|---|---|---|---|---|---|
| 4.6667s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 1 notifies |

### GEAR_CLIPS

| Clip | Duration | Rate | Loop (raw) | Root motion (raw) | Notifies |
|---|---|---|---|---|---|
| 1.3333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 4.3533s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |

### TP_TAKEDOWN_CLIPS

| Clip | Duration | Rate | Loop (raw) | Root motion (raw) | Notifies |
|---|---|---|---|---|---|
| 4.2336s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 4 notifies |
| 3.5000s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 4 notifies |
| 1.6667s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 5 notifies |

### TP_KNOCKDOWN_CLIPS

| Clip | Duration | Rate | Loop (raw) | Root motion (raw) | Notifies |
|---|---|---|---|---|---|
| 2.0000s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |
| 2.6333s (sequence) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 0 notifies |

### TP_COMBAT_CLIPS

| Clip | Duration | Rate | Loop (raw) | Root motion (raw) | Notifies |
|---|---|---|---|---|---|
| 0.6667s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 5 notifies |
| 0.6667s (montage) | rate 1.0 (no raw PlayRate/RateScale) | no raw bLoop → port-assigned | raw absent (UE default false) | 5 notifies |

## 3. Attribute provenance rules (what is dump, what is port)

- **Duration: DUMP-VERIFIED** for every table clip present in meta (GLB length copied; `PLAYED_MONTAGE_LENGTHS` matches meta 14/14).
- **Rate: authored 1.0 DUMP-VERIFIED** at clip level (0 raw RateScale among sequences/montages). Sole exception surface: BlendSpace *samples* (§5) and the guard locomotion `speed_scale = clampf(planar/clip_speed, 0.35, 1.8)` (`guard_ai.gd` `_update_guard_loco_playback`) — `CLIP_GROUND_SPEED` {neutral_walk 1.24, suspicious_walk 2.5, alert_run 7.6} + lantern override 5.39 are **DERIVED-FROM-GLB** (root travel ÷ length × 1.16 rig scale, per in-code cite `docs/reports/guard-animations.md`), not dump fields → labelled DERIVED, closer: per-clip GLB root-channel re-measure.
- **Loop: PORT-ASSIGNED** everywhere (LOOP_ROLES, FP_TOOL_CLIPS `loop`, civilian hardcoded `true`, TP_CRANK loop=true). Raw `bLoop` exists on 6 clips only. Closer: AnimBP state `bLoop` flags (50 AnimBPs unexecuted, producer drops them).
- **Root motion: stripped, per class** (`animation_library.gd` `_retarget_general` skip `root` TYPE_POSITION_3D when `strip_root`; call sites: FP `build_fp_player`/`ensure_fp_clip` strip=true; TP crank/takedown/combat/knockdown strip=true; gear rotation-only path; guard `STRIP_ROOT_TRANSLATION` = neutral_walk/suspicious_walk/alert_run only; civilian walk strip=true, idle strip=false). 414/782 sequences carry `bEnableRootMotion=True` in raw dump (incl. guard walks, mantle/dash/climb); GLB root channels survive extraction. **No consumer applies root translation** — displacement is scripted velocity (guard loco, thief movement, civilian nav). Classification: locomotion strip = in-place conversion, displacement parity is *scripted-speed* parity (guard rates DERIVED above); traversal (mantle/climb/dash/scramble/zipwire travel) root curves are **STILL_UNVERIFIED** — closer: extract GLB root channels per clip and compare against the port profiles (mantle smoothstep `:3664-3674`, dash impulse, climb speeds).
- **Notifies: data present (3594 in meta), consumed once**: guard melee `CombatHitbox` window via `AnimNotifyScript` clock (`guard_ai.gd` `_play_guard_attack`). Footstep notifies are *not* consumed (thief civilian footsteps are gait/noise-bus driven). Dash `FOVBoost_C` (payload FOVBoost 15.0, 0.2254 s) unconsumed. Closer: per-owner notify pollers against `GuardAnimationLibrary.notify_at`.
- **Blend: crossfade seconds are PORT-INVENTED smoothing** (`play(key, 0.08..0.3)`), *not* authored montage BlendIn/BlendOut (raw dash montage BlendIn 0.0 / BlendOut 0.1). The dirty `parse_anim_meta.py` `_clip_props` now emits `blend_in_s`/`blend_out_s` but generated `anims_meta.json` is not yet regenerated. Closer: consume meta blend fields in the ensure paths.

## 4. Play call sites (AnimationPlayer `.play(`)

```
game/src/core/audio_manager.gd:1527:	_music_player.play()
game/src/core/audio_manager.gd:2481:	player.play()
game/src/core/audio_manager.gd:2614:	player.play()
game/src/core/audio_manager.gd:2774:	_gramophone_player.play()
game/src/core/audio_manager.gd:3219:	player.play()
game/src/core/audio_manager.gd:3237:	player.play()
game/src/player/thief_character.gd:1445:					player.play(clip_name, 0.15)
game/src/player/thief_character.gd:3086:	player.play(SHOCK_MONTAGE, FP_ANIM_BLEND)
game/src/player/thief_character.gd:5500:	player.play(clip_name, FP_ANIM_BLEND)
game/src/player/thief_character.gd:5947:	fp_anim_player.play(clip_name, 0.08)
game/src/player/thief_character.gd:6055:	fp_anim_player.play(clip_name, FP_ANIM_BLEND)
game/src/player/thief_character.gd:6115:		_gear_anim_player.play(start_clip, 0.0)
game/src/player/thief_character.gd:6118:		_gear_anim_player.play(loop_clip, 0.0)
game/src/player/thief_character.gd:6128:		_gear_anim_player.play(_gear_loop_clip, 0.0)
game/src/player/thief_character.gd:6215:	player.play(clip_name, FP_ANIM_BLEND)
game/src/ai/civilian_npc.gd:483:	_anim_player.play("idle" if lib_anim.has_animation("idle") else "walk")
game/src/ai/civilian_npc.gd:763:		_anim_player.play(role, 0.3)
game/src/ai/guard_ai.gd:888:	anim_player.play(key, 0.25)
game/src/ai/guard_ai.gd:909:	anim_player.play(key, 0.15)
game/src/ai/guard_ai.gd:1018:	anim_player.play(key, 0.2)
game/src/ai/guard_ai.gd:1041:	anim_player.play(key, 0.2)
game/src/ai/guard_ai.gd:2681:			anim_player.play(ko_key, 0.25)
game/src/ui/main_menu.gd:658:					ap.play("neutral_idle")
game/src/ui/wardrobe_ui.gd:1561:	ap.play("idle")
game/src/ui/mission_prep_ui.gd:1343:	ap.play("idle")
```

Scene-UI `.play(` (`main_menu.gd:658 "neutral_idle"`, `mission_prep_ui.gd:1343 "idle"`) play authored *scene* AnimationPlayer clips, not UE clips — excluded from clip provenance (no duration/rate claim made by port code). Audio `.play()` sites excluded.

## 5. BlendSpace rates 1.5 / 0.5 — dump-verified, NOT applied

Live raw fields (`SampleData[].RateScale`, 112 samples, 14 assets incl. AimOffset):

- `BS_HitReactAdd` sample `AnimSequence'AN_HitReactAdd_R'`: `RateScale = 0.5`
- `BS_Ladder` sample `AnimSequence'AN_Ladder_Move_Down'`: `RateScale = 1.5`
- `BS_Ladder` sample `AnimSequence'AN_Ladder_Move_Up'`: `RateScale = 1.5`
- `BS_Pipe` sample `AnimSequence'AN_Pipe_Move_Down'`: `RateScale = 1.5`
- `BS_Pipe` sample `AnimSequence'AN_Pipe_Move_Up'`: `RateScale = 1.5`

All other 107 samples: `RateScale = 1.0`. **Disposition: verified but unapplied** — the port has no BlendSpace consumer (0/14 wired); inventing a consumer to apply 1.5/0.5 would fabricate semantics. Closer: AnimationTree/BS1D blend consumer wired to `BS_Ladder`/`BS_Pipe` vertical blend parameter and `BS_HitReactAdd` additive lane.

## 6. Never-played / silent-fallback inventory (mandate deletions & labels)

- **Dash clip**: `_fp_play_action("dash")` (`thief_character.gd:4967`) had **no FP_TOOL_CLIPS entry** → no-op + warning every dash; `AN_Thief_Dash*` absent from `game/src`. Dump-proven: montage `AN_Thief_Dash_F_Montage` 0.283333 s, section `Dash`, segment `AnimPlayRate 1.0`, linked seq `AN_Thief_Dash_F__Move` 0.35 s `bEnableRootMotion=True`, notify `FOVBoost_C` payload 15.0/0.2254 s. Movement `DASH_SPEED_BOOST 8.0 × DASH_DURATION 0.2` stays **PORT_DECISION / STILL_UNVERIFIED** (GA_Dash exposes no Speed/Duration) — closer: GA_Dash ubergraph dump.
- **Scramble clips never play**: `AN_Scramble__In` 0.5 s / `__Loop` 0.083333 s / `__Out_Fall` 0.816667 s (sequences, no root-motion flag) exist in meta+manifest+GLB; port scramble is a *speed window* (`_scramble_settings`, ST12/ST13 surface rows) with the climb clip looping under it. No dump trigger names when In/Loop/Out fire (traversal AnimBP graph undumped) → **STILL_UNVERIFIED, not wired** (wiring would invent the trigger). Closer: traversal ABP state-graph dump.
- **Civilian authored clips 0/43 played** (43 `CivMale` assets in meta; 0 CivFemale): DOWNED played upright generic `idle` (wrong pose), COWER generic idle, FLEE generic walk at raw 1.0 under 4.25 m/s body. Dump-named: `AN_CivMale_Knockdown_Prone__Situp_Idle` 1.666667 s, `AN_CivMale_Cower_Standing_Idle` 6.0 s, `AN_CivMale_Flee_F` 3.9 s, `AN_CivMale_Revive` 4.133333 s. No authored CivMale *walk* exists → wander walk stays labelled stand-in.
- **Guard DAM montage layer**: 0 DAM-tag montages fire (grep: no `Damage_`/`Stagger_`/`WarnAllies` play sites); directional KO falls back to a 90°/0.28 s visual-root tween when no real anims (`guard_ai.gd` knock_out tail) — invented pose, reachable only on the no-clips path, loud-warned. Dump-named revive exists: `AN_GuardEnforcer_Revive` 4.133333 s (seq) / `_Montage` 4.133333 s.
- **Lantern search third fallback** `AN_GuardEnforcer_Lantern_VigilantSuspicious_Search` is **absent from meta/manifest** (dead table entry; earlier explicit entries win).
- **Procedural fallbacks presented as motion** (not clips, recorded for honesty): guard `_update_procedural_anim` bob/pan (sin, 0.05 m), civilian `_rest_bob` (0.02·sin), thief FP-rig head-bob amplitudes (audit C2-10). These are port presentation code, not authored-clip claims; left untouched (out of clip scope) but named here.

## 7. Disposition of this sweep (code changes)

Filled in after edits land — see final report. Census-first: no edit below cites a clip absent from meta/manifest.

