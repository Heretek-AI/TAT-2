# _fresh_final_evidence12 — Depth-1 Final-Evidence Lead #11 (engine-module tick anchoring + BP/UMG graph extraction)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence12.md`.
Scratch only under `/tmp` (`st12/`, `tat2_re_tools/ghidra_door/`, `tat2_re_tools/TatDump/` outputs redirected to `/tmp/st12/`).
**ONE** `-noanalysis -readOnly` Ghidra invocation spent this pass (heap cap 8G; cmdline/wall/exit recorded verbatim below).
No `make`, no Godot, no gates. No absolute home paths in repo prose (Steam exe cited as
`TAT/Binaries/Win64/TAT-Win64-Shipping.exe`; `/tmp` RE-tool paths allowed).
StateTree component anchor carried in from the brief (FUN_144f51e40 stub, size 0x180, ctor
FUN_144f6cc60 helper, slot0 dtor FUN_144f5f660, 85-slot table exhausted, jumptables = vtable
indirects) — re-verified against `docs/re_validation/_fresh_final_evidence6.md` / `_fresh_final_evidence10.md`
this pass; NOT re-run.

**Per-ticket verdicts:** TASK 1 (engine tick) **TERMINAL-tick** — engine `UStateTreeComponent`
registrar + execs anchored and decompiled (8/8); **no tick/evaluate body FOUND** in the anchored
set (the component delegates ticking to `UBrainComponent`/`FStateTreeExecutionContext`, whose
bodies are not statically enumerable from kept data — same terminal class as evidence6/7/8/9/10,
now with the engine-module registration chain pinned). TASK 2 (BP/UMG graphs) **RESOLVED for all
6 dumped assets** — Kismet `ScriptBytecode` EXISTS in cooked BP/UMG assets and TatDump recovers it
with read-script-data (prior material-stub result does not generalize); ST data-asset graphs are
**TERMINAL per asset** (compensated data, no bytecode — by construction). TASK 3 (runtime legs)
**TERMINAL-runtime** per ticket (no Godot execution attempted; read-only brief stands).

Brief correction recorded: TASK 1's premise that "strings_all.txt" holds
`UStateTreeComponent`/`UStateTreeTaskBlueprintBase` symbols is **false as stated** — the ASCII
`strings_all.txt` corpus contains **0** hits for `StateTreeComponent` (the class names exist only as
UTF-16LE narrow strings in `.rdata`; verified `ascii UStateTreeComponent in exe: 0`,
`wide UStateTreeComponent in exe: 2`). The anchors below were recovered by wide-string scan +
qword-pointer descriptor walk + RIP-relative `lea` xref scan instead. TASK 2's premise that
"TatDump produced bytecode.txt stubs for materials" is **true only for materials** (`UMaterial`
exports carry no `UStruct`/`UFunction`, so the dump loop emits a 2-line stub;
`docs/re_validation/04_world_lighting.md` 04-50): every `UBlueprintGeneratedClass`/`UWidgetBlueprintGeneratedClass`
asset dumped this pass carries full `ScriptBytecode` in both the `.json` (`ScriptBytecode` key,
resolved property/function names, statement indices) and the `.bytecode.txt` (recursive
`EX_*` tree) outputs.

---

## TASK 1 — Engine-module tick anchoring: TERMINAL-tick (registrar + execs anchored; no tick body in the static set)

### (a) Offline candidate derivation (done first, per brief; all `/tmp`-only, zero Ghidra before the single invocation)

Corpus facts (live this pass):

- `strings_all.txt` (1,991,856 lines; first column = file offset hex): `StateTreeModule` 3 hits
  (incl. `/Script/StateTreeModule` @ fileoff `0x7fa5070` → VA `0x147fa5c70`, and source path
  `C:\jenkins\tat-release\Engine\Plugins\Runtime\StateTree\Source\StateTreeModule\Public\IStateTreeSchemaProvider.h`
  → VA `0x147fb70d0`); `EStateTreeUpdatePhase::TickStateTree` 1 hit (@ `0x7f9ede0` → VA `0x147f9f9e0`);
  `UStateTreeComponent` **0**, `FStateTreeExecutionContext` **0**, `EvaluateStateTree` **0**,
  `StateTreeComponent` **0** (ASCII corpus).
- Wide (UTF-16LE) scan of `TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (section map re-derived:
  `.text` VA `0x140001000` raw `0x600`, `.rdata` VA `0x146fa2000` raw `0x6fa1400`,
  `.data` VA `0x149172000` raw `0x9171400`): class-name strings at VA `UStateTreeComponent`
  `0x147fb6278`, `UStateTreeComponentSchema` `0x147fb6538`, `UStateTreeAIComponent` `0x147fb54f0`,
  `UStateTreeAIComponentSchema` `0x147fb5a28`, `UStateTreeTaskBlueprintBase` `0x147fa2480`,
  `UStateTreeConditionBlueprintBase` `0x147fa0cc0`, `UStateTreeEvaluatorBlueprintBase` `0x147fa3a50`.
  **Zero** `lea`-xref hits from `.text` to any of the seven (the registrar pattern loads the name
  via the descriptor struct, not a direct `lea` — cf. evidence9's one-hop `::Tick` wrapper which
  *does* `lea`; the engine registrars below were located by qword-pointer walk instead).
- Qword-pointer walk: each wide class-name VA has exactly **one** qword-pointer slot in `.rdata`
  (the class descriptor): `UStateTreeComponent` nameptr @ `0x147fb6520` (neighbors `0x144c3fb80`,
  `0x144c3f9f0`, guard `0x149673058`); `UStateTreeAIComponent` nameptr @ `0x147fb5590`
  (neighbors `0x144c3fb50`, `0x144c3faa0`, guard `0x149672fb0`); `UStateTreeTaskBlueprintBase`
  nameptr @ `0x147fa30e0` (neighbors `0x144c1b190`, `0x144c1ad40`, guard `0x1496721e8`);
  `UStateTreeConditionBlueprintBase` nameptr @ `0x147fa1708`; `UStateTreeEvaluatorBlueprintBase`
  nameptr @ `0x147fa42a0`.
- Exec-descriptor walk: `GetStateTreeRunStatus` / `SendStateTreeEvent` / `SetStartLogicAutomatically`
  name strings (`0x147fb6170` / `0x147fb61d8` / `0x147fb6258`) each have two
  `(name,[fnptr])` descriptor slots — in `.rdata` (schema-vtable region, fn `0x144c402b0` /
  `0x144c402e0` / `0x1442e91f0`) and at `0x147fb86e0` / `0x147fb86f0` / `0x147fb8700`
  (fn `0x144c44d30` / `0x144c44d80` / `0x144c44e90`) — plus one `.data` FFunction record each
  (`0x14928f870` / `0x14928f8b0` / `0x14928f8f0`, shared accessor `0x144c3fb80`).
- CXX ground truth: `tools/ue4ss/output/CXXHeaderDump/GameplayStateTreeModule.hpp:92-104`
  (`UStateTreeComponent : UBrainComponent`, size `0x178`, `StateTreeRef` @ `0x0120`,
  `InstanceData` @ `0x0160`, only `SetStartLogicAutomatically`/`SendStateTreeEvent`/
  `GetStateTreeRunStatus` declared — **no `Tick`/`Evaluate` method declared**);
  `tools/ue4ss/output/CXXHeaderDump/StateTreeModule.hpp:441-470` (`FStateTreeExecutionFrame` /
  `FStateTreeExecutionState`: `CurrentPhase` @ `0x0027`, `LastTickStatus` @ `0x0024`);
  `tools/ue4ss/output/CXXHeaderDump/StateTreeModule_enums.hpp:287-306`
  (`EStateTreeUpdatePhase`: `TickStateTree=5` … `EStateTreeUpdatePhase_MAX=17`);
  `tools/ue4ss/output/CXXHeaderDump/StateTreeModule.hpp:983-997`
  (`UStateTreeTaskBlueprintBase::ReceiveTick(const float)` + `ReceiveLatentTick` — BP-side tick).
- RIP-relative `lea` scan over all 563 ASCII `StateTree` corpus targets: **15** targets have
  xrefs, all classified non-tick offline — 1 source-path xref (`0x144c4363c` inside
  `FUN_144c43620`, the `IStateTreeSchemaProvider::GetSchema()` pure-virtual stub: calls
  `FUN_1410b0fb0("…IStateTreeSchemaProvider.h", 0x1e, L"Pure virtual not implemented (%s)",
  L"IStateTreeSchemaProvider::GetSchema()")`, zeroes the out-param — a stub, not a tick),
  13 `StateTreeEvent.*` gameplay-tag getters (`0x140f0b*` cluster, tag-string `lea` + resolver
  calls — event-tag construction, not tick), 1 `FStateTreeCameraDirectorEvaluator` descriptor
  (`0x140f53110` — a camera evaluator, not the component tick).
- `.pdata` function sizes (510k-entry `.pdata` walk, offline): all eight Ghidra targets below
  have `entry == target` (real function starts, not mid-body).

### (b) The single Ghidra invocation (budget ≤8; spent 8/8, all OK)

Anchored set decompiled (verbatim bodies in `/tmp/tat2_re_tools/ghidra_door/logs/finalevidence12_inv1.txt`,
246 lines). None is a tick/evaluate body:

| # | Address (size) | Role (offline derivation) | Body this pass | Tick? |
|---|---|---|---|---|
| 1 | `FUN_144c3f9f0` (174 B) | `UStateTreeComponent` class registrar (guard `0x149673058`, nameptr `0x147fb6520`) | Lazy `FUN_1412243b0(L"/Script/GameplayStateTreeModule", L"StateTreeComponent", &DAT_149673058, FUN_144c44620, 0x178, 8, 0x10000004, 0, L"Engine", &LAB_144c417a0, …, apcStackX_8, thunk_FUN_14463a410, FUN_141199490)`; returns the descriptor. Class size `0x178` matches CXX. | No — registration only |
| 2 | `FUN_144c44d30` (69 B) | `GetStateTreeRunStatus` exec | `lVar1 = FUN_14107b490(param_1 + 0x160)`; if `!= -0x10` return `*(lVar1+0x35)` else `1` (Unset). Reads `InstanceData` (`+0x160`) → execution-state run-status byte. | No — status getter |
| 3 | `FUN_144c44d80` (265 B) | `SendStateTreeEvent` exec | Unpacks the event struct, gates on `*(param_1+0x170)&1` + `*(param_1+0x120)!=0`, calls `FUN_144c2e130(uVar2, param_1, …)` (enqueue onto `InstanceData`). | No — event enqueue |
| 4 | `FUN_144c1ad40` (174 B) | `UStateTreeTaskBlueprintBase` registrar (guard `0x1496721e8`) | Same lazy-registrar shape; module `L"/Script/StateTreeModule"`, size `0x58`, … `FUN_144c1a7f0`. The `ReceiveTick`/`ReceiveLatentTick` natives dispatch into BP bytecode (per-tick semantics = BP graph, TASK 2 class), not a native evaluate loop here. | No — registration only |
| 5 | `FUN_144c402b0` (47 B) | `GetStateTreeRunStatus` FField lazy getter | `if (_DAT_1496730f8 == 0) FUN_1413508e0(&DAT_1496730f8, &PTR_FUN_14928f8a0); return _DAT_1496730f8;` | No |
| 6 | `FUN_144c402e0` (47 B) | `SendStateTreeEvent` FField lazy getter | Twin of #5 (guard `0x149673100`, descriptor `0x14928f8e0`). | No |
| 7 | `FUN_144c43620` (56 B) | `IStateTreeSchemaProvider::GetSchema()` pure-virtual stub (sole source-path xref) | `FUN_1410b0fb0("…IStateTreeSchemaProvider.h", 0x1e, L"Pure virtual not implemented (%s)", L"IStateTreeSchemaProvider::GetSchema()"); *param_2 = 0;` | No — stub |
| 8 | `FUN_144c3faa0` (174 B) | `UStateTreeAIComponent` registrar (control) | Same registrar shape (guard `0x149672fb0`, base `FUN_144c3f9f0`); xref `from 144f51e7b/144f51e82` ties it to the game-side registration stub `FUN_144f51e40` (brief anchor) — the engine↔game registration hand-off, still no tick body. | No — registration only |

Control classification (offline, not decompiled — already classified evidence3/5/7):
the three guarded dispatchers `FUN_144639ca0` / `FUN_144c43320` / `FUN_144c432a0` are
vtable-slot `+0x10`/`+0x18`/`+0x20` indirect calls via `FUN_141376980` (handle resolver) —
**zero static targets**; `FUN_141352640` is object-init + lock-spin (evidence6). The
component's per-frame tick therefore resolves at runtime through
`UBrainComponent::TickComponent` → `FStateTreeExecutionContext` over
`FStateTreeExecutionState` (`CurrentPhase`/`LastTickStatus`), whose bodies have **no**
statically enumerable address from kept data (no named string, no descriptor slot, no
`lea` xref — exhaustively searched above). The phase enum (`TickStateTree=5`, 17 phases)
is the only static witness of the engine tick machine's shape.

**TASK 1 verdict: TERMINAL-tick.** Tick body **not FOUND**; candidate table complete:
registrars ×3 (component / AI component / task-BP-base) + execs ×2 + lazy getters ×2 +
schema stub ×1 decompiled (8/8 OK), dispatchers ×3 + resolver classified non-tick offline,
85-slot game table exhausted (evidence6/10, re-verified). **F08-18 / F08-25 tick legs remain
TERMINAL-STILL_UNVERIFIED** (unchanged verdict, now including the engine-module registration
chain). StateTree stays shadow-only (`PORT_DECISION` #442). Do not re-run slot decompilation,
registrar decompilation, or string-xref hunts on these sites; further progress requires
runtime vtable tracing (live instrumentation), not another static pass.

---

## TASK 2 — BP/UMG graph extraction: RESOLVED ×6 (bytecode exists; TatDump recovers it) + ST-asset TERMINALs

### (a) Method + dump facts (complete)

Tool: `/usr/bin/dotnet /tmp/tat2_re_tools/TatDump/bin/Release/net10.0/TatDump.dll` (CUE4Parse,
`provider.ReadScriptData = true`, `Program.cs:20`; `UStruct.ScriptBytecode` walk `:80-82`;
JSON export includes the resolved `ScriptBytecode` key). Mounted **22005 files**; exit 0;
wall 0.65 s; max-rss 149,916 KB. Outputs in `/tmp/st12/bp_out/` (JSON + `.bytecode.txt` per asset).

| Asset (package path) | Exports | `.bytecode.txt` | `ScriptBytecode` in JSON | Verdict |
|---|---|---|---|---|
| `TAT/Content/UI/SessionSelect/BPUI_ServerListPanel` | 103 | 46,722 B / 714 `EX_` lines | 20 hits | **RESOLVED** |
| `TAT/Content/UI/SessionSelect/BPUI_SessionSearch` | 24 | 27,676 B / 468 `EX_` lines | — | **RESOLVED** |
| `TAT/Content/Art/Environment/Props/Musical/Phonograph/BP_Phonograph` | 37 | 36,641 B / 652 `EX_` lines | 10 hits | **RESOLVED** |
| `TAT/Content/Art/Environment/Lights/Table/BP_CandelabraTableA` | 36 | 36,465 B / 654 `EX_` lines | — | **RESOLVED** |
| `TAT/Content/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm` | 72 | 117,779 B / 2,068 `EX_` lines | — | **RESOLVED** |
| `TAT/Content/Gameplay/Traps/Turrets/BP_SecurityTurret` | 123 | 164,664 B / 2,830 `EX_` lines | — | **RESOLVED** |
| `TAT/Content/AI/StateTrees/ST_Guard` (control) | 37 | 2,615 B stub, **0** `ScriptBytecode` | 0 hits | **TERMINAL** (data asset) |

Export counts match the `extracted/json/` object counts exactly (103/24/37/36/72/123) — the dumps
are the same cooked packages the extracted JSON was built from, plus the bytecode the extracted
producer dropped (its `Function` exports carry only `ChildProperties`/`FunctionFlags`, no
`ScriptBytecode` key — verified on `ReportAiNoise`/`BeginSearch` live).

### (b) Graph citations recovered (per open leg)

- **02-08 / SessionSelect graph** (`docs/re_validation/_fresh_02_ui_hud.md` 02-08, MISSING_IN_PORT
  consumer): `BPUI_ServerListPanel` EventGraph (`ExecuteUbergraph`, 66 exprs) — `BeginSearch`
  (@143) → `SessionSearch:BeginSessionSearch`; status branches call `SetStatusText` with
  `ST_ListenServers` keys `NoSessionsFound` (@485), `SearchFailed` (@598), `Searching` (@806);
  `Refresh` (@133) / `ApplyQuerySettings` (@692) / `CloseAdvancedSettings` (@1095) wired.
  `BPUI_SessionSearch` EventGraph (35 exprs): `TATFindSessionsCallbackProxy:FindSessions` +
  `IsValid` + `Activate` (@`ExecuteUbergraph`, tail); `ConstructSessionResultRows` (21 exprs)
  loops `Array_Length` → `WidgetBlueprintLibrary:Create` + `SetStructurePropertyByName("TextColor")`
  + `Array_Get` → `SetSearchResultData` → `PanelWidget:AddChild`. The authored search/refresh/
  filter/row-build flow is now graph-pinned at statement-index granularity; the port gap
  (no consumer) is unchanged as a port defect — this leg (graph existence/decodability) closes.
- **03 Den fixtures** (`docs/re_validation/_fresh_03_den.md` §Gramophone/§Candelabra):
  `BP_Phonograph.ReportAiNoise` (4 exprs, complete): `StimSource:K2_GetComponentLocation` →
  `TATAISense_Hearing:ReportNoiseEvent(self, AI.Stim.Hearing.Device.Phonograph, location, self, false)`.
  CDO re-verified live from the TatDump JSON: `AiStimPeriod = 2.0`,
  `TimeToWaitUntilAutomaticallyTurnedOff = 30.0`. The 03-gramophone AiStim leg (emit a
  `NoiseBus` stimulus on the authored tag/period from the `StimSource` anchor) is now
  graph-pinned; magnitude stays DT-owned (`DT_ReactionEvents` Phonograph row 0.0/0 per fresh-06).
  `BP_Phonograph.UpdateState` (22 exprs): `K2_SetTimerDelegate` / `K2_ClearAndInvalidateTimerHandle`
  / `ResetGlobalStimIDForInstigator` / `RandomIntegerInRange(0,15)` → `Array_Get` → `AkComponent:SetSwitch`.
  `BP_CandelabraTableA.UpdateLightLitRuntime` (32 exprs): `UpdateNiagaraVisibility(!lit)` then
  5× `Activate` (lit) / 5× `Deactivate` (unlit) on the flame Niagara components + super call
  `BP_ToggleableLight_Spot_Advanced_C:UpdateLightLitRuntime` + `SetScalarParameterValueOnMaterials("Sub Surface amount", 0.8)`.
  `UpdateEmisColor` (36 exprs): `RandomFloatInRange` flicker over `BreakVector2D`/`MakeVector2D`
  ×5 + super `BP_ToggleableLight_Base_C:UpdateEmisColor` — the fade *mechanism* leg (timeline vs
  instant) remains in the parent `BP_ToggleableLight_Spot.json` timeline (`TimelineLength=1.0`,
  `LightFadeTimelinePlayrate=0.25` — already ticketed in fresh-03 03-11; this dump pins the
  child override's flame-activation shape, which the port's scoped path must mirror).
- **06 devices** (`docs/re_validation/_fresh_06_ai_devices.md` F06-61/F06-92/F06-98 legs):
  `BP_SecurityTurret.ReceiveTick` (4 exprs) is a pure `ExecuteUbergraph` tail-call
  (`@18 → ExecuteUbergraph_BP_SecurityTurret`, `EX_IntConst 4042`) — turret ticking is
  BP-dispatched, head-tracking/lamp logic in `ExecuteUbergraph` (198 exprs: `ReportVisualEvent`
  @1482, `ReportNoiseEvent(AI.Stim.Hearing.SecurityDevice.Alarm.Triggered)` @1916,
  `SetIntensity`/`SetRTPCValue`/`PostAkEvent` fan-out, inhibitor hooks @4121/@4173).
  `UpdateLightColor` lamp grades pinned: `SetLightColor` ×7 branches (incl. the friendly/teal
  `(1.0, 0.74902, 0.12549, 1.0)` tuple) + `SetVectorParameterValue("EmissiveTint"/"Multiply")` —
  the F06-98 Friendly grade exists in bytecode (consumer collapse is a port defect, now decodable).
  `ToggleLight` (20 exprs): `SetVisibility` + `SelectFloat(1.0/0.0)` → `EmissiveStrength` scalar +
  `SelectColor` → `SetLightColor`/`EmissiveTint` — instant-set shape (no tween) for the turret lamp.
  `GetLightFlickerInterval` (11 exprs): constants `0.0/0.1/0.2` — the flicker-interval table is
  bytecode-pinned. `BP_MagicAlarm.ExecuteUbergraph` (110 exprs): `SetLightColor`/`SetVolumetricScattering`/
  `UpdateAlarmStims`/`EmitAlarmStim` dispatch + `Lerp` + `SetCustomPrimitiveDataFloat` +
  inhibitor visibility flips (@2392/@2546) — the eye's visual-state machine is graph-pinned.
- **StateTree BP graphs** (`docs/re_validation/_fresh_06_ai_devices.md` L06-C shadow legs):
  `ST_Guard` (37 exports, 1,066,377 B JSON) is a `UStateTree` **DataAsset** (`class=StateTree`):
  bytecode **absent by construction** (0 `ScriptBytecode` hits, stub `.bytecode.txt`); tree shape
  lives in compensated `States`/`Transitions`/`Nodes` arrays (already consumed by
  `tools/parse_state_tree.py`, fresh-06 F06-04 census 21/459/467). **TERMINAL per asset** for
  bytecode; the StateTree *task* BP graphs (`UStateTreeTaskBlueprintBase` subclasses) are ordinary
  `UBlueprintGeneratedClass` assets and dump like the six above (their `ReceiveTick` natives
  dispatch into that bytecode — TASK 1 #4).

**TASK 2 verdicts:** 02-08 graph leg **RESOLVED** (SessionSelect flow graph-pinned; port
consumer still MISSING_IN_PORT, unchanged); 03 gramophone AiStim graph leg **RESOLVED**
(tag/anchor/period pinned; magnitude DT-owned); 03 candelabra flame-activation leg **RESOLVED**
(5×Activate/Deactivate + scalar 0.8; fade-duration leg stays with parent timeline per 03-11);
F06-61/F06-92/F06-98 bytecode legs **RESOLVED** (ReceiveTick tail-call, lamp grades incl. Friendly,
flicker constants, eye visual-state dispatch all pinned); StateTree asset-bytecode leg
**TERMINAL per asset** (`UStateTree` DataAsset, compensated data — no bytecode exists to dump).

---

## TASK 3 — Runtime legs: TERMINAL-runtime (no attempts; per-ticket reasons)

No Godot execution this pass (read-only brief stands; `make`/gates forbidden). Each runtime leg
below is recorded **TERMINAL-runtime** with its exact unmet precondition — a future authorized
visual/runtime lane owns these, not this pass:

| Ticket | Runtime leg | Exact reason (no attempt made) |
|---|---|---|
| 02-01 (prep scroll collapse @720p/1080p) | Pixel outcome of the collapsed left-card stack | Requires a Godot run at 720p+1080p; brief forbids Godot. Code-evident collapse stands (negative `offset_bottom`); runtime confirmation owed by an authorized capture lane. |
| 02-14 (`Enter` dup first-wins) | UE winner sprite at runtime | Requires reading `UDT` lookup behaviour in a live UMG widget; no dump names the tie-break and no run was permitted. |
| 02-42 (`StashValueChanged` toast) | Toast appearance on stash change | Requires gameplay stimulus + capture; KF083 shows prompt only. No run permitted. |
| 02-57 (primary-picker runtime un-collapse) | Wardrobe picker visibility toggle | Requires UMG runtime; graph bodies now exist (TASK 2) but execution was not permitted. |
| 03 grow mechanism (1.15 vs authored 1.5) | Selected-token scale timeline | Requires GPU capture of the Den map table; scalar 1.5 pinned from CDO (fresh-03), mechanism undecidable statically. No run permitted. |
| 03 desk strength-100 (slot-2 material type) | Runtime material class/energy | Requires runtime capture; dump-invisible. No run permitted. |
| 03-28 (Den start-pick `_0/_1/_2`) | Spawned start + facing | Requires a Den boot probe; dumps carry no `safe_room` field. No run permitted. |
| 03 telescope FOV / exit trigger | Camera FOV + exit semantics | Requires runtime capture; cooked components carry no FOV field. No run permitted. |
| F06-58/F06-139 (hearing decay/falloff) | Native loudness law at runtime | Requires native instrumentation; `FTATHearingEventStimSettings` has no Loudness field (fresh-06). No run permitted. |
| F08-18/F08-25 tick semantics | Live tick phase machine (`CurrentPhase` sequence) | Requires runtime vtable tracing; static side exhausted (TASK 1). No instrumentation permitted. |

---

## Verdict updates + counts

| Ticket | Leg | Verdict this pass |
|---|---|---|
| F08-18 | StateTree tick/trace semantics | **TERMINAL-STILL_UNVERIFIED** (unchanged; engine registrar chain now anchored — `FUN_144c3f9f0`/`FUN_144c44d30`/`FUN_144c44d80` decompiled, 0 tick bodies; tick = runtime `UBrainComponent` dispatch) |
| F08-25 | tick leg per brief (values ticket) | **TERMINAL-STILL_UNVERIFIED** (unchanged) |
| 02-08 | SessionSelect UMG graph decodability | **RESOLVED** (EventGraphs pinned: `BeginSearch→BeginSessionSearch→FindSessions`, status keys `NoSessionsFound`/`SearchFailed`/`Searching`, row-build loop; port consumer gap unchanged) |
| 03 (gramophone) | AiStim emission graph | **RESOLVED** (`ReportNoiseEvent(AI.Stim.Hearing.Device.Phonograph)` from `StimSource` location; `AiStimPeriod=2.0` CDO re-verified; magnitude DT-owned) |
| 03 (candelabra) | Flame-activation graph | **RESOLVED** (`UpdateNiagaraVisibility` + 5×Activate/Deactivate + `"Sub Surface amount"=0.8`; fade duration stays parent-timeline per 03-11) |
| F06-61/F06-92/F06-98 | Turret/eye bytecode legs | **RESOLVED** (ReceiveTick→ExecuteUbergraph tail-call; lamp grades incl. Friendly teal pinned; flicker `0.1/0.2`; eye `SetLightColor`/`Lerp` dispatch pinned) |
| ST assets (21 trees) | Asset bytecode | **TERMINAL** per asset (`UStateTree` DataAsset — compensated `States`/`Transitions`/`Nodes`, 0 bytecode by construction; control `ST_Guard` 37 exports) |
| Runtime legs (10 rows above) | All | **TERMINAL-runtime** (no Godot execution; exact precondition per row) |

**Counts:** RESOLVED this pass: 02-08 graph leg, 03 gramophone graph leg, 03 candelabra
flame leg, F06-61/F06-92/F06-98 bytecode legs. TERMINAL: F08-18/F08-25 tick legs (unchanged
verdicts, engine-chain strengthened), ST-asset bytecode (21 trees, by construction), 10 runtime
legs. Net ticket movement: **+4 legs closed** (02-08 graph, gramophone, candelabra-flame,
F06 bytecode bundle); tick question exhaustion-extended from game module to engine module.

## Invocation + extraction records (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **Ghidra:** exactly ONE invocation this pass. Command (run from `/tmp/tat2_re_tools/ghidra_door`):
  `/usr/bin/time -v -o logs/finalevidence12_time.log env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/finalevidence12_inv1_stdout.log -postScript FinalEvidence12ST.java > logs/finalevidence12_inv1_shell.log 2>&1; echo "EXIT_STATUS:$?"`
  - **Exit status: 0.** Wall clock **0:05.18**, maximum resident **738,452 kbytes** (≪ 8G cap).
  - Script stdout: `FinalEvidence12ST done -> …/logs/finalevidence12_inv1.txt ok=8 fail=0`
    (246 lines; SUMMARY `decompOk=8 decompFail=0 distinct=8 budget=8` — full budget spent, no
    unspent slot; no further anchored candidate exists). Script:
    `/tmp/tat2_re_tools/ghidra_door/scripts/FinalEvidence12ST.java` — direct-address
    decompilation only (`getFunctionAt`/`getFunctionContaining` + `DecompInterface` 180 s timeout;
    **no listing API**). Shared project ONLY: `/tmp/tat2_re_tools/ghidra_door/project/DoorProject.gpr`.
  - Offline pre-work (not the invocation): `strings_all.txt` census (1,991,856 lines),
    wide-string scan, qword-pointer descriptor walk, RIP-`lea` xref scan (563 targets → 15 hits),
    `.pdata` sizes (510k entries), `objdump` slices in `/tmp/st12/`.
- **TatDump (TASK 2):** one dotnet invocation (6 assets, `/tmp/st12/bp_out/`): exit 0, wall 0.65 s,
  max-rss 149,916 KB, `mounted 22005 files`, exports 103/24/37/36/72/123 (== extracted object counts).
  One control invocation (1 asset, `/tmp/st12/st_out/`): `ST_Guard` exports=37, stub output (0 bytecode).
  CUE4Parse `ReadScriptData=true`; `ScriptBytecode` present in `.json` (resolved trees) and
  `.bytecode.txt` (recursive `EX_*` dump) for all six BP assets; absent for the `UStateTree` control.
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence12.md` (this file).
  Scratch (`/tmp` only): `st12/{bp_out/,st_out/,*.bin,s_*.bin,c_*.bin,f_*.bin,srcpath_*.bin,ev_*.bin,st_targets.txt,bp_stdout.log,bp_time.log}`,
  `tat2_re_tools/ghidra_door/{scripts/FinalEvidence12ST.java,logs/finalevidence12_*}`.
  Zero `make`/Godot/gate runs; zero game-code edits.
- **Per-task verdicts:** TASK 1 **TERMINAL-tick** (engine registrar chain anchored; 0 tick bodies
  in the static set; F08-18/F08-25 unchanged). TASK 2 **RESOLVED ×6** (BP/UMG bytecode exists and
  is recovered; ST assets TERMINAL by construction). TASK 3 **TERMINAL-runtime ×10** (no execution
  attempted; exact precondition per row).
