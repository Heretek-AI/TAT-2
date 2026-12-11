# Lane F — FNamePool + Mission Entry (cycle3 @1a67a246)

**Mission A RESOLVED live. Mission B RESOLVED: ticking Elway Manor residency
proved unattended.**

- FNamePool: `0x1493bf640`, Blocks at `+0x10`, byte_off `2*(idx&0xFFFF)`,
  `len=hdr>>6`, `wide=hdr&1`. All 5 known registration slots + metaclass
  `Class` decode correctly in-process (F1). In the F9 mission, the requested
  `DT_HearingStimProperties` DataTable also resolves by name.
- Mission entry: PLAY click → Den CityMap `[F] ENTER MATCH` (Elway Manor) →
  confirm `[SPACE] PREPARE FOR MISSION` → MissionLobby `[F] READY` →
  countdown/travel → briefing `[SPACE] CONTINUE` → Elway Manor climb with
  `Contract: Steal Elway Papers` / `Mission: Steal 4,000 in loot value`.
  GU grew **72,290 (Den) → 128,103 (mission)**; named census 120,191 objects,
  7,707 distinct class ptrs; 550 ticking StateTree rows (`run=0`,
  `changes>0`) across guard/turret spawns in a 12 s poll. This is the first
  ticking mission residency in cycle3.
- Evidence: `/tmp/opencode/huntF/F1..F9/` (fname JSON, series JSONL, PNGs,
  run logs). Scripts: `tools/re/offline_dump/laneF/fname_resolver.py`,
  `tools/re/offline_dump/laneF/drive_mission_f.sh`. No `game/` edits, no
  Godot, no commits. Later re-entry reused the same Den table, so it selected
  Elway Manor (an active contract for that map was present) and a **75
  minute** cleanout limit, whereas F7's Constables' Guildhall lobby had a
  **55 minute** limit and `Contract Inactive`.

## Mission A — FNamePool VA

### Static derivation (no launch)

UE4SS log `tools/ue4ss/output/UE4SS.log`:
`[PS] Found FName::ToString: 0x141137ca0` (ImageBase `0x140000000`).

Disassembly of `FName::ToString` (Number==0 path):

```
141137cc1: cmpb $0x0,0x1493bf3e7        ; init guard
141137cca: lea  0x1493bf640,%r8         ; pool object P
141137cda: call 0x1411287f0             ; init(P)
141137ceb: movzwl %bx,%eax              ; off16 = idx & 0xFFFF
141137cee: shr  $0x10,%edx              ; block = idx >> 16
141137d02: lea  (%rax,%rax,1),%ecx      ; byte_off = 2*off16
141137d05: add  0x10(%r8,%rdx,8),%rcx   ; Blocks[block], Blocks at P+0x10
141137d0a: movzwl (%rcx),%eax           ; header u16
141137d17: shr  $0x6,%r8d               ; len = hdr >> 6
141137d1b: test $0x1,%al                ; wide = hdr & 1
```

Initializer `0x1411287f0` confirms the object shape: it memsets
`P+0x10..P+0x10010` (8192 Blocks pointers), stores the first 0x20000-byte
block at `[P+0x10]`, and installs hash buckets at `P+0x10040` whose
back-pointers store `P`. A leaf re-derived the same constants from five
independent readers (ToString ×2, hash insert, inserter, init).

PE layout: ImageBase `0x140000000`; `.data VA=0x149172000`. The pool at
`0x1493bf640` is in `.data` BSS (zero in file, populated by init).

### Why every cycle3 run got `names=null`

Lane B `live_census.py discover_fname_pool` had two root-cause bugs:

1. **Missing ×2**: it used byte offset `idx & 0xFFFF`; ground truth is
   `2*(idx & 0xFFFF)`. Even with the true pool, validation decoded garbage.
2. **Value-vs-address scan**: it collected pointer *values* from `.data`
   and tried them as the Blocks-array *address*. The Blocks array address
   (`pool+0x10`, a BSS location) is essentially never stored as a value.
   The only stored copies of `P` are the hash-bucket back-pointers, which
   bug (1) then rejected anyway.

### Resolver

`tools/re/offline_dump/laneF/fname_resolver.py` imports `st_dumper` helpers
(`Reader`, `pick_gu`, `collect_objects`), uses the static preferred VA
slide-corrected from `/proc/<pid>/maps`, and falls back to a corrected
address scan (candidate = address `a` whose stored qword is a plausible
`Blocks[0]`) if the constant fails. Synthetic self-test:

```
$ python3 tools/re/offline_dump/laneF/fname_resolver.py --selftest
selftest: *2 decode -> 'Class', 'StateTreeComponent'; naive hdr@0x10=0x0 (expect 0)
SELFTEST PASS: byte_off=2*(idx&0xFFFF), len=hdr>>6, wide=hdr&1
```

### Live validation (F1, Den resident)

```
exe slide vs preferred: 0x0
pool 0x1493bf640 blocks 0x1493bf650: slot StateTreeComponent @0x7fffde1c3600 idx=0x474a5 -> 'StateTreeComponent'
pool 0x1493bf640 blocks 0x1493bf650: slot StateTreeAIComponent @0x7fffde1c3400 idx=0x4749a -> 'StateTreeAIComponent'
pool 0x1493bf640 blocks 0x1493bf650: slot TATSecurityTurret @0x7fffde1e9600 idx=0x49616 -> 'TATSecurityTurret'
pool 0x1493bf640 blocks 0x1493bf650: slot TATAISense_Sight @0x7fffde1e8200 idx=0x4944c -> 'TATAISense_Sight'
pool 0x1493bf640 blocks 0x1493bf650: slot TATAISense_Hearing @0x7fffde1e8000 idx=0x49423 -> 'TATAISense_Hearing'
metaclass of StateTreeComponent @0x7fffde002800 -> 'Class'
```

Named-object spot checks (F1):
`Class @0x7fffde002800`, `StateTreeComponent @0x7fffde1c3600`,
`TATSecurityTurret @0x7fffde1e9600` (all with class_name `Class`).

Named census (F1, Den): `total_objects=72183 distinct_class_ptrs=7064
live_uclass_names=6279`. Against the 1050 CXX headers
(`tools/ue4ss/output/CXXHeaderDump/`, 13,824 extracted names):
**28 live UClasses absent** from headers:

```
AnimNotifyState_CameraAnimation, Breakpoint, ClothSharedSimConfigBase,
CurveEdPresetCurve, DataLayer, Default__Class,
GeometryCacheTrack_FlipbookAnimation, GeometryCacheTrack_TransformAnimation,
GeometryCacheTrack_TransformGroupAnimation, ImgMediaPlaybackComponent,
LiveLinkDrivenComponent, MVVMViewModelBlueprintGeneratedClass, Object,
PawnAction, PawnAction_BlueprintBase, PawnAction_Move, PawnAction_Repeat,
PawnAction_Sequence, PawnAction_Wait, PawnActionsComponent,
PhysicalMaterialPropertyBase, PlayerCameraAnimList,
PolygonSelectionMechanicProperties, RootMotionModifier_SimpleWarp,
SmartObjectCollection, UAkSubmixInputComponent, UCommonVisibilityWidgetBase,
WorldPartitionVolume
```

### Named mission census (F9, Elway Manor resident)

GU `numobj=128103`; named walk `total_objects=120191`,
`distinct_class_ptrs=7707` (vs Den 70,643–72,297 / 7,064 — the mission world
adds ~643 distinct classes and ~48–56k objects). Top classes:
`Function 19933, Package 8041, ScriptStruct 6659, Class 6279,
SceneComponent 5681, StaticMeshComponent 4583,
InstancedStaticMeshComponent 3294, SCS_Node 2690, Enum 2249,
BodySetup 1921, BoxComponent 1623, NiagaraComponent 1600, Texture2D 1562,
AnimNotify_Footstep_Previewable_C 1198, TATSpawnerComponent 1129`.

The `DT_HearingStimProperties` DataTable resolves **only in the mission**
(not in Den): `addr=0x52587680, class_name=DataTable`. Guard/player actor
classes + senses are instantiated: the F9 poll series contains 111 distinct
StateTree objects (1400 StateTreeAIComponent rows, 1250 turret rows,
50 sight, 50 hearing, 25 StateTreeComponent).

## Mission B — unattended entry (reuse of Lane E driver)

Driver: `tools/re/offline_dump/laneF/drive_mission_f.sh` (Lane E base +
own prefix `tat2-lanef-prefix`, owner-playing hard stop, FName hook,
screenshot-only stops, and Lane F `HOLD_EVENTS`/`LOOK_EVENTS` locomotion).
Rendered Xvfb `:98` 1280×720 + xdotool; screenshots via ffmpeg x11grab.

Proved input surface (the missing capabilities Lane E named):

- **Mouse-look works**: `xdotool mousemove_relative --sync -- dx dy`
  (the `--` separator is required for negative deltas; without it every
  negative look event failed with `unrecognized option '-150'`).
- **W keydown/up locomotion works** (`xdotool keydown w` … `keyup w`).
- **Interact = `f`** (Den prompts are KBM-mapped here: `[F] ENTER MATCH`,
  `[F] Prepare for Mission`, `[F] READY`).
- **Confirm = `space`** (`[SPACE] PREPARE FOR MISSION` on the modal;
  `[SPACE] CONTINUE` on the briefing). `Return` does **not** confirm.
  Mouse click on the modal button also confirmed in F7.
- **Console remains dead in Shipping** (Lane E result stands: `grave` +
  typed `open …` inert; `-ExecCmds` and positional map args never loaded a
  world). The menu flow, not the console, is the entry path.

### Ladder (frame evidence under `/tmp/opencode/huntF/`)

| Step | Run | Evidence |
|---|---|---|
| Menu idle → PLAY click (920,465) → Den | F1 | `shot_s30.png` menu; `shot_s75.png` Den attic, `Johnny Cipher` HUD. GU 64,109→72,243 |
| Blind locomotion (big turns) wedges into walls | F2/F3 | F2 look events failed pre-`--` fix (game died ~+220); F3 turned to S/SE/E walls, compass rotating, no prompt. GU stayed Den 72,290 |
| Guided walk reaches CityMap tabletop | F4 | `shot_s115.png`: KILCAIRN parchment, both node buildings, lamp |
| Standing at table, crosshair above nodes: no prompt | F5 | `shot_s115/s150.png`: table edge + nodes visible, no `[F]` prompt; `f` presses inert |
| Pitch down onto near node → prompt + modal | F6 | `shot_s130.png`: `ELWAY MANOR / [F] ENTER MATCH`; `shot_s145.png`: `Join Mission with these settings? Difficulty: Novice Mode: Solo [SPACE] PREPARE FOR MISSION [ESC] CANCEL` |
| Confirm → MissionLobby (Guildhall) | F7 | `shot_s160.png`: `MISSION PREPARATION / CONSTABLES' GUILDHALL / Cleanout Heist, Time Limit: 55 minutes / Contract Inactive`; `f READY / ESC BACK`. Space presses there did nothing (READY is `f`) |
| READY timing miss (still in Den) | F8 | Den census unchanged 72,368/7,064 at s185+s240 |
| READY → travel → briefing → mission climb | **F9** | `shot_s165.png`: `ELWAY MANOR / Cleanout Heist, Time Limit: 75 minutes / Contract: In the Eye of the Beholder`; `shot_s195.png`: briefing letter `[SPACE] CONTINUE`; `shot_s205.png`: Elway climb, `Contract: Steal Elway Papers`, `Mission: Steal 4,000 in loot value (0/4,000)`, hotbar `[1][2][4]` |

F9 counts (the ticking-residency criterion): `numobj=128103` at the s205
census (vs 72,290 Den ceiling), 12 s poll `rows=2775` with
`run Counter {None:1350, 4:875, 0:550}` — **550 ticking rows** (StateTreeAI
`run=0`, ` changes 15→18…`, `frames=2`; turret/sight/hearing classes
instantiated), i.e. frame counters advancing across the poll, ≥10 s after
the s205 census snapshot started. The earlier Den polls were 288–297 rows,
all `run=4 Unset`.

### Failure enumeration (what did not work, with evidence)

- Positional map arg / `-ExecCmds=open …` (Lane B/E): never leaves idle
  (`numobj=64017`, 8 STC, `run=4`). Args accepted, world never loads.
- Console `grave` + typed `open …` + Return (Lane E): zero effect in
  Shipping. Retried implicitly: no console surface synthesised in F-runs.
- `Return` on the confirm modal: inert (F5/F6 pressed `f`/`Return`
  repeatedly against the open modal; `shot_s210/s240` identical modal).
  Correct key is `space` (F6 modal caption; F7 click also worked).
- `space` in the MissionLobby: inert (`[F] READY` caption). Correct key
  is `f` (F9).
- Pitch: standing at the table with crosshair on the wall/eave shows **no
  prompt** (F5) — the prompt requires aiming down at a node within range.
  This was Lane E's missing capability: locomotion + aim + correct keys,
  not auth/save state. No Pragma/Steam gate blocked the solo flow: the
  lobby loaded, READY counted down, and travel allocated a mission
  instance offline under the copied prefix.

### One-command rerun (full ladder, ~300 s)

```bash
LABEL=F9 MAP_LABEL=lobby-ready GAME_ARGS="-nosound -log" SECONDS=300 \
SNAP_TIMES="205,255" SHOT_TIMES="130,150,165,180,195,210,230,255,272" \
CLICK_EVENTS="55::920,465" \
LOOK_EVENTS="80::150,10|100::150,10|117::120,15|126::60,120|138::20,80" \
HOLD_EVENTS="88::w:3|108::w:3" \
KEY_EVENTS="132:f,138:space,175:f,205:space,235:f,250:Return" \
FIND_NAMES="DT_HearingStimProperties" \
bash tools/re/offline_dump/laneF/drive_mission_f.sh
```

Note: ladder timing assumes the settle clicks land on the same frames as
F9; F8 shows a ±1-stop aim miss is possible (re-running the F6 look chain
recovers). Chapter-select note: which node is gazed determines the lobby —
F9 aimed at the Elway (near) node; aiming at the far node should yield
Constables' Guildhall (F7, 55 min, Contract Inactive).

## Coordination & cleanup

- Pre-flight: no other-lane tree alive at lane start (pgrep clean);
  driver wait-polls other lane prefixes ≤600 s and hard-stops with
  `BLOCKED-BY-OWNER-PLAYING` (exit 5) if a real-Steam-install tree is
  mapped — never triggered.
- Own prefix `tat2-lanef-prefix` only; copied install `~/tat2-ref-build`
  only; real Steam install never launched against. Owner exe hash +
  appmanifest + compatdata reg mtimes compared before/after every run:
  `owner state unchanged (excl. Steam LastPlayed drift, known-benign
  per Lane C)` on F1–F9.
- Every run printed `leftover_game_procs: 0` (F1 EXE_PID=42813, F2 65864,
  F3 81040, F4 96247, F5 112830, F6 130662, F7 141964, F8 147553, F9
  153300). Final pgrep: no TAT procs.
