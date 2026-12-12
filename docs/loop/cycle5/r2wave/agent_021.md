# R2 agent_021 — slice 0x1417722b8–0x14188ff0a (0 aa-seeds)

Binary (READ-ONLY): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (157 MiB, base `0x140000000`)
Slice: `agent_021 | 0x1417722b8 | 0x14188ff0a | 0` (SLICES.md). Method: `.pdata`-primary (wave-2
update in INDEX): python `struct` parse of `.pdata` (VA `0x149713000`, fileoff `0x936d200`, size
`0x5d4c00`, 12-byte begin/end/unwind records), chained-chunk merge (`prev.end == begin`), then
r2 read-only verify (`timeout 120 r2 -q -e scr.color=0 -c 'af @ X; pdf @ X'` / `pd` fallback; never
`aaa`, never `-w`, never Ghidra). `lea` string attribution by RIP-relative byte-scan against a
`.rdata` UTF-8+UTF-16LE string map built from the exe itself (the coordinator `strings.txt` is
UTF-8 only — wide hits here were recovered from the binary, cf. agent_012 caveat in INDEX), then
confirmed inline by r2 `pdf`/`pd` output quoted below.

**prior shards consulted:** agent_019 (slice directly below, `0x141536a14–0x141654666` — libpng +
Slate/MultiBox; reusable helpers `0x1411285c0` style/FName-key lookup and `0x140faebf0` 0x130-node
free reappear here), agent_018 (SlateCore style builders below that; `0x146e757c0` = `__chkstk`
confirmed again here), INDEX coordinator-verified anchors (CVar singleton `[0x14937e3d0]`,
CPUID-detector shape, FName callee `0x141135e50` — none of these occur in this slice; see negatives).
R2_ANCHORS.md anchors (`0x14501d6b0`, `0x141137140`, `0x141137a60`) are outside this slice.

## Slice census (coordinator-verifiable)

| metric | value |
|---|---|
| aa-seeds in slice (parsed `aflj.json`, 848 entries) | **0** |
| `.pdata` nonzero records with BeginAddress in slice | **4,875** |
| chained chunks merged away (`prev.end == begin`) | 2,761 |
| **merged functions (.pdata starts)** | **2,114** |
| merged functions with ≥1 literal string `lea` (UTF-8+wide map) | **241** (1,866 lea hits total) |
| first real start in slice | `0x141772320` (the 16 bytes at slice-lo `0x1417722b8` are the tail of the straddler below) |
| straddler in (owned by agent_020, **do not table here**) | `0x141772120` size `0x1f2` (2 chunks), ends `0x141772312` — crosses slice-lo |
| straddler out (starts in slice, ends past slice-hi `0x14188ff0a`; **hand off to agent_022**) | `0x14188fed0` size `0x56`, ends `0x14188ff26`; pd-verified: `push rbx; sub rsp,0x20; mov rbx,rcx; … call 0x1418bd320; cmp [rbx+8],[rbx+0x18]; vcall [rax+8]; lea rdx,[rsp+0x30]; call rdi` loop — iteration helper, no strings |
| biggest merged functions | `0x1418051e0` `0x515b` (9 chunks), `0x141800390` `0x4e44` (3), `0x1417b6480` `0x4a5e` (5), `0x1417bd5c0` `0x2e05` (5), `0x141828fe0` `0x271b` (10) |

**Content map (VA-ordered):** `0x141772320–0x14178c970` OnlineSubSystem HTTP (Curl transport +
HTTP manager/thread/config) → `0x14178ca50–0x141797b90` AnalyticsET provider/event/record built-in
currency/progression + EventCache → `0x141797b90–0x14179e970` VirtualFileCache thread + 
BuildPatchServices module startup → `0x14179e970–0x14184be50`-ish **BuildPatchServices / Portal
BuildPatch** (manifest serialization, chunkdb, installer, generation/delta optimisation, cloud
enumeration, stats; dominant content) → `0x14184be50–0x14188fed0` mostly `ParallelFor Task`
instantiations (GraphTask clones) + templates. **No gameplay names:** this is UE5 Online/HTTP/curl +
BuildPatchServices engine code. `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` grep for `BuildPatch`,
`CurlHttp`, `HttpManager`, `AnalyticsET` = **0 hits** (UCLASS/USTRUCT dump only) — no candidate name
below comes from TAT.hpp; all come from in-binary literals / `__FILE__` assert paths.

## Verified anchors (af+pdf / pd evidenced)

Sizes are merged `.pdata` sizes (r2 `af` block sizes often differ slightly where r2 splits EH
try-ranges — noted only where it mattered). `pdf`-verified rows are 37; `pd`-verified after
`pdf` "Linear size differs" error: 3 (noted †).

| addr | size | evidence | strings | candidate name | confidence |
|---|---|---|---|---|---|
| `0x141772320` | `0x1d9` | pdf: `mov [rsp+8],rbx; push rdi; sub rsp,0x30; lea rax,[0x1470e4618]`; calls `0x1411285c0` (FName-key, per agent_019), `0x14110d4e0`, `0x14110eae0` | `http-legacy`, `HTTP` | HTTP thread/manager init (legacy protocol key fetch) | medium |
| `0x141776a10` | `0x466` | pdf: `mov rax,rsp; push rbp/r13; lea rbp,[rax-0x5f]`; format-string debugger helper | ` (%s)`, `%s/%s%s %s/%s%s` | HTTP query/header string formatter | low |
| `0x1417795c0` | `0x208` | pdf: `mov [var_10h],rsi; push rbp; mov rbp,rsp`; Enter/LeaveCriticalSection; trace-label table | `Header in`, `Header out`, `Data in`, `Data out`, `Ssl data in`, `Ssl data out` | HTTP trace/stat label getter | medium |
| `0x14177b7e0` | `0x42c` | byte-scan lea (not pdf) | `RequestCleanupDelaySec`, `HTTP` | HTTP config fetch (cleanup delay) | low |
| `0x14177bc20` | `0x123` | byte-scan lea | `RetryManagerVerbosityLevel`, `HTTP.Retry` | HTTP retry-config fetch | low |
| `0x14177e3d0` | `0x6ac` | pdf: `mov [rsp+8],rdx; push rbp/rbx/rsi/rdi`; calls `0x14512d210` (alloc, per 019), `0x1410efad0`, `0x141106120`, `_wtoi` import | `TEST`, `http://www.google.com`, `DUMPREQ`, `------- (%d) Http Requests`, `Succeeded`, `ConnectionError`, `Failed`, `Processing`, `NotStarted`, `FLUSH`, `LAUNCHREQUESTS` | HTTP test/dump-request console command (`TEST`+`DUMPREQ` verbs) | high |
| `0x1417801e0` | `0x75f` | pdf: `mov r11,rsp; push rbp/rsi/r12; lea rbp,[r11-0x2b8]; sub rsp,0x3a0; mov rax,[0x149345ec0]` (cookie); TLS-singleton guard `cmp [0x1494cbb08],rsi / jne`; `lea rdx,"SSL"` → `call 0x1411285c0`; creates multi-handle via `0x1469c3000`/`0x1469c6d10`, share-handle via `0x1469c2ce0` + setopt `0x1469c2d30` (edx=1/2/3/4 → lock/unlock/share callbacks `0x141779500`/`0x141779550`/`0x141779560`); config reads `MaxTotalConnections`/`MaxConnects`/`bForbidReuse` via `0x1410aa690`/`0x1410a9790` under `HTTP.Curl`; command-line checks `noreuseconn`, `n.VerifyPeer` (`0x1410fe9f0`); stores globals `[0x1494cbb08]` (multi), `[0x1494cbb00]` (share), `[0x1491867b9/b8]` flags | `Could not initialize create libcurl multi handle!…`, `Could not initialize libcurl share handle!`, `Could not initialize libcurl (result=%d)…`, `CurlHttpManager.cpp` (`C:\jenkins\tat-release\Engine\Source\Runtime\Online\HTTP\Private\Curl\`), `MaxTotalConnections`, `HTTP.Curl`, `MaxConnects`, `bForbidReuse`, `noreuseconn`, `n.VerifyPeer`, `/Script/Engine.NetworkSettings`, `AcceptCompressedContent`, `BufferSize` | **FCurlHttpManager singleton init** (libcurl global/multi/share init, one-time guarded) | **high** |
| `0x141783540` | `0x201` | byte-scan lea | `Retry-After`, `X-Rate-Limit-Reset` | HTTP retry-header parse | low |
| `0x1417838f0` † | `0x915` (5 chunks) | pd: `push rbp/rbx/rsi/rdi/r14; lea rbp,[rsp-0x100]; sub rsp,0x200`; `lea rax,"Received header"` @`0x14178392f` → `call 0x141781d80` (process/flush); size check `cmp eax,0x18fff`; `pdf` fails "Linear size differs too much from the bbsum" (EH-block rich) — boundary trusted from `.pdata` | `Received header`, `Content-Length` | HTTP response-header receive handler | medium |
| `0x141784cf0` / `0x1417851b0` / `0x141785480` | `0x1a3`/`0x26d`/`0x1f5` | byte-scan lea `HTTP` (family) | `HTTP` | HTTP manager helpers (undifferentiated) | low |
| `0x141787860` | `0x791` | pdf: `mov r11,rsp; push rbp/rdi; lea rbp,[r11-0x28]; sub rsp,0x118`; verb dispatch `POST/PUT/PATCH/GET/HEAD/DELETE` → tail `jmp`-style CURLOPT_CUSTOMREQUEST set; `Authorization` header add | `POST`, `PATCH`, `HEAD`, `DELETE`, `Unsupported verb '%s', can be perhaps added with CURLOPT_CUSTOMREQUEST`, `CurlHttp.cpp` (`…\Curl\CurlHttp.cpp`), `Authorization`, `HTTP` | **FCurlHttpRequest::SetVerb / request setup** (curl verb → CURLOPT_CUSTOMREQUEST) | high |
| `0x141788ed0` | `0xe6` | pdf: `mov [rsp+8],rbx; sub rsp,0x40; mov byte [rcx+0x18],0`; command-line `DisableForkedHTTPThread` check (`0x1410fe9f0`), thread create `0x1410d6040`, name `HttpManagerThread` | `DisableForkedHTTPThread`, `HttpManagerThread` | FHttpManager forked-thread starter | medium |
| `0x14178c970` | `0xde` | byte-scan lea | `AcceptCompressedContent`, `HTTP`, `BufferSize`, `HTTP.Curl`, `bAllowSeekFunction` | HTTP.Curl config query helper | medium |
| `0x14178ca50` | `0x297` | byte-scan lea | `Online.HttpManager`, `FlushSoftTimeLimitFullFlush`, `HTTP`, `FlushHardTimeLimitFullFlush`, `FlushSoftTimeLimitShutdown`, `FlushHardTimeLimitShutdown`, `FlushSoftTimeLimitDefault`, `FlushHardTimeLimitDefault` | HTTP manager flush-limit config | medium |
| `0x14178ccf0` | `0x2e1` | pdf: `mov [rsp+8],rbx; sub rsp,0x30; mov rdi,rcx`; 19 config keys via `0x1410aa690`/`0x1410aa4e0`/`0x1410a9790` | `HttpTimeout`, `HttpTotalTimeout`, `HttpConnectionTimeout`, `HttpActivityTimeout`, `HttpReceiveTimeout`, `HttpSendTimeout`, `HttpMaxConnectionsPerServer`, `bEnableHttp`, `bUseNullHttp`, `HttpDelayTime`, `HttpThreadActiveFrameTimeInSeconds`, `HttpThreadActiveMinimumSleepTimeInSeconds`, `HttpThreadIdleFrameTimeInSeconds` (+ more) | FHttpManagerConfig / UHttpSettings keys reader (`HTTP` section) | high |
| `0x14178dc20` | `0x4e3` | byte-scan lea | `APIKeyET`, `APIServerET`, `APIEndpointET`, `AppVersionET`, `UseLegacyProtocol`, `APIUnixSocketPathET`, `AppEnvironment`, `UploadType` | AnalyticsET FAnalyticsETSettings config reader | high |
| `0x14178f160` | `0xa8a` | pdf: `mov [rsp+0x18],rbx; push rbp/rsi/rdi/r12`; CriticalSection init; event-cache fields; endpoint assembly | `MaximumPayloadSize`, `AnalyticsProviderETEventCache`, `AnalyticsET: APIKey (%s) cannot be empty!`, `IAnalyticsProviderET.cpp` (`…\Analytics\AnalyticsET\Private\`), `TELEMETRYTESTING`, `ANALYTICSDISABLECACHING`, `ANALYTICSAPPVERSION=`, `%VERSION%`, `datarouter/api/v1/public/data`, `datacollector-binary`, `eteventstream` | **FAnalyticsProviderET ctor/init** (event cache + DataRouter endpoint) | high |
| `0x14178fc80` | `0x2a2` | byte-scan lea | `SessionEnd` | AnalyticsET session-end event recorder | medium |
| `0x141790f60` | `0x77d` | pdf: `mov [rsp+8],rdx; push rbp/rbx/r12/r13`; Enter/LeaveCriticalSection guarded queue walk; URL build `SendEvent.1?SessionID=…&AppID=…` | `HTTP`, `&AttributeName%d=%s&AttributeValue%d=%s`, `text/plain`, `Content-Type`, `SendEvent.1?SessionID=`, `&AppID=`, `&AppVersion=`, `&UserID=`, `&EventName=`, `GET` | AnalyticsET SendEvent (legacy form-encoded HTTP POST builder) | high |
| `0x1417916e0` | `0x724` (5 raw `.pdata` chunks; r2 `af` sees only the 0x70-byte first block → boundary from `.pdata`, agent_018 method) | pd: `mov [rsp+8],rbx; sub rsp,0x20; lea rsi,[rcx+0x178]`; loop: EnterCriticalSection `[rcx+0x178]`, `cmp dword [rbx+0x130],0` / `[rbx+0x170],0`, Leave, if either >0 `call 0x141791750` repeat. `0x141791750` (second raw chunk, `0x141791750–0x1417917d3`) re-checks under the same CS then `call 0x1411285c0` with `"HTTP"` (FName-key, agent_019/018) | `HTTP` (in chunk 2), no literal in chunk 1 | AnalyticsET/HTTP queue drain loop (CS-guarded while pending counters `[+0x130]`/`[+0x170]` > 0) | medium |
| `0x1417916e0`→`0x141791750` | (see above) | pd above | `HTTP` | (chunk 2 of same merged fn — **not** a separate start; do not table separately) | — |
| `0x141793310` / `0x1417939e0` | `0x2fc`/`0x2fc` | byte-scan lea (twins) | `GameCurrencyType`, `GameCurrencyAmount`, `Currency Given` / `Currency Purchase` | AnalyticsET currency event recorders (given/purchase variants) | medium |
| `0x141793610` | `0x3c9` | pdf: `mov rax,rsp; mov [rax+8],rbx…` ; `_finite` import check on real-money value; keys `RealCurrencyType`/`RealMoneyCost`/`PaymentProvider` | `RealCurrencyType`, `RealMoneyCost`, `%.9e`, `null`, `PaymentProvider` | AnalyticsET real-money purchase event recorder | high |
| `0x141794310` | `0x2bc` | byte-scan lea | `ItemId`, `ItemQuantity`, `Item Purchase` | AnalyticsET item-purchase event recorder | medium |
| `0x141797b90` | `0x203` | pdf: `mov [rsp+8],rbx; push rdi; sub rsp,0x30`; `InitializeSRWLock` import; thread-name string arg | `FVirtualFileCacheThread` | FVirtualFileCacheThread ctor/thread init | medium |
| `0x14179e970` | `0x41e` | pdf: `mov [rsp+8],rbx; push rbp/rdi/r14`; command-line `skipbuildpatchprereq` (`0x1410fe9f0`); config `Portal.BuildPatch` | `skipbuildpatchprereq`, `Portal.BuildPatch`, `BuildPatchServicesModule: Setup to skip prerequisites install via commandline.`, `… via config.` | **FBuildPatchServicesModule::StartupModule** (prereq-skip setup) | high |
| `0x14179ed90` | `0x7d` | byte-scan lea | `BuildPatchServicesModule: Shutting Down`, `… Removing Ticker`, `… Finished shutting down` | FBuildPatchServicesModule::ShutdownModule | medium |
| `0x1417a0c90` … `0x1417a4410` (8 clones, `0x7fc–0x853` each) | ~`0x7xx` | byte-scan lea (GraphTask family) | `TAsync %d`, `GraphTask` | TAsync/GraphTask task runners (template instantiations) | medium |
| `0x1417ab440` | `0x117e` | pdf: `push rbp/rbx/rsi/rdi/r12`; CriticalSection init; `PatchData`/`Install`/`Meta` stage dirs; `$movedMarker` file | `PatchData`, `Install`, `Meta`, `$movedMarker`, `BuildPatchInstaller` | FBuildPatchInstaller init (stage-dir setup) | high |
| `0x1417adb70` | `0x5c6` | byte-scan lea | `true`, `false`, `BuildPatchResumeData file found: %s`, `BuildPatchResumeData version matched %s` | BuildPatch resume-data load/validate | medium |
| `0x1417b2c30` | `0x191` | byte-scan lea | `FBuildPatchFileConstructor: Write job active during destruction! Very bad.` | FBuildPatchFileConstructor dtor guard | medium |
| `0x1417b43c0` | `0x418` | byte-scan lea | `ChunkRetries`, `Portal.BuildPatch`, `CloudSourcePreFetchMinimum`, `CloudSourcePreFetchMaximum`, `RetryTimes`, `OKHealth`, `GoodHealth`, `ExcellentHealth`, `DisconnectedDelay` | Portal.BuildPatch chunk-retry config reader | high |
| `0x1417b47e0` | `0x333` | pdf: `mov [rsp+8],rbx; push rbp/rsi/rdi/r12`; reads via `0x1410aa690`/`0x1410a9790`/`0x1410aa180` only (3 callees) | `ChunkDownloads`, `Portal.BuildPatch`, `ChunkDownloadsDisableConnectionScaling`, `HttpMaxConnectionsPerServer`, `HTTP`, `ChunkDownloadsLowerLimit`, `ChunkDownloadsUpperLimit`, `ChunkDownloadsSlowdownHysteresis`, `ChunkDownloadsSpeedupHysteresis`, `ChunkDownloadsLowBandwidthFactor`, `ChunkDownloadsHighBandwidthFactor`, `ChunkDownloadsAverageMinCount`, `ChunkDownloadsHealthHysteresis` | Portal.BuildPatch chunk-download scaling config reader | high |
| `0x1417b6480` † | `0x4a5e` (5 chunks) | pd: `mov [rsp+0x20],rbx; push rbp/rdi/r12/r13/r15; lea rbp,[rsp-0x13b0]; mov eax,0x14b0; call 0x146e757c0` (`__chkstk`, per agent_018); `QueryPerformanceCounter` ×2 timers; `cmp dword [rdi+0x188],1`; config reads `GenerationScannerSizeMegabytes` (default `0x42020000`=33.0f) / `StatsLoggerTimeSeconds` under `BuildPatchServices`; `pdf` fails linear-size check — boundary from `.pdata` | `GenerationScannerSizeMegabytes`, `BuildPatchServices`, `StatsLoggerTimeSeconds`, `Generation: Total Time`, `Generation: Layers`, `Generation: Scanner Backlog`, `Generation: Unmatched Buffers Allocation`, `Generation: Unmatched Buffers Use` (+16 more) | BuildPatch **generation orchestrator** (BuildA/BuildB scanner+writer driver, timer-instrumented) | high |
| `0x1417bd5c0` | `0x2e05` (5 chunks) | pdf: `mov r11,rsp; push rbp/rbx/r14; lea rbp,[r11-0x388]`; alloc `0x14512d210`; field-by-field manifest JSON keys | `ManifestFileVersion`, `AppID`, `AppNameString`, `BuildVersionString`, `LaunchExeString`, `LaunchCommand`, `PrereqName`, `PrereqPath`, `PrereqArgs`, `FileManifestList`, `Filename`, `FileHash`, `FileChunkParts`, `Guid` (+14 more) | **FBuildPatchManifest serialize** (manifest → JSON writer) | high |
| `0x1417c5c10` | `0x364` | byte-scan lea | `Files/%02d/%s.file`, `%s/%02d/%016llX_%s.chunk`, `%s/%02d/%s_%s.file`, `%s/%02d/%016llX_%s.file` | BuildPatch content path formatter (file/chunk on-disk layout) | high |
| `0x1417c7fb0` | `0x82d` | byte-scan lea | `Speed`, `Total`, `Current`, `BuildPatchInstaller_DownloadSpeedFormat`, `BuildPatchInstaller`, `{Current} / {Total} ({Speed}/sec)` | FBuildPatchInstaller download-speed progress formatter | medium |
| `0x1417ccef0` | `0x15b9` | pdf: `mov [rsp+8],rbx; push rbp/r12`; error-code → localized message table (invalid tags / missing dirs / missing prereq) | `InvalidInstallTags`, `BuildPatchInstallError`, `This installation could not continue due to a configuration issue.…`, `MissingInstallDirectory`, `The installation directory could not be created.\n{0}`, `MissingStageDirectory`, `MissingPrereqForPrereqOnlyInstall`, … | BuildPatch install-error message resolver | high |
| `0x1417d7a50` | `0x211f` | pdf: `mov [rsp+0x18],rbx; push rbp/rsi/rdi/r12`; many vcall `[rax+0x40/0x48/0x50]` on chunk-store objects; 82 callees | `ChunkStoreMemorySize`, `Portal.BuildPatch`, `CloudChunkStoreMemorySize`, `InstallChunkStoreMemorySize`, `ChunkStoreMemoryHeadRoomMB`, `ChunkStoreMemoryChunkSizeBytes`, `bEnableDiskOverflowStore`, `BuildPatchServices`, `ChunkDbSourcePreFetchMinimum`, `ChunkDbSourcePreFetchMaximum`, `ChunkDbSourceChunkDbOpenRetryTime`, `InstallSourceBatchFetchMinimum`, … | **FChunkStore / chunk-source factory config** (memory sizes + prefetch windows) | high |
| `0x1417dae20` | `0x1c58` | pdf: `mov [rsp+8],rbx; mov [rsp+8],rcx; push rbp/rsi/rdi`; manifest key reader (deserialize twin of `0x1417bd5c0`) | `ManifestFileVersion`, `bIsFileData`, `AppID`, `AppNameString`, `BuildVersionString`, `LaunchExeString`, `LaunchCommand`, `PrereqIds`, `PrereqName`, `PrereqPath`, `PrereqArgs`, `FileManifestList`, `Filename`, `FileHash`, … | **FBuildPatchManifest deserialize** (manifest JSON reader) | high |
| `0x1417dcee0` | `0x864` | pdf: `mov [rsp+0x18],rbx; push rbp/rsi/rdi; mov rbp,rsp`; status-enum → (name, display) pairs; string-pool calls `0x146e75dac`/`0x146e75e00`/`0x146e75e6c` (shared tail family per INDEX CVar note) | `BuildPatchInstallProgress`, `EBuildPatchProgress_Queued`/`Queued`, `…_Initialising`/`Initializing`, `…_Resuming`/`Resuming`, `…_Downloading`/`Downloading`, `…_Installing`/`Installing`, `…_BuildVerification`/`Verifying`, `…_CleanUp`… | EBuildPatchProgress enum name/display resolver | high |
| `0x1417e1ee0` | `0xa7` | pdf (small): `mov r11,rsp; sub rsp,0x78; mov rax,[0x1494ccde8]; … lea rax,[0x140f814e0]`; single callee `0x1412243b0`; r2 names the lea target `__DumpTempAllocsToFile_TempAlloc_AK__YAXW4Type_12_PEB_W_Z` (mangled symbol from binary — quoted, not claimed) | `BuildPatchManifest`, `/Script/BuildPatchServices`, `Engine` | FBuildPatchManifest class-default-object / registration stub (lazy `BuildPatchManifest` CDO) | medium |
| `0x1417f3f40` | `0x54b` | pdf: `mov [rsp+0x18],rbx; push rbp/rsi/rdi/r12`; stats counters | `Chunks`, `ChunksV2`, `ChunksV3`, `ChunksV4`, `Cloud Enumeration: Manifests Loaded`, `… Manifests Rejected`, `… Chunks Enumerated`, `… Chunks Rejected`, `… Enumeration Time`, `… Unique Window Sizes` | Cloud chunk enumeration stats logger | high |
| `0x1417f45e0` / `0x1417f5410` | `0x476`/`0x6be` | byte-scan (twin pair) | `Scanner: Created Scanners`, `Scanner: Running Scanners`, `Scanner: Complete Scanners`, `Scanner: CPU Time`, `Scanner: Real Time`, `Scanner: Hash Collisions`, `Scanner: Total Data`, `Scanner: Skipped Data`, `Scanner: Processing Speed` | Generation scanner stats loggers | medium |
| `0x1417f73f0` | `0x515` | pdf: `mov [rsp+8],rbx; push rbp/rsi/rdi/r12`; CriticalSection init; alloc `0x14512d210` | `Chunk Writer: Serialize Time`, `Chunk Writer: Num Saved`, `Chunk Writer: Data Size Written`, `Chunk Writer: Compression Ratio`, `Chunk Writer: Data Write Speed`, `Could not create cloud directory (%s).`, `ChunkWriter.cpp` (`…\Generation\`) | FChunkWriter stats/init | high |
| `0x141800390` | `0x4e44` (3 chunks) | pdf: `push rbp/rbx/rsi/rdi/r14`; CriticalSection init; 151 callees; delta-optimisation log lines + `BuildB:` scanner stats | `** Chunk delta optimisation already completed for provided manifests. **`, `Loaded optimised delta file %s`, `** Aborting delta optimisation due to original delta over threshold. **`, `%llu >= %llu`, `BuildB: Scanner backlog`, `BuildB: Scanner forks`, `BuildB: Scanning time`, `BuildB: Progress`, `Saved new optimised delta file %s`, `Final unknown compressed bytes, plus meta %llu`, `Improvement: %s`, `DeltaMetas/`, `Deltas/` (+20 more) | **Optimised-delta builder** (chunk-delta optimisation + BuildB scan) | high |
| `0x1418051e0` | `0x515b` (9 chunks, biggest in slice) | pdf: `push rbp/rbx/rdi/r13; lea rbp,[rsp-0x2038]; call 0x146e757c0` (`__chkstk`); manifest-diff tag machinery | `(untagged)`, `ManifestA`, `AppName`, `AppId`, `VersionString`, `DownloadSize`, `BuildSize`, `IndividualTagDownloadSizes`, `CompareTagSetDownloadSizes`, `IndividualTagBuildSizes`, `CompareTagSetBuildSizes`, `ManifestB`, `Differential`, `NewFilePaths`, `RemovedFilePaths` (+11 more) | **Manifest comparison / tag-set diff report builder** (download/build size per tag set) | high |
| `0x14180a340` | `0x1aaa` | pdf: `mov [rsp+0x20],rbx; push rbp/rsi/rdi/r12`; chunkdb filename templating | `.delta.chunkdb`, `.chunkdb`, `.tagset%0*d`, `%s.part%0*d%s` | ChunkDB filename/path resolver | high |
| `0x1418107d0` | `0x199` | pdf: `mov rax,rsp; mov [rax+0x10],rdx; push rbx/rdi/r12`; ordering assert + chunk fetch | `Ordering failure, lost track of references.`, `ManifestBuildStreamer.cpp` (`…\Generation\`), `Could not get chunk data (%s).` | ManifestBuildStreamer chunk-fetch helper | high |
| `0x141815cb0` | `0x3d1` | pd: `mov [rsp+0x18],rbx; push rbp/rsi/rdi/r12-r15; lea rbp,[rsp-0x27]; sub rsp,0xd0`; CS at `[rcx+0x98]`; calls `0x1417edaa0`; bitset walk `[r12+0x148]` (sar-by-5 index math). Byte-scan also attributes `FManifestReader` string to this fn, but r2 pdf shows no lea-string in the first 60 insns — keep string claim as byte-scan-only | (byte-scan: `FManifestReader`) | Manifest reader chunk-index resolver | low-medium |
| `0x141815800` | `0x2bd` | byte-scan lea | `BAD!!!!!!!! Accessed chunk after chunkdb %s retired - invalid chunk reference order.` | ChunkDB retired-reference assert helper | medium |
| `0x141816090` | `0x21` | byte-scan lea | `FManifestWriter` | FManifestWriter name-stub (tiny) | low |
| `0x14181ba90` | `0x66a` | byte-scan lea | `Failed to load chunkdb header for %s`, `Loaded empty chunkdb %s` | ChunkDB header loader | medium |
| `0x1418203f0` † | `0x9b4` (5 chunks) | pd: `mov r11,rsp; push rbp; lea rbp,[r11-0x188]; sub rsp,0x280`; repeated pattern `lea rdx,"Build Stream: X Time"; call 0x140fa3b10; mov rax,[rdi]; mov rbx,[rax+8]; call rbx` (vtable slot +8 = timer getter on `[rcx+0x38]` stats obj); `pdf` fails linear-size check | `Build Stream: Open Time`, `Read Time`, `Hash Time`, `Enqueue Time`, `Data Access Speed`, `Potential Throughput`, `Total Data Read` | Build-stream stats snapshot/readout | high |
| `0x141828fe0` | `0x271b` (10 chunks) | pdf: `mov r11,rsp; push rbp; lea rbp,[r11-0x6d8]; sub rsp,0x7d0`; heavy vcall fan-out `[rax+0x20/0x28/0x30/0x38/0x40/0x48/0x50]`; frees via `0x140faebf0` (agent_019) | `.chunk` | Large BuildPatch generation worker (chunk writer/builder driver) | medium |
| `0x14183ace0` | `0x9a1` | byte-scan lea | `Location`, `RequiredBytes`, `AvailableBytes`, `SpaceAdditional`, `InstallDirectoryDiskSpace`, `BuildPatchInstallError`, `There is not enough space at {Location}` | Install disk-space check / error formatter | high |
| `0x14183bc00` | `0xabc` | pdf: `mov [rsp+8],rbx; push rbp/rdi/r14`; enum→message table; only 6 callees (string-pool resolvers `0x14102a740`/`0x1410340d0` + `0x146e75dac`-family) | `BuildPatchInstallError`, `BuildPatchInstallShortError_InvalidOrMax`, `An unknown error ocurred. Please contact support.`, `…_NoError`/`The operation was successful.`, `…_DownloadError`/`Could not download patch data.…`, `…_FileConstructionFail`, `…_MoveFileToInstall`, `…_BuildCorrupt`, `…_ApplicationClosing` (+13 more) | **BuildPatchInstallError enum → user-facing message resolver** | high |
| `0x14183ed20` | `0x6af` | byte-scan lea | `Portal.BuildPatch`, `InstalledPrereqs` | Installed-prereqs config reader | medium |
| `0x141840c70` | `0x1d0` | pdf: `mov rax,rsp; push rdi; sub rsp,0x80; cmp byte [r8],0`; status-enum table | `Success`, `MissingHashInfo`, `MissingPartInfo`, `OpenFileFail`, `IncorrectFileSize`, `HashCheckFailed`, `Aborted`, `Unknown`, `InstallChunkSourceLoad` | Install-chunk-source load status namer (EInstallChunkSourceLoadResult) | high |
| `0x141842490` | `0x55a` | pdf: `mov r11,rsp; mov [r11+0x20],r9d; push rbp/rsi/rdi`; error-record keys | `ChunkGuid`, `Filename`, `LastError`, `%d`, `SystemName`, `ErrorString`, `Patcher.Error.Cache` | Cache-error event/record builder (`Patcher.Error.Cache`) | high |
| `0x141844da0` | `0x58a` | pdf: `mov [rsp+8],rbx; push rbp/rdi/r12`; CS-guarded; `http`/`GET` + `DownloadService.cpp(308)` assert | `http`, `GET`, `DownloadService.cpp(308)` (`…\Installer\`) | FDownloadService HTTP fetch helper | medium |
| `0x141845d90` | `0x8f1` | pdf: `push rbp/rbx/rsi/rdi/r12`; start-install failure logs | `Failed to start installer`, `%s%u`, `Failed to install` | BuildPatch installer start/run wrapper | medium |
| `0x141848730` | `0x696` | pdf: `mov [rsp+0x18],rbx; push rbp/rsi/rdi/r12`; 31 callees, thread-count config | `VerificationThreadCount`, `BuildPatchTool` | BuildPatchTool verification worker pool setup | medium |
| `0x141855d60` (+ siblings `0x14184a7a0`, `0x14184aed0`, `0x141857790`, `0x141858520`, `0x14186c0f0`, `0x14186d850`, `0x1418886f0`) | `0x1a28` etc. | pdf (0x141855d60): `mov rax,rsp; push rbp/rbx/rsi/rdi`; calls `0x1418664a0`, `0x14185d1d0`, `0x1418a0630`, `0x1418a00a0`, `0x14108de30` (ParallelFor machinery) | `ParallelFor Task` | ParallelFor/GraphTask worker instantiations (template clones; individual identities unproven) | low |

**String-bearing but not individually pdf-verified (byte-scan lea attribution only, census — do not
cite as verified anchors):** HTTP/Curl fringe `0x141772980`(`GwA junk), 0x141773cd0, 0x1417752d0,
0x141776170, 0x141777260, 0x141777670, 0x141779210, 0x14177ac00(Http), 0x14177b480, 0x14177bf50,
0x14177cb10(Content-Type), 0x14177d1c0(https=), 0x14177ecf0, 0x14177fb70, 0x141780940(useeventloop=),
0x141780e80, 0x141781630(Authorization/Set-Cookie/application/json), 0x141781d80(Connected — also a
callee of 0x1417795c0), 0x141781fa0(HTTP.Retry), 0x141782080, 0x1417826c0(User-Agent), 0x1417829e0,
0x141782db0, 0x141783750(Received body), 0x141786420/0x141786790(pRwA-junk), 0x141787570(Content-Length/
%llu/Expect), 0x141788000(http/https), 0x141788150(HEAD), 0x1417889b0, 0x141788c30, 0x141789130,
0x1417894c0(Upload callback), 0x141789bd0, 0x14178aa30, 0x14178ad60, 0x14178cfe0, 0x14178d850,
0x14178e2b0, 0x14178e360(\u%04x), 0x1417908a0, 0x141790d30(SessionEnd); Analytics `0x141791e10/0x141792570`
(AllowedUserAgent*Comments twins), `0x141792f70`, `0x141793ce0`, `0x141794090`, `0x141794730`,
`0x141794c40`, `0x141794d80`(BuildInfo), `0x141795150`(Gender), `0x141795930`, `0x141795a50`,
`0x141795e10`; BuildPatch fringe `0x141797f60`(vfc.meta), `0x14179b5b0`, `0x14179cf60`, `0x14179e150`,
`0x14179e820`, `0x1417aa0e0`(true/false), `0x1417af630`, `0x1417b2710`(.chunk/.delta/.file),
`0x1417b2f30`, `0x1417b3010`, `0x1417b3160`, `0x1417b3250`, `0x1417bb510`(Missing Chunk/Tracking Error/
Serialization Error/…), `0x1417bcbe0`, `0x1417bcc70`, `0x1417bcf80`, `0x1417bcfd0`, `0x1417c3b00`
(InstalledPrereqs), `0x1417c4f50`(Deltas), `0x1417c5040`, `0x1417c5310`, `0x1417c5400`,
`0x1417c7ed0`(DownloadSpeedAverageTime), `0x1417cb140`(BuildPatchInstaller_GenericProgress/Please Wait),
`0x1417d0210`(FStatsCollector Log banner), `0x1417d1ce0`(NumFileMoveRetries), `0x1417d1d90`
(NumInstallerRetries), `0x1417d3ea0`($resumeData/FileConstructor logs), `0x1417d5ad0`(.manifest),
`0x1417d6800`(%s-%u-%u), `0x1417da9a0`(MaxScannerBacklog), `0x1417dff00`(.chunk/.chunkdb/.manifest/.delta),
`0x1417e0ed0`(BuildDataGenerator verify), `0x1417e1da0/1e20/1e60/1ea0`(CustomFieldData/ChunkInfoData/
ChunkPartData/FileManifestData stubs), `0x1417e3320`–`0x1417e97a0` (TAsync GraphTask clones, 12),
`0x1417f0aa0`("NewObject with empty name…" UObject warning), `0x1417f1660/1770/1880`(%lld formatters),
`0x1417f7f90`–`0x1417fefe0` (junk/`GwA family — likely data refs, excluded), `0x14180fde0`(readonly/
compressed/executable), `0x141811c90`(*.manifest), `0x1418120b0`(ChunksV*), `0x14181af60`,
`0x14181d4a0`(ChunkDbFilePaths/TagSetLookupTable), `0x141821f10`, `0x141824150`, `0x1418245e0`,
`0x14182d1c0`(ChunkWriter.cpp save failure), `0x141831700`(DeltaRetries), `0x141832300`+`0x141832fe0`+
`0x141833160`+`0x141833280`(TUnion subtype assert, Union.h), `0x1418341f0`, `0x1418387e0`(%s #%d),
`0x14183d340`(chunkdump), `0x14183f480`(BuildPatchServices/bEnableDiskOverflowStore),
`0x14183f760`(DiskChunkStoreLoad), `0x14183f8e0`(DiskChunkStoreSave), `0x14183ff50`(DownloadFail),
`0x1418400b0`(OptimisedDelta.cpp(143)), `0x1418429f0`(ChunkURL/ChunkTime/BreakingPoint/
Patcher.Warning.ChunkAborted), `0x141842e60`(Patcher.Error.Download), `0x141843210`
(Patcher.Error.Construction), `0x1418435c0`(AppName/AppVersion/Prerequisites — Patcher.Error.Prerequisites).

## Shared knowledge (reuse freely, cite agent_021)

1. **Slice identity: Online HTTP/Curl → AnalyticsET → BuildPatchServices.** VA-ordered bands are
   given in the census above. Neighbors: agent_020 (`0x141654666+`) continues Slate above (its tail
   should meet `0x141772120`); agent_022 (`0x14188ff0a+`) owns the `ParallelFor Task` tail +
   `0x14188fed0` straddler handed off below.
2. **`.pdata` merging is mandatory here too:** 4,875 raw begins → 2,114 functions (57% chained).
   Do **not** `af` raw chunk starts: e.g. `0x141791750` is chunk 2 of `0x1417916e0` (q.v.), and r2
   `af` on `0x1417916e0` alone sees a 112-byte block — boundary only from `.pdata`.
3. **Reusable callees seen repeatedly in this slice:** `0x1411285c0` = FName-key lookup taking
   `(out, keyRDX, 1)` (agents 018/019; here @`0x14178023c` ("SSL"), `0x1417917bb` ("HTTP"));
   `0x1410aa690`/`0x1410aa4e0`/`0x1410a9790` = config-get (int/float/bool) taking
   `(this=[0x1493aa300] console mgr?, sectionRDX, keyR8, outR9, default)` — the recurring
   `lea r8,"<Key>"; lea rdx,"<Section>"; mov rcx,[0x1493aa300]; call 0x1410aa690` pattern
   (`0x1493aa300` is this slice's config-manager global; **not** the CVar singleton
   `[0x14937e3d0]` from INDEX); `0x1410fe9f0` = command-line-flag test (arg = flag string);
   `0x1410b0fb0` = UE log/assert printer `(fileRCX, lineEDX, msgR8)`; `0x140fa3b10` = string→stat-key
   helper (paired with vcall `[rax+8]` timer getters @`0x1418203f0`); `0x1469c3000`/`0x1469c6d10`/
   `0x1469c2ce0`/`0x1469c2d30`/`0x1469c7270` = bundled libcurl entry points (multi_init, share_init,
   setopt, global_init family — offsets from `0x1417801e0`); `0x14512d210` = alloc (`mov ecx,N; call`,
   agents 018/019); `0x140faebf0` = free (agent_019); `0x146e757c0` = `__chkstk` (agents 018/019);
   stack cookie `[0x149345ec0]` throughout. `0x141781d80` = CurlHttp "process/flush" callback
   (called from `0x1417795c0` trace path and `0x1417838f0` header path).
4. **Globals worth following (all pdf-observed):** `[0x1494cbb08]` curl multi handle, `[0x1494cbb00]`
   curl share handle, `[0x1491867b8]` VerifyPeer flag, `[0x1491867b9]` bForbidReuse flag,
   `[0x1494ccde8]` BuildPatchManifest CDO guard (checked @`0x1417e1ee7`).
5. **String-table locality:** this slice's `.rdata` literals cluster at `0x1470e2f6c`–`0x1470edba8+`
   (`SSL`, `HTTP`, `HTTP.Curl`, `Portal.BuildPatch`, `BuildPatchServices`, `BuildPatchInstaller`…)
   — sequential config-key tables ~0x10–0x30 apart, same idiom as agent_018's `Colors.*` table.
6. **Config-section names are the ground truth for subsystem attribution:** `HTTP`, `HTTP.Curl`,
   `HTTP.Retry`, `Portal.BuildPatch`, `BuildPatchServices`, `BuildPatchTool`, `Online.HttpManager`,
   `/Script/Engine.NetworkSettings`, `/Script/BuildPatchServices`. Any function reading a
   `Portal.BuildPatch` key is BuildPatchServices even if its body is generic.

## Hand-offs

- **To agent_020 (below):** straddler `0x141772120` (size `0x1f2`, 2 chunks, ends `0x141772312`)
  starts in agent_020's slice and spills 0x5a bytes past slice-lo `0x1417722b8` — owner tables it;
  not duplicated here.
- **To agent_022 (above):** straddler `0x14188fed0` (size `0x56`, 1 chunk, ends `0x14188ff26`,
  0x1c bytes past slice-hi `0x14188ff0a`); pd-verified shape in census. Next real start past the
  padding is `0x14188ff30` (`mov rax,[rcx+0x10]; movzx eax,byte [rax+0x61]; ret`) — that one is
  agent_022's to table.

## Honest negatives

- **0 aa-seeds** in slice (verified by parsing `aflj.json`: 848 entries, none in range) — no
  coverage gap; all boundaries are `.pdata`, all identities are r2 `pdf`/`pd` + literal evidence.
- **No INDEX anchors re-verified here:** CVar singleton `[0x14937e3d0]` + lazy-init `0x140fdae60`
  (agents 011/012), CPUID detectors `0x1404ffe80`/`0x14090d740`/`0x1405bdb10` (004/005/008), FName
  callee `0x141135e50` (011), UObjectGlobals cluster `0x14135d6e0` (017) — none occur in
  `0x1417722b8–0x14188ff0a`. The config-manager global here is `[0x1493aa300]`, a **different**
  global that successors must not conflate with `[0x14937e3d0]`.
- **`pdf` failed** ("Linear size differs too much from the bbsum") on `0x1417838f0`, `0x1417b6480`,
  `0x1418203f0` even after `af` — these are EH-try-rich merged functions; used `pd 70` fallback and
  trusted `.pdata` boundaries (same situation as agent_019's `0x141572620`).
- **Byte-scan junk excluded:** lea-target strings `` `GwA ``, `0LwA`, `pRwA`, `p0{A`, `0,{A`, `` `,hA ``,
  `P2{A`, ` 2qA`, `` `1{A ``, `/%+` etc. are unaligned mid-instruction decodes / vtable-adjacent data,
  not strings (241-function census counts only ≥4-char printable/UTF-16LE runs at exact targets;
  junk rows dropped from the verified table). The `\\xc4\\x16\\t` r2 annotations are import-thunk
  name artifacts (KERNEL32 CriticalSection imports), not literals.
- **241 string-bearing functions, 40 table-verified** (37 `pdf` + 3 `pd`); the rest are listed in the
  census paragraph as byte-scan-attributed with first strings only — their candidate identities are
  **not** proven and several `HTTP`-only rows (`0x141785480` etc.) are intentionally left generic.
- **No TAT.hpp names:** grep `BuildPatch|CurlHttp|HttpManager|AnalyticsET` in
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` = 0. This slice is engine Online/BuildPatch code, like
  wave-1 slices 004–019 (INDEX: "No gameplay names were provable… unnamed is the honest default").
- The `ParallelFor Task` clones at the slice tail (`0x14184a7a0`…`0x1418886f0`, 8+ rows) are template
  instantiations; which task type each wraps is unproven — grouped as one family row, not named
  per-function.
- `0x1417e1ee0`'s lea target r2 prints as symbol `__DumpTempAllocsToFile_TempAlloc_…` — that is r2's
  demangling of adjacent binary data, quoted for honesty; the candidate name rests on the
  `BuildPatchManifest` + `/Script/BuildPatchServices` literals and the lazy-CDO guard shape, not on
  that symbol.
