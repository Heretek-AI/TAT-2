# agent_086 — slice 0x146001385..0x14611efd7 (wave 5, final)

Binary: "/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
Method: `.pdata` enumerate (RVA records; VA = 0x140000000+RVA; section fileoff
0x936d200), merge chained chunks splitting on prev-byte 0xcc/0xc3, r2
`af`+`pd` verify (never `aaa`/`-w`). **0 aa-seeds in slice** (aflj.json ∩ slice = ∅).

## Census

- Raw `.pdata` begins in slice: **5,674**
- Blind-merged (prev.end==begin): **2,971 functions** beginning in slice
- **cc/c3-split merged: 3,263 functions** beginning in slice
  (overlapping set incl. straddle-in: 2411 chained merges, 284 c3 splits, 8 cc splits)
- Size histogram (cc/c3-split): <32B ×100, 32–63 ×945, 64–127 ×486,
  128–255 ×720, 256–511 ×480, 512–1k ×323, 1k–4k ×186, >4k ×23
- Straddle-in (agent_085 owns): `0x146000f3a` (record ends 0x14600196b)
- Straddle-out (hand to agent_087): `0x14611efb0` (209B split, ends 0x14611f081)
- **c3-split caution (verified here):** most c3 splits are *not* new functions.
  `0x146001f79` (prev 0xc3) is the second path of `0x146001f10` (af = 308B =
  105+203); `0x1460e6bdf` is the cold chunk of `0x1460e5330` (af 8947B =
  6319+2628, jmp/call patterns continuous); `0x1460431b4` is an unaligned
  interior chunk (`jmp 0x146042e46` back into its owner). True-entry count is
  nearer the blind-merge 2,971 than the cc/c3-split 3,263. Table sizes below
  are r2 `af` sizes where verified (split-merged size noted when different).

## Family identification (evidence-backed)

Slice is plugin/third-party heavy, in roughly this order:

- **ImGui / ImPlot + TTF parsing** (~0x146001f10–0x146039xxx): context global
  `[0x1496b4f58]` referenced ×434 (rip-relative `mov reg,[...]` byte scan);
  "Missing EndTable()/EndTabBar()/EndMultiSelect()", "DockSpace/DockNode",
  "[imgui-error] … ImPlot::CreateContext()", CRC32-style ID hash loop over
  0x1485aafd0 table at 0x146015cd0. Font table tags `cmap/loca/head/glyf`
  via helper 0x146039270 at 0x146036c80.
- **UE UClass registration clusters**: canonical 174B stubs calling
  `0x1412243b0` (INDEX anchor) — **135 verified** in slice (174B + call at
  +0x9d), interleaved with **479 47B lazy getters** calling the INDEX
  47B-callee family (0x1413508e0 ×180, 0x141350320 ×165, 0x141350d60 ×90,
  0x1413505e0 ×32, 0x141350bd0 ×12). Examples below.
- **DynamicIvyGen / WwiseNiagara / ACLPlugin** (~0x14603d5f0–0x14604dxxx),
  then **GameplayCameras / TemplateSequence / camera-rig & sequencer**
  (~0x146065xxx–0x1460e2xxx), **OodleNetwork** (~0x1460e2db0–0x1460e7xxx),
  glTF-ish importer strings (`2.0`, `gltf`, `GL Transmission Format (Binary)`)
  near 0x14610bxxx, and world-stat names at 0x146119e70.
- No `TAT.hpp` names were provable: grep of
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` for DynamicIvyGen, Ivy,
  WwiseNiagara, ACLPlugin, OodleNetwork, CameraRig returned **no hits**.
  Names below rest on in-body wide-string literals + the 174B stub shape.

## Verified table (r2 af+pd heads, 20–50 insns each)

| addr | size | evidence | strings | candidate | conf |
|---|---|---|---|---|---|
| 0x146001f10 | 308 (af; 105+203 split) | `[r8+8]==1` path sets `[rbx+0xcd]\|=4`; else loops `[rsi+0x10]` items test 0x200000 flag; ctx `[0x1496b4f58]`; call 0x146011010 | `*Missing Text*` @0x1485ab7d8 | ImGui missing-text/item helper | med (family) |
| 0x146002750 | 1188 | arg1+0x2770 dock tree walk; cdq/sar halving; calls 0x146035b40 ×2 | `[%s][Data]\n`, `DockSpace`, `DockNode `, ` Parent=0x%08X SizeRef=%d,%d` | ImGui dock-node debug-print | med-high |
| 0x1460022f0 | 1070 | whitespace-skip then `strncmp` vs literals, 20-var frame | `DockNode`, `DockSpace`, `ID=0x%08X%n` | ImGui dock `(de)serialization parser | med |
| 0x146005ad0 | 637 | ctx `[0x1496b4f58]`; checks `[rdi+0x150c/0x110/0x2949]`; calls 0x145ff2680 gate | `Programmer error: %d visible items with conflicting ID!`, `Empty label e.g. Button("")…`, `Item Picker` | ImGui ID-conflict debug overlay | **high (shape)** |
| 0x146005f30 | 1162 | walks ctx lists `[rbx+0x2380/0x23e8/0x24a0]` vs `[rbx+0x14b8]`; calls 0x146005d50 (error) + EndTable/EndTabBar closers | `Missing EndTable()`, `Missing EndTabBar()`, `Missing EndMultiSelect()` | ImGui missing-End* checker (called from 0x146002ce0) | **high** |
| 0x146007aa0 | 490 (af; split 479) | secondary ctx `[0x1496b4f60]` null check; error-report gated by `[rbx+0x290c]` bit0 | `[imgui-error] (current settings: Assert=%d, Log=%d, Tooltip=%d)\n`, `No current context. Did you call ImPlot::CreateContext()…?` | ImGui/ImPlot error-context reporter | med-high |
| 0x14600ed70 | 1978 | 153-var frame; long immediates block 0xffb0724c, 0xff5284dd… (ARGB palette); zero `[rbx+0x58/0x620/0x628]` | `Deep`, `Dark`, `Pastel` (interior) | ImGui style-color preset initializer | med |
| 0x146015cd0 | 783 | comiss vs 0.1f `[0x1470c26d8]`; CRC32 ID-hash loop (`xor ecx,[r11+rdx*4]`, table 0x1485aafd0) + `not ecx`, call 0x146007250 | `#NavWindowingOverlay` | ImGui nav-windowing overlay window init | med-high |
| 0x146016140 | 4851 | ctx `[0x1496b4f58]`; iterates `[rbp+0x2800]` stride 0x20, type==7 entries; xmm6–9 saves | `NewFrame(): ClearActiveID() because it isn't marked alive anymore!\n`, `HoveredId: 0x%08X`, `Press ESC to abort picking.` (interior) | ImGui NewFrame / ID-registry core | med |
| 0x146033bf0 | 1038 | walks `[rcx+0x1460]` array count `[rcx+0x1458]` stride 8; flag 0x100 test; `[rbx+0x308]` index | `[%s][%s]\n`, `IsChild=1\n`, `Size=%d,%d\n`, `Pos=%i,%i` (interior) | ImGui window/table debug-print walker | med |
| 0x146036c80 | 1265 | stores buf/len at `[rcx+8/0x10]`; repeated tag lookup calls 0x146039270 storing offsets `[rdi+0x18/0x1c…]` | `cmap`, `loca`, `head`, `glyf` | TTF font-face table-directory parser (stb_truetype-style) | med-high |
| 0x14603d5f0 | 174 | canonical 174B stub; lazy guard `[0x1496b6698]`; sets size dword 0x3b0; call 0x1412243b0 | `/Script/DynamicIvyGen`, `MainIvyGen`, `Engine` | Z_Construct_UClass_… registration for `MainIvyGen` (DynamicIvyGen) | **high** |
| 0x14603d6a0 | 47 | lazy singleton guard `[0x1496b66a0]`; one call to 47B-callee family | (ptr 0x1485af5f0) | Z_Construct… lazy getter (DynamicIvyGen cluster) | high (shape) |
| 0x14603d7d0 | 1669 | base call 0x143333850; vptr `lea rax,[0x1485af800]` stored `[rsi]`; zeros fields +0x2b0..0x3a8; defaults 20.0f/60/1.0f/5.0f/100.0f | `Ivy Generator`, `Arrow Direction` (interior) | `UMainIvyGen` ctor | med-high |
| 0x146047b50 | 174 | canonical stub; guard `[0x1496b6708]`; size 0x60; call 0x1412243b0 | `/Script/WwiseNiagara`, `NiagaraDataInterfaceWwiseEvent`, `Engine` | UClass registration: NiagaraDataInterfaceWwiseEvent | **high** |
| 0x1460488f0 | 7702 | cookie `[0x149345ec0]`; builds descriptor struct; `movdqa xmm6,[0x146fddfb0]` | `Wwise Event Interface`, `Post Event`, `Position`, `Rotation`, `StartTime`, `Existing Audio Handle`, `Pause Audio` (interior) | Wwise Event Niagara data-interface / node builder | med |
| 0x14604ca20 | 174 | canonical stub; guard `[0x1496b6798]`; size 0x28; call 0x1412243b0 | `/Script/ACLPlugin`, `AnimCurveCompressionCodec_ACL`, `Engine` | UClass registration: AnimCurveCompressionCodec_ACL | **high** |
| 0x14604cbb0 | 174 | canonical stub; guard `[0x1496b6858]`; call 0x1412243b0 | `/Script/ACLPlugin`, `AnimBoneCompressionCodec_ACLBase` | UClass registration: AnimBoneCompressionCodec_ACLBase | **high** |
| 0x146066ef0 | 174 | canonical stub; guard `[0x1496b6920]`; call 0x1412243b0 | `/Script/TemplateSequence`, `CameraAnimationSpawnableSystem` | UClass registration: CameraAnimationSpawnableSystem | **high** |
| 0x14607bd80 | 174 | canonical stub; guard `[0x1496b6f28]`; call 0x1412243b0 | `/Script/GameplayCameras`, `BlendCameraNode` | UClass registration: BlendCameraNode | **high** |
| 0x14607d460 | 802 | builds packed immediate array (movups/movaps) then registers names | `Yaw`, `Pitch`, `Roll`, `Zoom`, `YawPitch`, `FreezeControlRotation`, `ControlRotation` | GameplayCameras control-rotation parameter registration | med-high |
| 0x14609a590 | 5156 | cookie; zero-inits large descriptor at `[rbp+0x190…0x348]`; EH try blocks | `InvalidInterfaceParameter`, `CameraRigAssetBuilder`, `Invalid interface parameter or target.`, `InterfaceParameterNameCollision` (interior) | CameraRig asset-builder validation/build | med |
| 0x1460a3eb0 | 16214 | float-heavy; `comiss/minss/maxss` clamp of xmm arg vs `[0x146fdc0d0]/[0x146ff0f84]`; test arg bytes `[rdx]/[rcx]` bit0 | — (none in head) | unnamed large float body (camera-math region) | low |
| 0x1460b1f50 | 7717 (af; split 7830) | cookie; call 0x1460bfe00 then 0x1412cf270 | `UnbuiltInnerCameraRig`, `CameraRigAssetBuilder`, `Can't expose inner camera rig parameter '{0}'…` (interior) | inner-camera-rig exposure/build | med |
| 0x1460c0380 | 1457 | cookie; call 0x140ff6340 + 0x1412aeb60; walks `[rsi+0x10]` stride 0x20 entries → `[rdx+0x60]` | `None`, `UnbuiltInterfaceParameter`, `CameraRigCameraNode`, `Camera rig interface parameter '{0}' was not built correctly on '{1}'.` | camera-rig interface-parameter build/check | med-high |
| 0x1460c0940 | 1457 | byte-twin of 0x1460c0380 (same size, same call sequence 0x140ff6340/0x1412aeb60, same interior strings by lea scan) | same as 0x1460c0380 | clone of 0x1460c0380 (repeated ×6: …0f00/14c0/1a80/2040) | med (clone) |
| 0x1460dc690 | 1649 | 4-arg; float args (`movss [r12]`, divss), calls 0x143e24790/0x143dca0d0 | `Modifier_CameraAnimationSequence %s, Alpha:%f`, ` Looping`, ` Easing In: %f / %f`, `[%d] %s PlayRate: %f Duration: %f Elapsed: %f%s%s` | camera-animation-sequence modifier debug/format | med-high |
| 0x1460e2db0 | 255 (af; split 280) | enum-to-string: lazy descriptor `[0x1496b9530]` via 0x1460e27b0 + 0x1413572c0; switch (6 cases) on byte enum | `EOodleNetResult`, `EOodleNetResult::Unknown/Success/OodleDecodeFailed/OodleSerializePayloadFail/OodleBadDecompressedLength` | `EOodleNetResult` enum `ToString` helper | **high** |
| 0x1460e3dd0 | 1386 | gated by `[0x1493aa300]`; property registration calls 0x1410a4ca0/0x1410b84c0/0x1410b88a0 with class-name rdx each time | `OodleNetworkHandlerComponent`, `bEnableOodle`, `ServerDictionary`, `ClientDictionary` | `UOodleNetworkHandlerComponent` property registration (ctor/PostLoad-style) | med-high |
| 0x1460e4920 | 1466 | refcount inc/dec (`lock inc/xadd [reg+8]`); interior calls 0x141128720 + 0x14512d210 | `FOodleNetAnalyticsData`, `Oodle.Stats`, `FClientOodleNetAnalyticsData`, `Oodle.ClientStats` | Oodle network analytics-data (server+client) constructor/helper | med |
| 0x1460e5330 | 8947 (af; split 6319 + cold chunk 0x1460e6bdf) | repeated calls to grow-callee 0x140fd5fa0 (×46 slice-wide byte scan, most here); cold chunk registers stat names via 0x140fa3b10/0x146e75dac | `%llu` (interior), `NumOodleNetworkHandlersCompressionDisabled`, `InCompressedNum`, `InNotCompressedNum`, `OutCompressedNum`… (cold chunk) | OodleNetwork stats collection/registration | med |
| 0x146108f70 | 3505 | call 0x146108a70; zeros `[rdi+0x740…0x788]` (0x80/-1 sentinels); alloc 0x60 via 0x14512d210, vptr `[0x148600458]` | — (lea targets are vtables/struct ptrs, not strings) | ctor-ish: builds subobject at +0x740 with vtable-0x148600458 | low-med |
| 0x14610aae0 | 611 | repeated `lea rax,[0x148600110]` (same ptr ~13×) + call 0x140fa3b10; version literal | `2.0` | glTF importer version/format registration helper | low |
| 0x146119e70 | 3782 (af; split 3816) | per-name pattern: `lea rdx,<name>; call 0x140fa3b10; … call 0x14610c5b0; call 0x140fffa60` ×many | `NumberOfActors`, `NumberOfStaticMeshes`, `NumberOfSkeletalMeshes`, `NumberOfSplineStaticMeshes`, `NumberOfLandscapes`, `NumberOfLevelSequences`, `NumberOfMaterials`… | world/asset object-count stat registration | med |
| 0x14611d5e0 | 415 | `call [rax+8]` vcall on arg1; swaps `[r14]/[rsi]` {ptr,dword,dword} triples to stack; call 0x146120570; `lea rbx,[0x146fd9b80]` common target (×121 slice-wide) | — | TArray/move-swap helper clone (tail family 0x14611dxxx) | low-med |
| 0x14611d780 | 433 | same shape as 0x14611d5e0 (`call [rax+8]`, triple swaps, call 0x146120630) | — | move-swap helper clone | low-med |
| 0x14611ee80 | 192 | calls 0x143b8aeb0 + 0x14512d210 ×2; lea 0x148600f10 | — | unnamed small helper (near straddle-out) | low |
| 0x14603df10 | 17386 | largest in slice; cookie; large frame `lea rbp,[rsp-0xaf8]`; `rand` import call early | — (none in head 30) | unnamed largest body (post-IvyGen region) | low |
| 0x1460dd140 | 2103 (split) | `call 0x146e757c0` (__chkstk) at +0xf, cookie `[0x149345ec0]` — INDEX anchor shape | — | unnamed stack-heavy body (chkstk user) | low |

## Shared knowledge (reuse freely)

- **ImGui context global `[0x1496b4f58]`** (and secondary `[0x1496b4f60]` seen
  at 0x146007aa0): the anchor for the whole 0x146001f10–0x146039xxx ImGui/
  ImPlot region; ×434 rip-relative refs in-slice. Error helper 0x146005d50,
  End* closers 0x146005090 (EndTable) / 0x146004f20 (EndTabBar).
- **174B UClass stubs → 0x1412243b0**: 135 canonical in slice; the stub's
  `rcx="/Script/<Module>"`, `rdx="<ClassName>"`, dword at `[rsp+0x20]` =
  class size (0x3b0 MainIvyGen, 0x60 NiagaraWwiseEvent, 0x28 ACL codec).
  Module string is always `"Engine"` (`lea rax,[0x1470060a8]`). Each cluster
  is followed by 47B lazy getters calling 0x141350320/5e0/8e0/d60/bd0
  (479 in slice) — do not table 47B getters individually.
- **OodleNetwork region** 0x1460e2db0–0x1460e7xxx: enum helper 0x1460e2db0,
  component registration 0x1460e3dd0 (props bEnableOodle/ServerDictionary/
  ClientDictionary, guard `[0x1493aa300]`), analytics 0x1460e4920
  (`Oodle.Stats`/`Oodle.ClientStats`), stats body 0x1460e5330 whose cold
  chunk `0x1460e6bdf` must **not** be tabled separately.
- **Camera-rig clone family**: 1457B bodies at 0x1460c0380/0940/0f00/14c0/
  1a80/2040 (identical size + same interior strings) — one design, six
  instantiations; neighbors should expect the same pattern west/east.
- **Common lea target `[0x146fd9b80]`** ×121 slice-wide (default/empty
  object passed as r9/rdx in property & move helpers) — likely an empty
  FString/FName sentinel; not a string (r2 resolves no text there).
- **Security cookie `[0x149345ec0]`** in large bodies (0x1460488f0,
  0x14609a590, 0x1460c0380, 0x14603df10…) — same global as agent_079 noted;
  INDEX anchors CVar `[0x14937e3d0]`/FName 0x141135e50/TLS 0xfa4 did **not**
  appear in any sampled head here, while `__chkstk 0x146e757c0` did
  (0x1460dd140 +4 more by byte scan) and shared tail `0x146e75dac` is called
  from the 0x1460e6bdf cold chunk.

## Honest negatives

- `0x1460431b4` and `0x1460e6bdf` are **interior/cold chunks, not functions**
  (see Census) — flagged so the ledger does not double-count them.
- `af` overruns on some large bodies (0x146044c20: af 17039B vs split
  11709B, `try.…from` naming) — size ≥ split there is unverified; only its
  head (cookie, calls 0x14364cf00) was sampled, no name claimed.
- The >4kB bodies (23) and 0x14603df10 got head-only samples; interior
  string attributions above come from the lea-containment scan, spot-checked
  with `pd` at the cited interior address for 0x1460dc690/0x1460e4920/
  0x146119e70, but not for every interior claim marked "(interior)".
- No gameplay (`TAT.hpp`) names provable in this slice (see Families);
  `0x14610aae0` "2.0" attribution to glTF is contextual (neighboring
  `gltf`/`glb` literals in later functions), confidence low.
- `0x146fd9b80` content/type not decoded; claimed only as a common target.
