# agent_088 — slice 0x14623cc28..0x14635a87a (wave 5, final)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method: `.pdata` enumerate (VA 0x149713000, fileoff 0x936d200, size 0x5d4c00, 12B records;
begins are RVAs, VA = 0x140000000+RVA), merge chained chunks splitting on prev-byte
0xcc/0xc3, r2 `af`+`pd` verify (3 batches, `timeout 120 r2 -q -e scr.color=0`, 36 heads).
**0 aa-seeds in slice** (aflj.json ∩ slice = ∅).

## Census

- Raw `.pdata` begins in slice: **5,459**
- **cc/c3-split merged: 3,072 functions** (307 splits on prev-byte 0xcc/0xc3)
- Size histogram: <0x20 ×135, 0x20–0x7f ×1,181, 0x80–0x1ff ×1,182,
  0x200–0x7ff ×493, ≥0x800 ×81. Largest: `0x14628d350` (12,833 B).
- Straddle-in (agent_087 owns): `0x14623caae` → 0x14623cd07
- Straddle-out (hand to agent_089): `0x14635a860` → 0x14635a8c0
- Exact-size families (merged): 47 B ×328, 55 B ×93, 166 B ×12, 174 B ×127, 328 B ×1.
- `lea 0x146fdb068` (vtable-stamp) ctor pattern in **57 functions**.

## Family identification (evidence-backed)

Three phases, by rip-relative `lea` string census (112 distinct printable/wide
targets slice-wide) + `pd` heads:

1. **0x14623cd10–~0x14626xxxx LiveLinkInterface** — header-path asserts
   (`LiveLinkRole.h`, `LiveLinkController.h`, `LiveLinkSubjectRemapper.h`, …,
   `.rdata` 0x148682f40–0x148685180) and `ILiveLinkSubject_*` strings.
2. **~0x146268ba0–~0x14631xxxx Interchange import/editor** — `IESNA:LM-63-1995/2002`
   light profiles, `InterchangeTexturePayloadInterface.h`, `ImageWrapper`,
   `TexturePipeline`/`MeshPipeline`/`MaterialPipeline`, FBX-icon and
   `SInterchangeGenericAsset*ConflictWidget` strings (.rdata 0x14868xxxx–0x1486axxxx).
3. **~0x1462dxxxx–0x14635a87a Slate widgets + LiveLink editor** — `STextBlock`
   (×21 lea), `SHorizontalBox`, `SBox`, `SBorder`, `SListView<…>`, `STableRow<…>`,
   `SListViewPinnedRowWidget`, then LiveLink message-bus/subject strings
   (`LiveLinkClient_GetSubjectData`, `SLiveLinkMessageBusSourceFactory`,
   `SProviderPollRow`, .rdata 0x1486bxxxx).

No gameplay (`TAT.hpp`) names provable: `grep LiveLinkCameraRole|SLiveLink|SProviderPollRow`
in `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` = no hits. Candidates are descriptive.

## Verified table (r2 af+pd heads, 15–35 insns each; size = cc/c3-split merged .pdata span)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x14623cd10 | 213 | `sub rsp,0x48`; null-test rdx; `call 0x1413565e0`; `[rax+8]` count, fallback `lea rdx,[0x146fd9b80]`; `call 0x140fa2d40`; global `[0x14931a4a0]` | — | unnamed early-slice body | low |
| 0x14623cdf0 | 1115 | MSVC prologue push rbp/r12–r15, `lea rbp,[rsp-0x37]`; `movups` pair copies via `call 0x140fa3680` ×2 | — | unnamed pair-copy body | low |
| 0x146252210 | 47 | lazy singleton head: `[0x1496c2350]` test; `lea rdx,[0x14931a290]`; `call 0x1413505e0`; reload+ret | — | 47 B lazy getter (INDEX family; callee `0x1413505e0` here) | **high (shape)** |
| 0x146258240 | 174 | INDEX 174 B shape: guard `[0x1496c4078]`; arg block on stack; `lea rdx,"LiveLinkCameraRole"`, `lea rcx,"/Script/LiveLinkInterface"`, `"Engine"`; `call 0x1412243b0` | `LiveLinkCameraRole`; `/Script/LiveLinkInterface`; `Engine` | UClass lazy registration for `ULiveLinkCameraRole` | **high** |
| 0x14625f7f0 | 879* | *chunk head (no prologue: `mov rax,[rdi]`; vcall `[rax+0x98]`, `[rdx+0x20]`; `call 0x141224190`, `0x141372ae0`, vcall `[rax+0x40]`) | `ILiveLinkSubject_InvalidRequestedRole` / `_HasValidFrameSnapshot` / `_CantTranslate` / `_InvalidRole` (inside span) | ILiveLinkSubject dispatch/validate chunk | med (strings) / low (entry) |
| 0x14625fcb0 | 42 | pure-virtual stub: `lea r9,"ULiveLinkRole::GetBlueprintDataStruct"`, `edx=0x18`, `lea r8,"Pure virtual not implemented (%s)"`, `lea rcx,LiveLinkRole.h`; `call 0x1410b0fb0`; `xor eax,eax` ret | as evidence | `ULiveLinkRole::GetBlueprintDataStruct` pure-virtual stub | **high** |
| 0x1462606e0 | 56 | same stub shape: `r9="ULiveLinkController::GetRole"`, `edx=0x1a`, rcx=`LiveLinkController.h`; `call 0x1410b0fb0`; zeroes `[rbx]` out-param | as evidence | `ULiveLinkController::GetRole` pure-virtual stub | **high** |
| 0x146268ba0 | 1892 | cookie `[0x149345ec0]`; `lea rdx,"VersionError"` → `call 0x140fa47a0`; CRLF (`0xd/0xa`) skip loop; EH try | `IESNA:LM-63-1995`, `IESNA91`, `IESNA:LM-63-2002`, `TILT=NONE`, `TILT=` (inside span) | IESNA light-profile text parser | med |
| 0x14626d260 | 184 | ctor stamp: `lea rax,[0x146fdb068]` → `[rcx]`, then overwritten `lea rax,[0x14868d128]`; copies `[rdx+0x10..0x28]`→`[rcx+…]`; `lock inc dword [rax+8]` refcount; stride-0x30 loop `call 0x140fa3680` | vtable 0x14868d128 (via 0x146fdb068 stamp) | copy-ctor, shared-ptr array element (0x30 stride) | med (shape) |
| 0x146277510 | 53 | pure-virtual stub: `r9="IInterchangeTexturePayloadInterface::GetTexturePayloadData"`, `edx=0x29`, rcx=`InterchangeTexturePayloadInterface.h`; `call 0x1410b0fb0`; `mov byte [rbx+0x38],0` | as evidence | `IInterchangeTexturePayloadInterface::GetTexturePayloadData` stub | **high** |
| 0x14628b760 | 4529 | cookie; guard `[0x1495ee5b8]`; walks `[rdx+0x188]` array stride 0x20 by `[rdx+0x190]` count; zero-init local record (`0x80`/`-1` fields) | `Successful.`; `[Failed] Input File Not Found.`; `[Failed] Parsing error.`; `[Failed] Unsupported Extension Found.` | Interchange import-result reporter / payload validator | med |
| 0x14628d350 | 12833 | largest in slice; cookie; `lea rbp,[r11-0x818]`, frame 0x908; `call 0x140fa3680`+`0x1410f4d00` test on `[rcx+0x30]+0x28` copy; EH try-blocks | — (head 25 insns) | unnamed largest body (Interchange phase by address) | low |
| 0x1462a3f00 | 1254 | cookie; `lea rdx,"ImageWrapper"`, `r8d=1`, `call 0x1411285c0`; then `0x14110d4e0`/`0x14110eae0` chain on `[r8]`/`[r8+8]` pair | `ImageWrapper` | Interchange ImageWrapper node builder | med |
| 0x1462bc240 | 1328 | cookie; flag merge: `movzx` bytes `[rdx+0x28]`,`[rcx+0xf0]`,`[rsi+0xfe]` and/or; `call 0x145a40d60`, `0x14150cfe0` | `C:\…\Engine\Public\TextureResource.h` (inside span) | texture-resource flag/build helper | low-med |
| 0x1462c4cb0 | 314 | `[rcx]` null-test; `call 0x1413554e0` + `0x146149020` (prev-slice); vptr `lea rax,[0x1486a5848]`→`[rdi]`; `[rdi+0x158]=1`, `[rdi+0x1d8]=1`; zero-fill `+0x148..0x190`; `lea rdx,"TexturePipeline"` | `TexturePipeline` | `UInterchangeTexturePipeline`-style ctor (placement-init, vtable 0x1486a5848) | med-high |
| 0x1462c9e00 | 927 | twin ctor shape: `call 0x1413554e0`/`0x146149020`; `[rdi+0x158]=0x100`, `[rdi+0x1a0]=1.0f`, vptr 0x1486a4918; zero-fill `+0x148..0x1e8` | `MeshPipeline`; `AnimationPipeline`; `MaterialPipeline`; `CommonMeshesProperties`; `CommonSkeletalMeshesAndAnimationsProperties` (inside span) | Interchange generic-asset pipeline ctor | med |
| 0x1462d6ec0 | 3576 | cookie, huge frame 0xf10; shared-ptr assign `[rdx+0x1a8/0x1b0]`→`[rcx+0x380/0x388]` with `lock inc [rax+8]`; `movups` swap | `SHorizontalBox`; `SVerticalBox`; `SImage`; `SExpanderArrow`; `FBXIcon.ReimportCompareAdd/Removed` | Slate widget builder (Interchange compare/reimport UI) | med |
| 0x1462da0b0 | 4618 | `__chkstk 0x146e757c0` frame 0x1240; cookie; shared-ptr lock-inc on `[r8]`/`[r8+8]` | `NoBrush`; `SOverlay`; `ListView.PinnedItemShadow`; `SImage`; `AssetRegistry` (inside span) | Slate list/overlay widget builder | low-med |
| 0x1462dbda0 | 7599 | `__chkstk` frame 0x34b0; `lea rax,"ConstructSkeletonComparison_SkeletonStatus"` len 0x2a; `call 0x14102a740`; `lea rax,"SInterchangeGenericAssetSkeletonConflictWidget"` | `SInterchangeGenericAssetSkeletonConflictWidget`; `ToolPanel.GroupBorder/DarkGroupBorder`; `STreeView<…FSkeletonJoint>`; `SListView<TSharedPtr<FString>>` | skeleton-conflict comparison widget builder | med-high |
| 0x1462ddb50 | 7018 | `__chkstk` frame 0x3090; count `[rcx+0x280]` loop guard; EH | `SListView<TSharedPtr<FString>>`; `ToolPanel.*Border`; `NoBorder`; `SSeparator` | Interchange conflict/list widget builder | med |
| 0x1462d7cc0 | 4997 | `__chkstk` frame 0x1be0; copies `[rbx+0x1a8..0x1d8]`→`[r13+0x278..0x2a8]` via `0x141099100`/`0x1411a78e0` ×3 | `STextBlock`; `SBox`; `SButton`; `SHeaderRow`; `SListView<TSharedPtr<FListItem>>` | Slate row/header widget copy-build | low-med |
| 0x1462fd2e0 | 1446 | array search: `[rcx+0x278]`/`[rcx+0x280]` count<<4 end-ptr; element cmp `[rbx]` vs `[r8]` | `STableRow<TSharedPtr<FString> >` (inside span) | table-row lookup/builder | med |
| 0x1462efef0 | 1106 | `rcx+0x5b0` → `call 0x14165f0e0`; null → vcall via `[rax+0x2b8]` | `SListViewPinnedRowWidget` (inside span) | pinned-row widget builder | low-med |
| 0x1462d9050 | 4187 | `__chkstk` frame 0x1680; `[rcx+0x2a0]=0x101`; copies `[rdx+0x1a8/0x1b8/0x1c8]` fields via `0x14163a220` | `SHorizontalBox`; `SVerticalBox`; `SSplitter`; `STextBlock`; `SBox`; `SButton`; `SBorder` | Slate splitter/box widget builder | med |
| 0x146315580 | 73 | `[rcx]` object; `call 0x14625dcb0` init; vptr 0x1486b9700; `lea rdx,"Root"`, `lea rcx,[rbx+0x28]`, `call 0x1411285c0` | `Root` | tree-node "Root" init (LiveLink editor phase) | med |
| 0x146319240 | 566 | vptr 0x1486b3890; `call 0x14512d210` alloc 0x160 → `call 0x146319aa0` ctor → `[rdi+8]`; `InitializeCriticalSection`+`SetCriticalSectionSpinCount(0xfa0)` on `[rdi+0x20]` | `__Internal_AllSubjects_Update` (inside span) | LiveLink all-subjects updater ctor (critical-section holder) | med |
| 0x14631b020 | 269 | vptr 0x1486b5158; `lea rdx,"TimeManagement"` → `call 0x1411285c0`, `0x14110dbc0`; vcall `[rdx+0x40]`; array walk `[rax+0x18]+[rax+0x20]*8` | `TimeManagement` | LiveLink TimeManagement category/provider init | med |
| 0x146320210 | 613 | `call 0x146319210` (prev func); alloc 0x30 via `0x140fa9f10`; vtable-ish `lea rax,[0x1470c7198]` → `[rbx+8]` | `SLiveLinkMessageBusSourceFactory` (inside span); 0x1470c7198 stamp | LiveLink message-bus source-factory builder | med |
| 0x1463246b0 | 3973 | `__chkstk` frame 0x13a0; field-range compare `[rdx+0x1a8]` vs `[rcx+0x2a8]`; element loop | `LiveLink`; `SHeaderRow`; `SListView<TSharedPtr<FLiveLinkSource>>` (inside span) | LiveLink source list-view widget builder | med |
| 0x1463290a0 | 385* | *chunk head (no prologue): TLS `gs:[0x58]` token `0xfa4`, guards `[0x1496cabd0]`/`[0x1496cabc0]`; `call 0x141137ca0` on `[rdi+0x138]`; FString free `0x140fffa60` | `LiveLinkSubject_InvalidDesiredRole` / `_CantTranslate` / `_InvalidRole` / `_EvalutationSceneTime` / `_EvalutationWorldTime` (inside span) | LiveLinkSubject validity-check chunk (TLS-guarded lazy names) | med (strings) / low (entry) |
| 0x146331ea0 | 106 | textbook TLS lazy-name getter: `gs:[0x58]`+`0xfa4`, guard `[0x1496caa70]`; slow path `call 0x146e75e6c`; `lea rdx,"LiveLinkClient_GetSubjectData"`, `lea rcx,[0x1496caa68]`; `call 0x1411285c0`; `call 0x146e75e00` | `LiveLinkClient_GetSubjectData` | lazy FName/text getter `LiveLinkClient_GetSubjectData` (template for the ×N siblings at 0x146331f10/0x146331f80/0x146332410) | **high** |
| 0x146336a00 | 582 | `[rbx+0x38]` subject null-test; vcalls `[rax+0x1c0]`/`[rax+0x1e0]`; TLS `0xfa4` guards `[0x1496cacd0]`… | `ULiveLinkTimeSynchronizationSource_DisabledSubject` / `_VirtualSubject` / `_InvalidTimeMode` / `_InvalidSettings` (inside span) | time-sync source evaluation | med |
| 0x146337b50 | 593 | `call 0x1462c9910` (in-slice); shared-ptr double `lock inc [rsi+8]`; `[rbp+0x1a8]` assign | `SProviderPollRow` (inside span) | provider-poll row builder | med |
| 0x146343078 | 67* | *chunk head (mid-func block): `lea rcx,[0x1496cab70]`; `call 0x146e75e6c`; guard vs −1; `lea rdx,"LiveLinkSubject_NoCurrentFrameTime"`, `call 0x1411285c0`, `call 0x146e75e00`; jmp back 0x146342f4d | `LiveLinkSubject_NoCurrentFrameTime` | TLS lazy-name block inside larger LiveLinkSubject check | med (strings) / low (entry) |
| 0x14635a130 | 642 | frame 0x70; `[rcx+0xa8]` null-test; hash-ish `not`/`xor` of `[rsi]`/`[rsi+4]`/`[rsi+8]` dwords → `call 0x142ea69a0`; index<<5 table | — | unnamed hash-lookup body (tail of slice) | low |
| 0x14635a3c0 | 1172 | cookie; array walk `[rcx+0x28]` + count `[rcx+0x30]`×0x58 stride; per-element `[r14+8]`/`[r14+0x10]` | — | unnamed array-iteration body | low |

## Shared knowledge (reuse freely)

- **Slice phases** (by `lea`-string census, not size): LiveLinkInterface
  (0x14623cd10–~0x14626xxxx) → Interchange import/editor including IESNA parser
  `0x146268ba0` (~0x14626xxxx–0x14631xxxx) → Slate widgets + LiveLink editor
  (~0x1462dxxxx–end). No CVar/fn-quintet/cpu/cpuid anchors verified in any head.
- **Pure-virtual stub template** (INDEX `0x1410b0fb0` reuse): `r9`=fn name,
  `edx`=line, `r8`="Pure virtual not implemented (%s)" @0x147011fa0, `rcx`=header
  path; e.g. `0x14625fcb0` (42 B), `0x1462606e0` (56 B), `0x146277510` (53 B) —
  names are proven by the `r9` lea alone.
- **TLS lazy-name getter template** (token `0xfa4` via `gs:[0x58]` + slot
  `[0x149711fd8]`, INDEX reuse): guard dword vs TLS value; slow path
  `call 0x146e75e6c` → `call 0x1411285c0` (name lea + global-8) →
  `call 0x146e75e00`. Canonical: `0x146331ea0` (106 B, `LiveLinkClient_GetSubjectData`);
  siblings at `0x146331f10`, `0x146331f80`, `0x146332410`, `0x14633a2e0`, `0x14633a9ae`.
- **174 B UClass** `0x146258240`: `LiveLinkCameraRole` / `/Script/LiveLinkInterface`
  / `"Engine"` @0x1470060a8 via `0x1412243b0` — reuse for the other 126 × 174 B rows.
- **47 B lazy getters** here key on `0x1413505e0` (e.g. `0x146252210`,
  global `[0x1496c2350]`, descriptor `[0x14931a290]`), not only `0x141350320`.
- **`__chkstk 0x146e757c0` ×6 funcs** (byte-scan): `0x1462da0b0`, `0x1462dbda0`,
  `0x1462ddb50`, `0x1462d7cc0`, `0x1462d9050`, `0x1463246b0` — all Slate-builder giants.
- **0x146fdb068-stamp ctors ×57 funcs**: `lea rax,[0x146fdb068]`→`[rcx]` then a real
  vptr overwrite (e.g. `0x14626d260` → 0x14868d128); size≠family — do not key on it.
- **Callee census** (E8 byte-scan over merged spans, indicative): `0x140fffa60`
  ×4202/844 funcs; `0x141137ca0` ×407; `0x14125b8c0` ×339/184; `0x141368d90`+`0x141368dc0`
  ×170 each (travel-VM targets, R2_ANCHORS); `0x1412243b0` ×144; `0x141350320` ×140,
  `0x1413508e0` ×82, `0x141350d60` ×67, `0x1413505e0` ×24; `0x141357390` ×91/83;
  `0x146e75dac` ×40; `0x1410b0fb0` ×23; `0x140fd5fa0` only ×12/4 funcs (not a
  shader-param slice).
- **Chunk-head caution**: `0x14625f7f0`, `0x1463290a0`, `0x146343078` are `.pdata`
  begins with no prologue — interior blocks of larger bodies; strings inside are
  proven, entry identity is not. Owners of the containing bodies will differ.

## Honest negatives

- No `TAT.hpp` gameplay names provable (grep empty for the string-evidenced
  LiveLink/Slate names above — these are engine/editor, unreflected types).
- Heads-only verification: bodies beyond ~35 insns (incl. the 12,833 B
  `0x14628d350` and Slate builders) are family-identified by lea strings, not
  decompiled; candidate names beyond the pure-virtual/174 B/TLS templates are
  descriptive, confidence ≤ med.
- Wide-string check limited to r2 `pd` lea resolution on verified heads;
  slice-wide UTF-16LE sweep not re-run (strings.txt is ASCII-only per INDEX).
- `0x146268ba0` IESNA strings sit deep inside the span (head shows
  `VersionError` + CRLF loop) — parser identification is med, not high.
