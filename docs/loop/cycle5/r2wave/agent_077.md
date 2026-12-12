# agent_077 — slice 0x1455f54a3 .. 0x1457130f5 (wave 4)

Binary: `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (read-only r2, no Ghidra, no `aaa`).

## Census (coordinator `.pdata` method, INDEX wave-1 update)

- `aa` seeds in slice (aflj.json): **0**.
- `.pdata` nonzero begins in slice: **4,621**.
- After chained-chunk merge (split when prev-byte is `0xcc`/`0xc3`, per agents 020/023): **2,666 functions**.
- Size histogram (merged): `<32`: 120 · `32–99`: 687 · `100–299`: 894 · `300–999`: 719 · `>=1000`: 246.
- Exact-size runs (merged): `47B ×230`, `174B ×52`, `55B ×24`, `53B ×20`, `34B ×18`, `88B ×18`, `232B ×16`, `180B ×12`, `171B ×8`.
  **Size ≠ family** (see negatives): 47B and 174B runs each contain ≥2 unrelated shapes.
- Straddlers (handed off, not tabled):
  - In: `0x1455f535b → 0x1455f5823` — owner agent_076. Its cold post-`ret` chunk at `0x1455f5823`
    (`lea rdx,"r.HLOD 0"` / `"r.Streaming.SyncStatesWhenBlocking=1"`) is a merge over-split artifact; do not table as a function.
  - Out: `0x145712690 → 0x145713356` — begins in this slice, ends past `0x1457130f5`; handed to agent_078.

## Tabled rows (r2 `af`/`pdf`/`pd 40` verified)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x145600070 | 232 | TLS `gs:[0x58]`+`0xfa4`, guard `[0x149698c88]`, `call 0x146e75e6c/0x146e75dac/0x146e75e00`, two `call 0x14102a740`, `call 0x1410340d0` | UTF-16LE `ConditionGroupQueryDisplayName_Actor`, `MovieGraph`, `Actor` | TLS-guarded lazy MovieGraph FName/FText-pair registration | Med |
| 0x145600160 | 232 | byte-clone of above (guard `[0x149698e88]`, len 0x29) | `ConditionGroupQueryDisplayName_ActorLayer`, `MovieGraph`, `Actor Layer` | same family, ActorLayer variant | Med |
| 0x145601be0 | 180 | TLS `0xfa4`, guard `[0x149698e70]`, calls `0x1411285c0`,`0x14149d680`,`0x1414c5bd0`, tail `0x146e75e00` | `LevelEditor.Tabs.DataLayers` | TLS-guarded lazy registration (LevelEditor tab) | Med |
| 0x145600f50 | 47 | `lea r9,"UMovieGraphVideoOutputNode::GetFilenameExtension"`, `call 0x1410b0fb0` (pure-virtual stub idiom) | `UMovieGraphVideoOutputNode::GetFilenameExtension`, `Pure virtual not implemented (%s)`, path `…/MovieRenderPipelineCore/Public/Graph/Nodes/MovieGra…` | `UMovieGraphVideoOutputNode::GetFilenameExtension` pure-virtual stub | High |
| 0x145614840 | 47 | `mov rax,[0x1496990b0]; test; jne ret; lea rcx,[0x1496990b0]; lea rdx,[0x148361740]; call 0x141350320` | none resolved (rdx = .rdata descriptor, raw qword `0x0145616480`) | 47B lazy getter via `0x141350320` (INDEX family) | High (shape) |
| 0x145614870 | 47 | same shape, global `[0x149699400]`, `rdx=[0x1492deb20]`, `call 0x1413508e0` | none | 47B lazy getter via `0x1413508e0` (INDEX family) | High (shape) |
| 0x145614790 | 174 | `call 0x1412243b0`, class-size imm `0xe0`, package/module args on stack | UTF-16LE `MoviePipelinePrimaryConfig`, `/Script/MovieRenderPipelineCore`, `Engine` | UClass registrar for `UMoviePipelinePrimaryConfig` (size 0xe0) | High |
| 0x145614970 | 174 | same shape, imm `0x130` | `MoviePipelinePythonHostExecutor`, `/Script/MovieRenderPipelineCore`, `Engine` | UClass registrar for `UMoviePipelinePythonHostExecutor` (size 0x130) | High |
| 0x1455fd0f0 | 174 | **counterexample**: `mov ecx,0x90; call 0x14512d210`, then zero-fill 0x90-byte alloc | none | alloc+zero-init helper, **not** UClass (size≠family) | Med |
| 0x145610150 | 173 | stack-cookie `[0x149345ec0]`, zero-init 0x50-byte local struct, `call 0x1455fbb90`, `call 0x141233e10` | none in head | zero-init-struct + `0x1455fbb90` helper family | Med |
| 0x145607070 | 184 | same zero-init shape, `call 0x1455fbb90`, `call 0x1412202b0`, byte `[rax+0x21]/[rax+0x23]` | none in head | same `0x1455fbb90` family | Med |
| 0x145607b00 | 174 | same zero-init shape, `call 0x1455fbb90` | none in head | same family — **not** UClass registrar despite 174B | Med |
| 0x145601160 | 725 | FString-ish temp calls `0x1410ffb80`,`0x1410f1430`, string keys via `0x140fa3b10` | `project_dir`, `unreal/project_dir` | path/key builder over project dir | Med |
| 0x145600f80 | 466 | `call 0x14564f4e0`, byte `[rdi+0xa9]`, `call 0x1412565c0`, key via `0x140fa3b10`, `call 0x140fdfd30` | `shutter_timing` | MovieGraph node param getter (`shutter_timing`) | Med |
| 0x145602450 | 463 | `call 0x1455d62a0` guard, array walk `[rsp+0x30]/[rsp+0x38]`, per-elem `call 0x145650770/0x145650740` | none in head | collection walker over `0x1455d6c60` result | Low |
| 0x1455f5e50 | 219 | hash-table probe: `[rcx+0x3f8..0x42c]`, `dec/and`, `-1` sentinel chain | none | open-addressing hash lookup helper | Med |
| 0x145619190 | 153 | hash probe variant: `[rcx+0x34/0x38/0x40/0x48]`, stride `0xd0`, `call 0x144d48b70` predicate | none | hash-table find with key predicate | Med |
| 0x1455f6670 | 1645 | vcalls `[rax+0x310]`,`[rax+0x18]`,`[rax+0x198]`,`[rax+0x820]`; float lerp/clamp loops over `[rsi+0x690]` array; `call 0x145615b70`,`0x145615c50`,`0x145629370` | none in head | heavy float-array interpolation routine (MovieGraph eval?) | Low |
| 0x1455f5b60 | 737 | vcalls via `[rcx+0x98]`/`[rcx+0x310]` fields, `[rax+0xf8]` lookups, `call 0x145615ac0`,`0x145629370` | none in head | graph-node traversal sibling of `0x1455f6670` | Low |
| 0x1455fd1a0 | 4498 | stack cookie, zero-init out-struct (`[rdx+0x2c]=0x80, [rdx+0x30]=-1`), `call 0x145616560` (174B registrar in-slice), `call 0x141229280` | none in head | large MoviePipeline graph builder | Low |
| 0x1455fe340 | 3074 | cookie, `call 0x1455ec870`, keys via `0x140fa3b10` | `FrameRate` | config/settings reader (`FrameRate` key) | Med |
| 0x1456b4840 | 6820 | byte-tag switch (`cmp bpl,7`), bit-tests `[rdi+0x30]` | none in head | large tagged-union/dispatch routine | Low |
| 0x1456c6910 | 6988 | cookie, many stack slots from `[rbp+0x100..0x110]`, byte `[rax+3]` tag | none in head | large deserializer/dispatch routine | Low |
| 0x1456d5bf0 | 7974 | cookie, `mov edx,0x20`, `call 0x1456d4590` early | none in head | large routine (unnamed) | Low |
| 0x1457033b0 | 5677 | refcount-ish `[rcx+0x44]` dec, byte tag `cmp dil,0x85` | none in head | large tagged dispatch routine | Low |
| 0x14570d4e0 | 229 | flag masks `xor ecx,0xffe3f7ff; and ecx,0x3c0800`, mode strings | `s`, `w`, `a` | mode/open-flag decoder | Med |
| 0x1456884f0 | 174 | byte-table walk `[rbp+rbx]`, `cmp cl,0x80` | none | UTF-8-ish scanner — **not** UClass despite 174B | Med |

## Shared knowledge (reuse freely)

- **Slice theme = MovieRenderPipelineCore / MovieGraph**: pure-virtual stub at `0x145600f50`
  names its own source path `…/MovieScene/MovieRenderPipeline/Source/MovieRenderPipelineCore/Public/Graph/Nodes/MovieGra…`.
  UClass registrars via `0x1412243b0` (INDEX 174B family) in-slice use package `/Script/MovieRenderPipelineCore`, module `Engine`.
- **232B TLS-guarded pair registration** (×16): TLS token `0xfa4` (`gs:[0x58]`), guard globals in
  `0x149698xxx`, init tail calls `0x146e75e6c` → body → `0x146e75dac` (INDEX shared tail) → `0x146e75e00`;
  two string structs (len imm at `[rsp+0x28]`) through `0x14102a740`, then `0x1410340d0(rcx=out, rdx=cat, r8=name, r9=display)`.
  Examples: `0x145600070` (`…_Actor`/`Actor`), `0x145600160` (`…_ActorLayer`/`Actor Layer`). UTF-16LE strings — invisible in ASCII `strings.txt`; r2 `pd`/`python` utf16 decode is the evidence.
- **47B lazy getters ×230** (dense run `0x145614840..0x1456174f0`): two callee subfamilies —
  `0x141350320` with rdx = .rdata descriptor (e.g. `[0x148361740]`, `0x14836…`, raw pointer-like qword, not a plain string),
  and `0x1413508e0` with rdx = .data slot (`0x1492deb20`, `0x1492deb60`, …). Globals cluster `0x149699xxx`. (INDEX: 47B lazy-getter callees `0x141350320/5e0/8e0/d60`.)
- **`0x1455fbb90` zero-init helper family** (~171–184B, e.g. `0x145610150`, `0x145607070`, `0x145607b00`):
  cookie `[0x149345ec0]`, zero a ~0x50-byte stack struct, `call 0x1455fbb90`, branch on its bool result.
  Also consumed by `0x145619190`-adjacent code via `0x145629370`.
- **In-slice callees worth indexing**: `0x145616560` (174B, called by `0x1455fd1a0`), `0x145615ac0/b70/c50`
  (174B each, called by graph traversal), `0x145619bd0`, `0x145619cc0`, `0x145643010/40` (referenced as ctor-ish args in registrars).

## Honest negatives

- `grep MoviePipeline|UMovieGraph|MovieGraph tools/ue4ss/output/CXXHeaderDump/TAT.hpp` → **no hits**
  (dump is BP headers, 14,341 lines; C++ Movie* classes absent). Class names above rest on in-body UTF-16LE string evidence only.
- Size≠family proven in-slice: 47B `0x145600f50` is a pure-virtual stub, not a lazy getter;
  174B `0x1455fd0f0` (alloc+zero), `0x145607b00` (`0x1455fbb90` family), `0x1456884f0` (byte scanner) are not UClass registrars.
- `pd` at `0x14565bb20` decodes as garbage — mid-function bytes, not a verified entry; left untabled.
- Large bodies (`0x1456b4840`, `0x1456c6910`, `0x1456d5bf0`, `0x1457033b0`) verified as real entries (prologue+cookie) but **unnamed** — head-only evidence, no strings in first 40 insns.
- First merged begin `0x1455f5823` is the cold chunk of straddler `0x1455f535b` (agent_076), not an own function — merge over-split noted for coordinator.
