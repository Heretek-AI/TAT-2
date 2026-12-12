# REAP-CHEAP RE dossier — TATVersionV2 / TATEnvironmentConfig / OSEMetrics / OSEScheduler / SignificanceManager

Date: 2026-12-12 · Role: read-only RE subagent, REAP-CHEAP team · No code edited. This file is the only write.
Evidence lives in the main checkout (gitignored `extracted/` + CXX dumps);
citations below are repo-relative (`extracted/...`, `tools/ue4ss/output/CXXHeaderDump/...`) unless marked worktree/main-checkout absolute for the hunt log. Worktree = this team's `TAT-2-w2-reap-cheap` worktree.

Method note: headers were read directly (not copied from `docs/PLUGIN_AUDIT.md`). Audit rows re-verified: `OSEMetrics` (`docs/PLUGIN_AUDIT.md:464-470`), `OSEScheduler` (`:472-478`), `SignificanceManager` (`:537-543`), `TATEnvironmentConfig` (`:589-596`), `TATVersionV2` (`:610-617`). Where the audit was incomplete/inaccurate against live evidence, this dossier says so (see (b) DefaultEnvironment, (e) thresholds file:line, (a) BuildInfo widget + Conv_StringToText).

Unknowns stay `STILL_UNVERIFIED` with the exact hunt. Proven values are quoted verbatim with citation.

---

## (a) TATVersionV2 — getters PROVEN, build values UNPROVEN; ProjectVersion is a different system

### Class surface (CXX dump)

`tools/ue4ss/output/CXXHeaderDump/TATVersionV2.hpp:4-15` (17 lines total):

```cpp
class UTATVersionV2 : public UObject
{
    void GetBuildVersionString();       // :7
    void GetBuildVersionMinor();        // :8
    void GetBuildVersionMajor();        // :9
    void GetBuildNumber();              // :10
    void GetBuildDate();                // :11
    void GetBuildChangelistNumber();    // :12
    void GetBuildBranchDescriptor();    // :13
    void GetBuildBranch();              // :14
}; // Size: 0x28
```

8 getters. The dump gives **no return types, no parameters, no fields** — signatures above are exactly as dumped (`void` placeholders from the UE4SS dumper). Return types are **STILL_UNVERIFIED** from this dump alone; the one call site (below) proves only that `GetBuildVersionString` returns an `FString` (`StrProperty`, `CallFunc_GetBuildVersionString_ReturnValue`, ElementSize 16) feeding `Conv_StringToText`.

The same 8-getter surface exists as `UTATVersionV1` in the TAT module dump:
`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:14110-14121` — identical method list, also `Size: 0x28`, no fields. `grep -rn UTATVersion CXXHeaderDump/*.hpp` returns exactly these two hits (V1 + V2). Which class the Blueprint actually calls is **not** resolved by the JSON temp-var name alone (see call site); both classes expose `GetBuildVersionString`.

### Management-screen call site — what is displayed

File: `extracted/json/UI/Management/BPUI_ManagementScreen.json` (60 top-level objects; verified by python `json.load`).

- Widget: entry `[5] BuildInfo`, `Type: CommonTextBlock`, `Class: UScriptClass'CommonTextBlock'`, bound via `bIsVariable: true` on the CDO class `[56] BPUI_ManagementScreen_C.ChildProperties.BuildInfo` (`ObjectProperty`, `Class'CommonTextBlock'`, `/Script/CommonUI`). Authored default text is the placeholder `"{BuildInfo}"` (`CultureInvariantString`), grey (`Hex 969696`), `CF_FacultyGlyphic Regular`, shadow `(1,2)`. Siblings in the same `HorizontalBox_0`: `SessionInfoText` (`{SessionInfo}`, slot 0), `DifficultyText` (`{Difficulty}`, slot 1), `SeedText` (`{Seed}`, slot 3); `BuildInfo` is slot 2. So the footer row shows SessionInfo | Difficulty | BuildInfo | Seed.
- Ubergraph temps, entry `[13] ExecuteUbergraph_BPUI_ManagementScreen.ChildProperties` (raw line 452 in the file):
  - `CallFunc_GetBuildVersionString_ReturnValue` — `StrProperty`, ElementSize 16 (the **only** occurrence of `BuildVersion` / `GetBuild` in the file: `grep -c` = 1 each; `BuildInfo` occurs 4× as widget/variable name).
  - `CallFunc_Conv_StringToText_ReturnValue` — `TextProperty`, ElementSize 16 (conversion of the version string to text, immediately downstream).
  - Neighbour temps in the same function: `CallFunc_GetSessionInfo_ReturnValue` (Text), `CallFunc_GetDifficultyText_DifficultyText`, `CallFunc_GetSeedText_SeedText`, cast `K2Node_DynamicCast_AsTATPlayer_Controller` → `Class'TATPlayerController'` (`/Script/TAT`).
- The JSON dump contains **no Blueprint bytecode / node graph** for the ubergraph (only `Function` metadata + `ChildProperties` temp vars; entry `[40] CompiledData` is the `PanelSwitch` MovieScene animation, unrelated). Therefore the exact node wiring (which object the getter is called on, V1 vs V2 class, any prefix/format string concatenated) is **STILL_UNVERIFIED** from this dump. What is proven: the Management screen's BuildInfo text block is populated at runtime from `GetBuildVersionString()` → `Conv_StringToText` → `BuildInfo` widget. No other getter (`Major/Minor/Number/Date/Changelist/Branch/Descriptor`) appears anywhere in `extracted/json/**` (`grep -rn GetBuildVersionMajor|...|GetBuildBranch` = 0 hits; only `GetBuildVersionString` in this one file).

### Build-values hunt — all UNPROVEN

| Hunt | Scope | Result |
|---|---|---|
| `grep -rn ProjectVersion\|BuildVersion\|Changelist\|Branch\|BuildNumber extracted/raw/TAT/Config/` | all 33 ini (8 `Default*.ini` + `Windows/WindowsEngine.ini` + 24 env overlays) | Only UE `ProjectVersion` (below) + false positives: `DefaultGame.ini:15 GameClientVersion="AppBuildVersion"` (Pragma placeholder literal, not a value), `DefaultEngine.ini:496 s.SkipChangelistCompatibilityVersionCheck=True`, `:513 ...MaxNumRandomBranches=0`. No UTATVersionV2 build numbers/dates/branches/changelists anywhere. |
| `grep -rn ProjectVersion extracted/json/` | all JSON | 0 hits (exit-clean, no output). |
| `grep -rn -i changelist\|buildbranch\|builddate extracted/json/` | all JSON | 2 files only via substring `ChangeListeners` noise (`GA_HoldThrowable.json`); no build metadata. |
| `grep -rln UTATVersionV extracted/json/` | all JSON | 0 files. |
| uproject | `extracted/raw/TAT/TAT.uproject` | `FileVersion: 3` only; plugin names `OSEVersion` (disabled, :455) — no build values. |

Per-getter verdict: `GetBuildVersionString/Major/Minor/Number/Date/ChangelistNumber/Branch/BranchDescriptor` — **value UNPROVEN** (hunt log above; the values are baked by the plugin at build/cook time, e.g. from VCS, and are not present in any extracted ini/json). Return types STILL_UNVERIFIED except `GetBuildVersionString → FString` (call-site temp type, above).

### UE GeneralProjectSettings.ProjectVersion — PROVEN, but a *different* value (do not conflate)

- `extracted/raw/TAT/Config/DefaultGame.ini:17-20`: `[/Script/EngineSettings.GeneralProjectSettings]` → `ProjectVersion=0.0.0.1` (also `ProjectID=DC12706F49A57C9537045786F4D0EF71`, `ProjectName=Thick As Thieves`, `CompanyName=OtherSide Entertainment`).
- Port already carries it: `game/data/generated/project_settings.json` (main checkout) → `/general/project_version = '0.0.0.1'`, `/general/raw/ProjectVersion = '0.0.0.1'`, `project_id`, `project_name`. Producer: `tools/parse_project_ini.py:935-939` (`_general()` reads `ProjectVersion` → `project_version`; constant at :109).
- **This is NOT a UTATVersionV2 value.** `0.0.0.1` is the UE authored project version. Whether `GetBuildVersionString()` returns it, derives from it, or returns an independent build string (e.g. `major.minor.number-changelist`) is **STILL_UNVERIFIED** — no shipped evidence links them. Programmer must not present `0.0.0.1` as the Management-screen BuildInfo string without new evidence (native decompile of the V2 getter bodies).

### Port surface note

`game/src` has 0 `BuildVersion` hits (audit `docs/PLUGIN_AUDIT.md:614-615` re-confirmed by worktree grep this hunt); `save_system.gd:13 SAVE_SCHEMA_VERSION := 8` is a port schema constant, unrelated. The management/pause seam in the port is `game/src/ui/hud.gd` (pause panel; `## Steam: BPUI_StartMenuOptions` at :3668, management-panel comments :7004/:7015) — **outside** the programmer's 3-file scope (see wiring table).

---

## (b) TATEnvironmentConfig — 12 env dirs inventoried; selected env UNPROVEN (defaults say `Dev`, overlays disagree)

### Inventory (12 dirs × 2 files = 24 overlays)

Each dir under `extracted/raw/TAT/Config/Environment/<Name>/` contains exactly `<Name>Engine.ini` + `<Name>Game.ini`:

`Dev`, `Main1013390`, `Main3341000`, `PragmaDevelop`, `PragmaLocal`, `PragmaRelease`, `PragmaSimulation`, `PragmaStaging`, `PragmaTest`, `Prod`, `Release1013390`, `Release3341000`.

Every `*Engine.ini` is the same `[GameAnalytics-DEV]` block (`WindowsGameKey`/`WindowsSecretKey` — values deliberately **not reproduced** here; they are third-party GA keys, identical in all 12) plus, in 9 of 12, an empty `[ConsoleVariables]` header (absent in `Prod`, `PragmaRelease`, `Release3341000` — those three are 3-line files). Every `*Game.ini` sets only `[/Script/PragmaSDK.PragmaSdkConfig] BackendAddress`, except `Prod/ProdGame.ini` which adds `[EnvironmentConfig] ShowEnvironment=False` (full file: 5 lines).

### Per-env differing values (Game.ini BackendAddress — the ONLY gameplay-relevant per-env key)

| Env dir | BackendAddress | Extra |
|---|---|---|
| Dev | `https://game.test.tat.otherside.pragmaengine.com:443` | — |
| Main1013390 | `https://game.test...:443` (same as Dev) | — |
| Main3341000 | `https://game.test...:443` (same as Dev) | — |
| PragmaDevelop | `https://game.develop.tat.otherside.pragmaengine.com:443` | — |
| PragmaLocal | `http://127.0.0.1:10000` | — |
| PragmaRelease | `https://game.release.tat.otherside.pragmaengine.com:443` | — |
| PragmaSimulation | `https://game.simulation.tat.otherside.pragmaengine.com:443` | — |
| PragmaStaging | `https://game.staging.tat.otherside.pragmaengine.com:443` | — |
| PragmaTest | `https://game.test.tat.otherside.pragmaengine.com:443` | — |
| Prod | `https://game.release.tat.otherside.pragmaengine.com:443` (same as PragmaRelease) | `[EnvironmentConfig] ShowEnvironment=False` |
| Release1013390 | `https://game.staging.tat.otherside.pragmaengine.com:443` (same as PragmaStaging) | — |
| Release3341000 | `https://game.release.tat.otherside.pragmaengine.com:443` (same as PragmaRelease/Prod) | — |

So there are only **6 distinct BackendAddress values** across 12 dirs (test ×4 dirs, release ×3, staging ×2, develop, simulation, local). GA keys do **not** differ per env (same DEV key in all 12, including Prod) — they must not be claimed as per-env-proven production keys.

### Diff vs shipped Defaults — no overlay is merged into the Defaults

- `BackendAddress`: **absent** from `DefaultGame.ini`/`DefaultEngine.ini`/`Windows/WindowsEngine.ini` (`grep BackendAddress` over Defaults = 0 hits, exit 1). The `[/Script/PragmaSDK.PragmaSdkConfig]` section in `DefaultGame.ini:12-15` has only `DebugWriteCurrentGame`, `DebugCurrentGameInstanceWritePath`, `GameClientVersion="AppBuildVersion"` — no address. So no env's Game.ini overlay is reflected/pre-merged in the Defaults.
- GA keys: `DefaultEngine.ini:388-398` has `[/Script/GameAnalyticsEditor.GameAnalyticsProjectSettings]` with placeholder `WindowsGameKey=100` / `WindowsSecretKey=100` / `WindowsBuild=0.0.0`, plus a bare `[GameAnalytics-DEV] ProviderModuleName=GameAnalytics` (no keys). The real DEV keys exist **only** in the env overlays, not in the Defaults.
- `[ConsoleVariables]`: `DefaultEngine.ini:816ff` carries real cvars (`r.Shadow.Virtual…`, `OSE.Interact.…` etc.); the env overlays' `[ConsoleVariables]` headers are empty — no overlay cvar is merged either.
- `[EnvironmentConfig]`: `DefaultGame.ini:858-859` → `DefaultEnvironment=Dev`. `Prod/ProdGame.ini:4-5` → `[EnvironmentConfig] ShowEnvironment=False`. **No `ShowEnvironment` key in the Defaults** (`grep ShowEnvironment` over Defaults = 0). Section name is the bare `[EnvironmentConfig]`, **not** `[/Script/TATEnvironmentConfig.*]` anywhere (`grep TATEnvironmentConfig` over all of `Config/` = 0 hits; over `TAT.hpp` = 0 hits; no `*Environment*` CXX dump header except `DmgTypeBP_Environmental.hpp`).

### Loader / selection semantics — STILL_UNVERIFIED

- No selection key beyond `DefaultEnvironment=Dev` in `DefaultGame.ini:859`. Searches for `selectedenvironment|currentenvironment|environment=` (`grep -i` over Defaults + Windows) return only that line. No command-line, Pak-list, cook-list, or env-var hint found in any ini.
- `extracted/json/**`: `find -iname '*EnvironmentConfig*'` = 0; `grep -rln DefaultEnvironment|ShowEnvironment` = 0 files. No env-config asset in extracted JSON.
- Plugin facts (audit `docs/PLUGIN_AUDIT.md:589-596`, re-confirmed): `TATEnvironmentConfig` is a project Runtime module (`EarliestPossible`), no CXX header in dump. Loader semantics (how/when the overlay is chosen and applied on top of Defaults — presumably the plugin swaps/merges these files at startup based on `[EnvironmentConfig]`) are **not in any extracted artifact**.

**Verdict: selected environment STILL_UNVERIFIED.** `DefaultEnvironment=Dev` is the shipped default *if no selector overrides it*, but the shipped (Steam/Prod) build's effective selection is unproven — `Prod` (release backend + `ShowEnvironment=False`) is the plausible candidate for a shipped build, yet nothing in the extracted data proves the loader picked it. What would prove it: native decompile of the `TATEnvironmentConfig` module (loader + selector), or runtime Pak/file-list evidence showing which overlay was staged. Programmer must not claim Dev, Prod, or any BackendAddress as "the shipped environment".

---

## (c) OSEMetrics — subsystem exists and parses `-MetricsPort=`/`-MetricsFileOutput=`, but shipped enablement UNPROVEN (no ini config at all)

### Class surface

`tools/ue4ss/output/CXXHeaderDump/OSEMetrics.hpp:4-19` (21 lines):

- `UOSEGameSessionMetricsSubsystem : UWorldSubsystem` (`Size: 0x80`, **no methods/fields in dump**).
- `UOSEMetricsSettings : UDeveloperSettings` (`Size: 0x50`), fields with offsets:
  - `bool EnableMetricsServer` (0x0038)
  - `bool EnableFileOutput` (0x0039)
  - `float FileOutputQueryIntervalSeconds` (0x003C)
  - `float FileOutputFlushIntervalSeconds` (0x0040)
  - `bool FileOutputSaveToProfilingDir` (0x0044)
  - `bool EnableHTTPServer` (0x0045)
  - `int32 DefaultPort` (0x0048)
  - `int32 MaxNumPortsToTry` (0x004C)

No default values in the dump (UE4SS dumps layouts, not CDO values). Audit claim "flush intervals" (`docs/PLUGIN_AUDIT.md:464-470`) is confirmed as field existence only.

### Config hunt — nothing shipped

`grep -rn OSEMetrics|OSEGameSessionMetrics|MetricsSettings|EnableHTTPServer|EnableFileOutput|EnableMetricsServer|DefaultPort extracted/raw/TAT/Config/` (all 33 ini, incl. all env overlays + Windows) = **0 hits, exit 1**. There is no `[/Script/OSEMetrics.*]` section and no metrics key in any shipped ini. Therefore no shipped `DefaultPort`/interval/enable value is proven; the C++ CDO defaults are unknown to this hunt (not in any extracted artifact).

### Usage hunt

- `TAT.hpp`: `grep -n OSEMetrics|OSEGameSessionMetrics|EnableHTTPServer|EnableFileOutput|EnableMetrics = 0 hits` (exit 1). No TAT-module consumer class references the subsystem.
- `extracted/json/**`: `grep -rln OSEMetrics|OSEGameSessionMetrics = 0 files`.
- r2wave (native evidence the subsystem is real in the shipped binary), `docs/loop/cycle5/r2wave/agent_065.md`:
  - `:38` — `0x144906460` UClass registration stub `OSEGameSessionMetricsSubsystem` / `/Script/OSEMetrics`, size `0x80` (string: high / family: medium-high).
  - `:39` — `0x14490a530` (9358 B) NetDriver/session-metrics stat exporter: lea keys `MapName; MapLoadInProgress; MapLoads; PlayerId; RemoteAddr; ConnectTime; Channels.Num; StatPeriod; StatUpdateTime; In/OutPacketsLossPercentage; AvgLag; In/OutBytes; In/OutTotalBytes; In/OutPackets; …; NetDriver.ClientConnections` (string/behavior high, symbol low).
  - `:40` — `0x1449101b0` (295 B) metrics command-line/config parser: lea `"-MetricsPort="` / `"-MetricsFileOutput="` (string high, name low).
  - `:10` notes `OSEGameSessionMetricsSubsystem` ×0 in `TAT.hpp` grep (consistent), `:12/:58/:62` place the registration in the OSE* stub blocks.
- No other r2 INDEX/LEDGER entry names OSEMetrics (`grep` over `INDEX.md`/`LEDGER.md` = 0).

**Verdict: shipped emission UNPROVEN.** Proven: the subsystem + settings class ship; a command-line parser accepts `-MetricsPort=` / `-MetricsFileOutput=`; a stat exporter enumerates NetDriver session stats. **Not proven**: that the shipped build enabled the HTTP server or file output by default (CDO defaults unknown; no ini overrides them), nor any port/interval values. Command-line presence is an opt-in surface, not proof of default-on. Programmer may **not** wire metrics collection/HTTP/file output as shipped behaviour. (Port currently has no `*metrics*` files; `flight_recorder.gd` is port-only — audit :468-469.)

---

## (d) OSEScheduler — `UseScheduler=true` is authored on knowledge components; scheduler semantics ABSENT beyond dump + registration

### Dump (quoted in full)

`tools/ue4ss/output/CXXHeaderDump/OSEScheduler.hpp:1-12`:

```cpp
#ifndef UE4SS_SDK_OSEScheduler_HPP
#define UE4SS_SDK_OSEScheduler_HPP

struct FOSESchedulerTaskSetTickFunction : public FTickFunction
{
}; // Size: 0x30

class UOSESchedulerWorldSubsystem : public UWorldSubsystem
{
}; // Size: 0x80

#endif
```

12 lines, no fields/methods in either type (audit `docs/PLUGIN_AUDIT.md:472-478` confirmed; its "no API exposed" is accurate for the dump).

### Usage hunt — every hit

- `TAT.hpp`: exactly 1 hit — `TAT.hpp:10439 bool UseScheduler; // 0x00B0 (size: 0x1)` on `class UTATKnowledgeComponent : public UOSEKnowledgeComponent` (class starts :10436ish; neighbours `ValidTouchDirectionDotValue`, `DetectionSettingsAsset`, `CheckPathToLocationFrequencyInSeconds`, …). Owner class line verified: `sed -n 10420,10460p` shows `UTATKnowledgeComponent` immediately above the field.
- `extracted/json/**`: `grep -rln OSEScheduler|UseScheduler` = 2 files, both setting the bool on the knowledge component instance:
  - `extracted/json/AI/Controllers/AIC_Civilian.json:207` — `"UseScheduler": true` on `Knowledge_GEN_VARIABLE` (`BP_TOWKnowledgeComponent_C`, template `/Game/AI/Components/BP_TOWKnowledgeComponent.1`), alongside `DetectionSettingsAsset`.
  - `extracted/json/AI/Controllers/AIC_GuardBase.json:330` — `"UseScheduler": true` on the same component type.
  No other `Scheduler` string in JSON (the two files above are the complete result set).
- All ini (`extracted/raw/TAT/Config/`, 33 files): `grep -rn UseScheduler|OSEScheduler|Scheduler` = 0 hits.
- r2wave `docs/loop/cycle5/r2wave/`: `grep -i scheduler` = agent_056 "frame-begin/end scheduler step (scene frame graph)" (unrelated FScene task graph, `agent_056.md:57`) + agent_070 script-path census: `/Script/OSEScheduler` ×1 and `/Script/TATVersionV2` ×1 (`agent_070.md:10`) — i.e. one leaked registration string in the `0x144ec0…–0x144ed…` block alongside OSEGenericGraph/OSEIndividualKnowledge/etc. No task API, tick-function body, or consumer recovered. `INDEX.md`/`LEDGER.md`: 0 hits for scheduler.

**Verdict: semantics ABSENT (STILL_UNVERIFIED).** Proven only: (1) the subsystem + tick-function struct classes exist in the shipped binary; (2) `UTATKnowledgeComponent.UseScheduler` defaults are authored `true` in the two shipped AI-controller BPs that instantiate `BP_TOWKnowledgeComponent`. What `UseScheduler=true` *does* (which tasks it schedules, cadence, interaction with `UOSESchedulerWorldSubsystem`/`FOSESchedulerTaskSetTickFunction`) has no evidence in dump, JSON, ini, or r2wave shards. No scheduler behaviour may be wired; only the authored bool value is proven (see wiring table — disposition-only for the programmer's scope).

---

## (e) SignificanceManager — generic plugin config ABSENT; the port's device thresholds are PROVEN-authored (but are FTATVisionPerceptionLodThreshold, not the plugin's)

### Shipped config types

`tools/ue4ss/output/CXXHeaderDump/SignificanceManager.hpp:1-10` (quoted):

```cpp
#ifndef UE4SS_SDK_SignificanceManager_HPP
#define UE4SS_SDK_SignificanceManager_HPP

class USignificanceManager : public UObject
{
    FSoftClassPath SignificanceManagerClassName;   // 0x0120 (size: 0x20)
}; // Size: 0x140
#endif
```

One field (`SignificanceManagerClassName`, a soft class path), no methods. **No SignificanceManager hits in native TAT code** — `grep -n Significance TAT.hpp` = 9 lines, all TAT-module types (below), none referencing `USignificanceManager`. Ini: `grep -rn Significance extracted/raw/TAT/Config/` = 0 hits. JSON assets: `find -iname '*Significance*'` = `extracted/json/Character/NPCs/DA_CharacterMovementSignificanceTickConfig.json` only (a TAT data asset, below); no `USignificanceManager` config asset/section found.

The TAT-module significance types actually present in `TAT.hpp`:

- `FSignificanceSettings` (`TAT.hpp:202-205`): `TArray<FSignificanceThresholds> SignificanceThresholds`.
- `FSignificanceThresholds` (`TAT.hpp:208-212`): `float Significance; float MaxDistance;`.
- Field `FSignificanceSettings _significanceSettings` on `ATATCharacterBase` (`TAT.hpp:4754`, class at :4741).
- `FTATSigificanceTickLodThreshold` (note shipped spelling "Sigificance", `TAT.hpp:2664-2669`): `float MaxDistanceToViewer; float TickInterval;`.
- `UTATSignificanceBasedTickConfig : UDataAsset` (`TAT.hpp:12552-12556`): `TArray<FTATSigificanceTickLodThreshold> SignificanceThresholds`.
- `UTATSignificanceWorldSubsystem : UTickableWorldSubsystem` (`TAT.hpp:12558-12560`, empty in dump).
- `UTATVisionPerceptionDevice._significanceThresholds` (`TAT.hpp:6835`, class `ATATVisionPerceptionDevice` at :6801): `TArray<FTATVisionPerceptionLodThreshold>` where `FTATVisionPerceptionLodThreshold` (`TAT.hpp:4179-4184`) is `{ float MaxDistanceToViewer; float TickInterval; }` — same shape as `FTATSigificanceTickLodThreshold`.
- `ATATCharacterAIBase._movementSignificanceTickConfig` (`TAT.hpp:4711`): `UTATSignificanceBasedTickConfig*`.

Authored shipped values:

- `extracted/json/Character/NPCs/DA_CharacterMovementSignificanceTickConfig.json` (`Type: TATSignificanceBasedTickConfig`): thresholds `1500→0.0, 3000→0.03, 6000→0.05, 10000→0.1` (MaxDistanceToViewer→TickInterval).
- `extracted/json/Character/NPCs/BP_NPC_Base.json:843-855`: `_significanceSettings.SignificanceThresholds = [{Significance:1.0, MaxDistance:2000.0}, {Significance:0.0, MaxDistance:2000.0}]` (character-base settings, different struct).

### Port consumption (`game/src/devices/alarm_eye.gd`, `security_turret.gd` — worktree, read-only here)

Both files implement `_significance_interval_s()` with **identical** hand-coded bands and cite `BP_MagicAlarm[2]` / `BP_SecurityTurret[4]` `_significanceThresholds` + `ATATVisionPerceptionDevice::_significanceThresholds (TAT.hpp:6835)`:

- `alarm_eye.gd:139-141` (state comment), `:417-440` (function), `:447-461` (gating in `tick()`).
- `security_turret.gd:216-219`, `:758-782`, `:792-806`.
- Bands in both: `d<=15→0.0; d<=30→0.03; d<=60→0.05; d<=100→0.1; else→0.2`. Distances are in **Godot metres** (port units); comments say "viewer-distance -> TickInterval mapping is port glue".

**Verification against shipped device data — PROVEN-authored (with a unit-conversion caveat):**

- `extracted/json/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm.json:966-988`: `_significanceThresholds = [{1500.0,0.0},{3000.0,0.03},{6000.0,0.05},{10000.0,0.1},{20000.0,0.2}]`.
- `extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json:1473-1495`: **identical** 5-row table.
- The port's TickInterval sequence `0.0 / 0.03 / 0.05 / 0.1 / 0.2` matches the shipped intervals **exactly and in order**; the port's distance cutoffs `15/30/60/100` are the shipped `1500/3000/6000/10000` divided by 100 (UE cm → Godot m). The 5th shipped row (`20000→0.2`) is the port's fall-through `else 0.2`. So the thresholds are authored, not invented — **provided** the ÷100 mapping is the port's established UE-scale convention (both files already document it as glue). Variant BPs (`BP_MagicAlarm_LongRange_*`, `BP_SecurityTurret_90/180/360`, etc.) carry **no** `_significanceThresholds` field (python regex hunt: 8 variant files = NO FIELD) — they inherit the base BP table; generated coverage confirms the param exists on alarm_eye defaults (`game/data/generated/parser_coverage/parse_devices.json:717-721`, 10 occurrences, `slot_hint device_default:alarm_eye`).
- Tooling gap (for programmer awareness, outside scope): `tools/parse_devices.py` does not consume `_significanceThresholds` (`grep significance` = 0), so the bands currently live as literals in the two `.gd` files rather than generated data. That is a producer gap, not an authorship gap.

**Verdict per device:** `alarm_eye.gd` threshold table PROVEN-authored (BP_MagicAlarm). `security_turret.gd` threshold table PROVEN-authored (BP_SecurityTurret, identical). Neither table is an instance of the generic `USignificanceManager` plugin config (which has no shipped values to compare); they are per-device `FTATVisionPerceptionLodThreshold` tables on `ATATVisionPerceptionDevice`. The generic subsystem remains unported/unproven (audit :537-543 stands).

Scope note: consumer side is trivially consistent (two identical literals); no change recommended in the programmer's 3 files (devices are outside scope anyway).

---

## Programmer wiring table (scope: ONLY `tools/parse_project_ini.py`, `game/src/core/game_state.gd`, `game/src/core/save_system.gd`)

| Item | PROVEN VALUES TO WIRE (exact + citation) | DISPOSITION-ONLY (comment text, no invented behaviour) |
|---|---|---|
| (a) TATVersionV2 | **Nothing new to wire as a build string.** The only proven version value in scope is the already-wired UE `ProjectVersion=0.0.0.1` (`extracted/raw/TAT/Config/DefaultGame.ini:20`; producer `tools/parse_project_ini.py:939` → `general.project_version`; artifact `game/data/generated/project_settings.json:/general/project_version`). If programmer touches it, keep it labelled UE GeneralProjectSettings, **not** UTATVersionV2. | In `game_state.gd` (or `parse_project_ini.py` near `_general`), a comment: `## STILL_UNVERIFIED: UTATVersionV2 build values (GetBuildVersionString/Major/Minor/Number/Date/Changelist/Branch) — getters proven at tools/ue4ss/output/CXXHeaderDump/TATVersionV2.hpp:7-14; values absent from all extracted ini/json; Management BuildInfo consumes GetBuildVersionString->Conv_StringToText (extracted/json/UI/Management/BPUI_ManagementScreen.json [13]). ProjectVersion 0.0.0.1 is UE GeneralProjectSettings, not a V2 value.` No accessor returning invented strings. Management-screen seam itself lives in `game/src/ui/hud.gd` (outside scope) — if a version accessor is wanted later, put a `STILL_UNVERIFIED`-returning accessor in `game_state.gd` and let hud.gd (other team) call it; do not fabricate its return. |
| (b) TATEnvironmentConfig | **Wire the proven default key only:** `[EnvironmentConfig] DefaultEnvironment=Dev` (`extracted/raw/TAT/Config/DefaultGame.ini:858-859`) parsed into e.g. `general.default_environment` / `environment.default` by `parse_project_ini.py` (producer), exposed read-only via `game_state.gd`. Also proven-absent: no `BackendAddress` in Defaults. | Comment: `## STILL_UNVERIFIED: selected environment. DefaultEnvironment=Dev (DefaultGame.ini:859) is the shipped default; no overlay merged into Defaults (BackendAddress/GA keys absent); loader semantics unproven (no TATEnvironmentConfig header/asset). Per-env Pragma BackendAddress values exist (6 distinct, Dev/Main*/PragmaTest=test...) but none may be claimed as shipped-selected. Prod overlay adds ShowEnvironment=False (Prod/ProdGame.ini:4-5) — candidate only.` Do **not** select Prod/Release/etc. in code. If programmer records per-env addresses as data, label the table `provenance: extracted/raw/TAT/Config/Environment/*/​*Game.ini` and `selected: STILL_UNVERIFIED`. |
| (c) OSEMetrics | **Nothing to wire.** No ini values exist; CDO defaults unknown. Wiring any port/interval/enable would be invention. | Comment in `game_state.gd`/`save_system.gd` is *not* recommended (no consumer) — disposition belongs in docs/audit. If programmer must note it: `## OSEMetrics: shipped subsystem + -MetricsPort=/-MetricsFileOutput= parser proven (OSEMetrics.hpp:8-17; r2wave agent_065:38-40); no ini config shipped; default enablement/ports UNPROVEN — no collection wired.` |
| (d) OSEScheduler | **Wire nothing behavioural.** The only proven authored value (`UseScheduler=true` on knowledge components) has no consumer in the 3 scoped files. | Disposition comment only if touched: `## OSEScheduler: subsystem/tick-struct dump-only (OSEScheduler.hpp:4-10); UTATKnowledgeComponent.UseScheduler authored true (AIC_Civilian.json:207, AIC_GuardBase.json:330; TAT.hpp:10439); scheduling semantics STILL_UNVERIFIED — no scheduler wired.` |
| (e) SignificanceManager | **Nothing in scope.** Device thresholds are proven-authored but live in `game/src/devices/*.gd` (outside scope) and are already correct literals; `parse_project_ini.py`/`game_state.gd`/`save_system.gd` have no significance consumer. | Optional producer note for a future scope: `## _significanceThresholds not consumed by parse_devices.py (grep=0); device bands proven in BP_MagicAlarm.json:966-988 / BP_SecurityTurret.json:1473-1495.` Do not add invented significance scaling to `game_state.gd`. |

Net for the programmer: (1) optionally parse `DefaultEnvironment=Dev` in `parse_project_ini.py` + expose in `game_state.gd` with the STILL_UNVERIFIED selection comment; (2) disposition comments for (a)/(c)/(d) as above; no new runtime behaviour anywhere in the 3 files.

---

## Hunt log (reproducible — cwd/path + pattern + result)

Headers/dumps (main checkout `tools/ue4ss/output/CXXHeaderDump/`):
- `ls | grep -i TATVersion|OSEMetrics|OSEScheduler|Significance|TATEnvironment` → `OSEMetrics.hpp OSEScheduler.hpp SignificanceManager.hpp TATVersionV2.hpp`.
- `wc -l TAT.hpp` → 14341.
- `grep -n TATVersionV2|BuildVersion|BuildChangelist|BuildBranch TAT.hpp` → 6 hits (:14113-14120, class `UTATVersionV1`).
- `grep -n OSEMetrics|OSEGameSessionMetrics|EnableHTTPServer|EnableFileOutput|EnableMetrics TAT.hpp` → 0 (exit 1).
- `grep -n Scheduler|UseScheduler TAT.hpp` → 1 hit (:10439).
- `grep -n Significance TAT.hpp` → 9 lines (:202,204,208,210,4711,4754,12552,12554,12558).
- `grep -rn UTATVersion CXXHeaderDump/*.hpp` → 2 hits (TAT.hpp:14110 V1; TATVersionV2.hpp:4 V2).
- `grep -rn TATEnvironmentConfig CXXHeaderDump/*.hpp` → 0; `ls *Environment*` → only `DmgTypeBP_Environmental.hpp`.

(a) Version:
- `grep -rn -i ProjectVersion|BuildVersion|Changelist|Branch|BuildNumber extracted/raw/TAT/Config/` → 4 lines (DefaultGame.ini:15,20; DefaultEngine.ini:496,513), no V2 values.
- `grep -rn ProjectVersion extracted/json/` → 0. `grep -rn -i changelist|buildbranch|builddate extracted/json/` → ChangeListeners noise only. `grep -rln UTATVersionV extracted/json/` → 0 files.
- `grep -rn GetBuildVersionString|…|GetBuildBranch extracted/json/` → 1 hit (`BPUI_ManagementScreen.json:452` temp var). Python `json.load` walk of that file: 60 objects; `BuildInfo` widget [5]; ubergraph temps [13] incl. `CallFunc_GetBuildVersionString_ReturnValue` (Str) + `CallFunc_Conv_StringToText_ReturnValue` (Text).
- `game/data/generated/project_settings.json` (main): `/general/project_version='0.0.0.1'`. `tools/parse_project_ini.py:939` maps it.

(b) Environment:
- `ls extracted/raw/TAT/Config/Environment/` → 12 dirs; `find Config -name '*.ini' | wc -l` → 33. `cat` of all 24 overlays + `WindowsEngine.ini` (quoted in §b).
- `grep -rn BackendAddress Default*.ini Windows/*.ini` → 0 (exit 1). `grep -rn GameAnalytics …` → DefaultEngine.ini:388,389,397,398. `grep -rn EnvironmentConfig|ShowEnvironment Defaults` → DefaultGame.ini:858 only.
- `grep -rn -i environment Default*.ini Windows/*.ini` → DefaultGame.ini:859 `DefaultEnvironment=Dev` (+ asset-path false positives).
- `grep -rn TATEnvironmentConfig|EnvironmentConfig Config/` → 2 hits (DefaultGame.ini:858; ProdGame.ini:4). `find extracted/json -iname '*EnvironmentConfig*'` → 0. `grep -rln DefaultEnvironment|ShowEnvironment extracted/json/` → 0.

(c) Metrics:
- `grep -rn OSEMetrics|OSEGameSessionMetrics|MetricsSettings|EnableHTTPServer|EnableFileOutput|EnableMetricsServer|DefaultPort Config/` → 0 (exit 1).
- `grep -rln OSEMetrics|OSEGameSessionMetrics extracted/json/` → 0 files. `grep -n … TAT.hpp` → 0.
- `grep -n -i OSEMetrics docs/loop/cycle5/r2wave/agent_065.md` → :10,:12,:38,:39,:40,:58,:62 (registration 0x144906460; exporter 0x14490a530; parser 0x1449101b0).

(d) Scheduler:
- `grep -rn UseScheduler|OSEScheduler|Scheduler Config/` → 0. `grep -rln OSEScheduler|UseScheduler extracted/json/` → 2 files (`AIC_Civilian.json:207`, `AIC_GuardBase.json:330`, both `"UseScheduler": true`).
- `grep -rn -i scheduler docs/loop/cycle5/r2wave/` → agent_056.md:57 (unrelated scene scheduler), agent_070.md:10,67 (`/Script/OSEScheduler` ×1 census). `grep INDEX.md LEDGER.md` → 0.

(e) Significance:
- `grep -rn Significance Config/` → 0. `find extracted/json -iname '*Significance*'` → `DA_CharacterMovementSignificanceTickConfig.json`. `grep -rln SignificanceThresholds|UTATSignificanceBasedTickConfig|FTATSigificance extracted/json/` → BP_NPC_Base.json + DA_…json.
- `grep -n _significanceThresholds BP_MagicAlarm.json` → :966-988 (5 rows 1500/0.0 … 20000/0.2); `BP_SecurityTurret.json` → :1473-1495 identical. Python regex over 6 MagicAlarm + 5 Turret variant files → base BPs only; 8 variants NO FIELD.
- Worktree port: `grep -n _significanceThresholds|significance alarm_eye.gd security_turret.gd` → alarm_eye :139,140,417,420,422,447,450; security_turret :216,217,758,762,764,792,795. Bands read at `alarm_eye.gd:422-440`, `security_turret.gd:764-782` (15/30/60/100 → 0/0.03/0.05/0.1, else 0.2).
- `grep significance tools/parse_devices.py (worktree)` → 0; `game/data/generated/parser_coverage/parse_devices.json:717-721` records the param (10 occurrences).

Scope/files verified (worktree): `tools/parse_project_ini.py`, `game/src/core/game_state.gd`, `game/src/core/save_system.gd` exist; `grep -i environment|project_version|BuildVersion` over game_state/save_system → no hits (save_system only `SAVE_SCHEMA_VERSION:=8` at :13). Management seam: `grep -i management|BuildInfo|build_version game/src/ui/` → only `hud.gd` (pause/management comments), confirming the BuildInfo consumer is outside the 3-file scope.
