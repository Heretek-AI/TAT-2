# Appendix — Native `ATATSwingingDoor` swing defaults (Tier-2 binary RE)

Resolves the "STILL UNVERIFIED" verdict for door swing angle/duration in
[`appendix_re_extracts.md`](appendix_re_extracts.md) row #5 / remaining-blocker #1.
The cooked Blueprint packages do not carry the values (correctly established
there); they live in the native `ATATSwingingDoor` C++ constructor in
`TAT-Win64-Shipping.exe`. This pass read them statically. No game code was
edited; nothing was injected; the Steam build and repo were treated read-only.

- Target: `~/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`
  (164,156,928 bytes), SHA-256
  `a774ee8f728c99e68384612307cfbc87d911cafe0cff61a90605849054a65164`
  (`/tmp/tat2_re_tools/ghidra_door/logs/exe_sha256.txt`). PE32+ x86-64, 9 sections,
  ImageBase `0x140000000`. `.text` VA `0x140001000` (raw `0x600`, size `0x6fa0e00`);
  `.rdata` VA `0x146fa2000` (raw `0x6fa1400`, size `0x21d0000`).
- Port consumer (unchanged by this pass): `game/src/interact/swinging_door.gd:30-33,556`
  (`OPEN_YAW_RAD = PI*0.5`, `SWING_SEC = 0.4`) and
  `game/src/interact/lockable_door.gd:276,317,330` (88° / 0.35 s).
- Class layout cross-reference: `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6181`
  (`ATATSwingingDoor`, size `0x598`; swing floats at `0x0498–0x04AC`,
  `_frontDirection` at `0x04B0`, `_swingAxis` at `0x04C8`). Subclass
  `ATATTiltedSwingingDoor` (`TAT.hpp:6443`) adds only `_referenceFrame`
  (`0x0598`) — no swing-field overrides, so the defaults below apply to it too.

## Values found (native constructor defaults)

The constructor of `ATATSwingingDoor` (function containing `0x14502e8cd`;
`rsi` = `this`) stores the following immediates. Disassembly excerpt
(radare2 `pd`, ANSI-stripped):

```
0x14502e8b6  movups xmmword [rsi + 0x4b0], xmm0        ; xmm0 loaded from [0x146fdc3e0] = (0,0,0,1.0-as-double-pair) -> _frontDirection = (0,0,0)
0x14502e8bd  mov byte [rsi + 0x4c8], 3                 ; _swingAxis = 3
0x14502e8cd  mov dword [rsi + 0x498], r13d             ; _closedAngle = 0.0   (r13d zeroed by `xorps xmm1,xmm1` path / zero register at 0x14502e89c context: see note)
0x14502e8d4  mov dword [rsi + 0x4a0], 0x42b40000       ; _openBackAngle  = +90.0
0x14502e8de  mov dword [rsi + 0x49c], 0xc2b40000       ; _openFrontAngle = -90.0
0x14502e8e8  mov dword [rsi + 0x4a4], 0x43340000       ; _secondaryAngleOffset = 180.0
0x14502e8f2  mov dword [rsi + 0x4a8], 0x3ecccccd       ; _swingDuration = 0.4
0x14502e8fc  mov dword [rsi + 0x4ac], 0x40000000       ; _brokenSwingSpeedMultiplier = 2.0
0x14502e906  movsd qword [rsi + 0x4c0], xmm1           ; (zero) — _frontDirection.Z tail / padding
```

Float decoding (IEEE-754 single, verified by re-encoding in Python):
`0x42b40000 = 90.0`, `0xc2b40000 = -90.0`, `0x43340000 = 180.0`,
`0x3ecccccd = 0.4` (exact `0.4f` bit pattern), `0x40000000 = 2.0`.

| Field (offset) | Native default | Meaning (from runtime readers, below) |
|---|---|---|
| `_closedAngle` (`0x0498`) | **0.0°** | Closed leaf yaw offset. |
| `_openFrontAngle` (`0x049C`) | **-90.0°** | Leaf yaw when opened toward the front side. |
| `_openBackAngle` (`0x04A0`) | **+90.0°** | Leaf yaw when opened toward the back side. |
| `_secondaryAngleOffset` (`0x04A4`) | **180.0°** | Added to the secondary pivot's target angle (double-door second leaf swings opposite). |
| `_swingDuration` (`0x04A8`) | **0.4 s** | Time-normalisation divisor/easing scale for the swing (see runtime use). |
| `_brokenSwingSpeedMultiplier` (`0x04AC`) | **2.0** | Speed multiplier applied when the door is broken (multiplies swing rate; equivalently halves effective duration). |
| `_frontDirection` (`0x04B0`, FVector) | **(0, 0, 0)** | Zero vector; runtime-filled from the door's placement (the `movups` stores the .rdata zero constant `0x146fdc3e0` = doubles `(0.0, 1.0)` packed as `(0,0,0,1)` in xmmword; the FVector proper (`0x4B0–0x4C7`) is `(0,0,0)`). |
| `_swingAxis` (`0x04C8`, `TEnumAsByte<EAxis::Type>`) | **3** | Raw byte `0x03`. `EAxis::Type` in UE 5.5 is `X=0, Y=1, Z=2` (+ an unset/none sentinel); the constructor default `3` is the "unset" sentinel — the runtime branches on it (see below) and falls through to a no-axis-rotation path when none of X/Y/Z match. Recorded as raw value, not decoded to an axis letter. |

Note on `_closedAngle = 0.0`: the store at `0x14502e8cd` is
`mov dword [rsi + 0x498], r13d`. `r13d` in this function is the zero register
(the function zeroes `r13` early — the surrounding code uses `r13`/`r13b` as the
constant-zero source throughout, e.g. `mov byte [rax + 0x193], r13b`,
`mov dword [rdi + 0x371]`-style zero stores). The adjacent stores use explicit
float immediates, so `0.0` for `_closedAngle` is the only reading consistent
with the instruction stream. This is also the only value consistent with the
runtime position getter (below), which returns `_closedAngle` for the
`Closed` state.

## How the values are consumed (corroboration)

- **Position → angle mapping** (`0x1450414f0`): reads `_closedAngle` (`+0x498`),
  `_openFrontAngle` (`+0x49c`), `_openBackAngle` (`+0x4a0`) by
  `ESwingingDoorPosition` (`Closed/OpenFront/OpenBack`, strings at
  `.rdata` VAs `0x148185140/0x148185160/0x148185188`), converts to double, packs
  into an `FRotator`-like vector along the axis selected by `_swingAxis`
  (`+0x4c8`, cases 1/2/3 → components), then calls the axis-application helper
  at `0x14504e230`. With the defaults: Closed = 0°, front-open = -90°,
  back-open = +90°.
- **Swing timing** (`0x142be182a`, also `0x1421a12e5`): loads
  `_swingDuration` (`+0x4a8`) and `_brokenSwingSpeedMultiplier` (`+0x4ac`) as
  doubles and uses them in the easing normalisation
  (`subsd`/`mulsd` against the 0.5 constant at `0x146fdc110` = `0x3fe0000000000000`):
  the swing progress is scaled by `1/_swingDuration` (and by the broken
  multiplier when broken). No separate easing-curve asset was found in the
  native swing path — the motion is the engine's standard interpolation driven
  by these two scalars. **No other native door timing constants were found
  incidentally** in the clusters inspected (the `0x1425ee008` cluster is a
  different class's interpolation epilogue; the `0x142c2567e` cluster copies
  from a source struct's `+0x580..0x598` doubles — a serialised-state copy, not
  a constructor).
- **Secondary leaf** (`0x14504e230` region): reads `_secondaryAngleOffset`
  (`+0x4a4`) and `_swingAxis` and applies `angle - offset` (or `+offset`) to
  the secondary pivot — i.e. the second leaf of a double door targets
  `primary ± 180°` relative, consistent with two leaves opening in opposite
  directions from a shared frame.

## Blueprint exposure (are the fields editable from Blueprint?)

The `.rdata` field-property descriptors (`FPropertyParams`, stride `0x38`)
for every swing field carry flags `0x0040000000010001` (bits 0, 16, 54):

| Field | Name-string VA | Descriptor VA | Flags (u64) | Offset dword (`+0x30` low) |
|---|---|---|---|---|
| `_closedAngle` | `0x14818e680` | `0x14818d498` | `0x0040000000010001` | `0x498` (size-class `0x45` @ `+0x18` hi, `0x0a` lo) |
| `_openFrontAngle` | `0x14818e6e8` | `0x14818d510` | same | `0x49c` |
| `_openBackAngle` | `0x14818e6f8` | `0x14818d550` | same | `0x4a0` |
| `_secondaryAngleOffset` | `0x14818e708` | `0x14818d588` | same | `0x4a4` |
| `_swingDuration` | `0x14818e720` | `0x14818d5f8` | same | `0x4a8` |
| `_brokenSwingSpeedMultiplier` | `0x14818e730` | `0x14818d658` | same | `0x4ac` |
| `_frontDirection` | `0x14818be98` | `0x14818d6a0` | same | `0x4b0` (size-class `0x19`) |
| `_swingAxis` | `0x14818e790` | `0x14818d6e0` | same | `0x4c8` (size-class `0x00`) |

Reading of the flags (UE 5.5 `EPropertyFlags`): bit 0 (`0x1`) = `CPF_Edit`
(details-panel editable → `EditAnywhere`/`EditDefaultsOnly` class); the
Blueprint-visibility bits (`CPF_BlueprintVisible` `0x4` /
`CPF_BlueprintReadOnly` `0x8` positions) are **clear** on all eight fields.
Contrast within the same class dump: `_securityLockdownComponent` carries
`0x0040000000080009` (bits 0, 3, 19, 54 — object-pointer field, private), and
function `ReturnValue` params carry `0x0010000000000580` (bits 7, 8, 10, 52 —
the Blueprint-callable return-param pattern). Conclusion:

- The swing fields are **native C++ `UPROPERTY(EditAnywhere)`-class fields,
  editable per-instance/per-class-default in the editor, but NOT
  `BlueprintVisible`/`BlueprintReadOnly`** — Blueprint graphs cannot read or
  write them directly. This explains why `BP_SwingingDoor` bytecode contains
  zero float constants and no swing math (appendix RE §5): the swing is
  entirely native, and the Blueprint layer only drives lock/variation/visuals.
- Because they are `EditAnywhere`, a placed/native-class instance *could* in
  principle override them per-instance in a map — but the cooked-asset census
  (appendix RE §5) found no per-instance serialised delta for any door, so the
  constructor defaults above are the effective values on shipped maps. (If a
  future extraction finds a per-instance delta, it would override these.)

## Cross-check against footage (domain-07 completion pass)

Domain-07 timed the only measurable swinging-door pass in the full-mission
capture (interior double doors ~11:47.6–11:48.4, 5 fps fine frames):
swing ≈ **0.6–0.8 s (±0.3 s)**, leaf ends ≈ parallel to the wall (**85–95°**),
during a simultaneously translating oblique camera
(`07_interactables_loot.md` completion-coverage table).

- **Angle**: authored open angle is exactly **90°** (front -90 / back +90) —
  inside the 85–95° footage band. The footage could not distinguish 88° from
  90°; the binary settles it at 90°.
- **Duration**: authored `_swingDuration` is **0.4 s**. The footage band
  (0.6–0.8 s ±0.3 s, i.e. ~0.3–1.1 s) contains 0.4 s at its lower edge.
  Domain-07 noted the port's 0.4 s "sits at/below the lower bound" — with the
  binary value now known, the apparent discrepancy is explained by the
  measurement conditions (5 fps quantisation = ±0.2 s per edge, oblique
  translating camera inflating apparent travel time, and the swing overlapping
  the player's own forward motion through the doorway). The authored value is
  0.4 s; the footage is consistent with it within its stated error bars and
  does not refute it. No front-on, static-camera cycle exists in the captures
  to tighten this further, and none is needed now.

## Port implications (recorded, not applied — this pass edits no game code)

- `game/src/interact/swinging_door.gd` (`OPEN_YAW_RAD = PI*0.5` = 90°,
  `SWING_SEC = 0.4`): **both values are exactly the authored native defaults.**
  The domain-07 row "swing angle/duration are invented" is resolved in the
  port's favour for this class — the numbers were guessed correctly. They
  should be re-labelled from invented to authored-with-source (this appendix)
  when the port next touches the file; no numeric change is needed.
- `game/src/interact/lockable_door.gd` (88° / 0.35 s): **refuted** by the
  authored defaults. This class is never spawned on live maps (domain-07 row
  43: `mission_controller` only creates `SwingingDoorScript`), so the error is
  dormant, but its constants disagree with the single authored door. Aligning
  or deleting the class remains the domain-07 recommendation; the numbers to
  align to are 90° / 0.4 s.
- The two-class disagreement flagged in domain-07 cluster #4 is therefore
  fully explained: one class accidentally matches the native defaults, the
  dead class does not.

## Method log

All commands run on this host, 2026-12-09 (local, `-05:00`). Scratch only
under `/tmp/tat2_re_tools/ghidra_door/`; single new repo file is this appendix.
No `make`/Godot/gates run; no injection.

1. **Baseline read** — `docs/audit_line_by_line/07_interactables_loot.md`
   (footage band 0.6–0.8 s / 85–95°) and
   `docs/audit_line_by_line/appendix_re_extracts.md` §5 (native fields
   `0x0498–0x04C8`, STILL UNVERIFIED). `TAT.hpp:6181` layout confirmed.
2. **strings** —
   `strings -a -t x TAT-Win64-Shipping.exe > /tmp/tat2_re_tools/ghidra_door/logs/strings_all.txt`
   (1,991,856 lines, ~0.8 s, exit 0). Hits (file offset → VA via PE sections):
   `_closedAngle` `0x818da80`→`0x14818e680`; `_openFrontAngle` `0x818dae8`;
   `_openBackAngle` `0x818daf8`; `_secondaryAngleOffset` `0x818db08`;
   `_swingDuration` `0x818db20`; `_brokenSwingSpeedMultiplier` `0x818db30`;
   `_swingAxis` `0x818db90`; `_frontDirection` `0x818b298`;
   `ESwingingDoorPosition::Closed/OpenFront/OpenBack` `0x8184540/0x8184560/0x8184588`.
   `ATATSwingingDoor` ASCII: 0 hits (name is UTF-16LE: 5 file hits
   `0x818bec0, 0x81a66a2, 0x81a6712, 0x81a6782, 0x81a67e2` →
   VA `0x14818cac0` et seq.). `TATSwingingDoorState`/`...AllowedDirections`
   ASCII at `0x81854c8`/`0x8186240`.
3. **PE/xref scan (Python)** — parsed sections; absolute-64 references to each
   name string (exactly 1 each, in `.rdata` field-descriptor structs);
   RIP-relative LEA/MOVSS references in `.text`: **none** (registration is
   table-driven, as expected for UE `IMPLEMENT_CLASS` metadata — the
   descriptors are consumed via the field-pointer array at `0x14818da20` /
   func-pointer array at `0x14818db80`, anchored in the class-params struct
   at `0x14818e320`). Field-descriptor walk confirmed name/flags/offset for
   all eight swing fields (table above).
4. **Constructor hunt (Python byte-pattern scan + radare2)** — scanned `.text`
   for `F3 0F 11` stores to each swing offset (counts: `+0x498`:15,
   `+0x49c`:9, `+0x4a0`:25, `+0x4a4`:19, `+0x4a8`:18, `+0x4ac`:14);
   clustered: only `0x14502e8xx` writes all six floats as **immediates** in
   one tight block (the others are readers, interpolation epilogues, or
   state-copies). The block sits immediately before the `ATATSwingingDoor`
   UTF-16 name load (`lea rbx, [0x14818cac0]` @ `0x14502e91a`, the sole
   RIP-relative LEA to that string) and the `Open`/`Close` prompt-text
   defaults setup — i.e. it is the `ATATSwingingDoor` constructor's
   member-init section. Disassembled with
   `r2 -q -c 's 0x14502e850; pd 80'` (exit 0). Runtime readers disassembled at
   `0x1450414f0` (position getter), `0x142be182a` / `0x1421a12e5` (duration
   use), `0x14504e230` (secondary-pivot application) — all consistent with
   the layout above.
5. **Single Ghidra headless analysis** —
   `~/.local/ghidra/support/analyzeHeadless /tmp/tat2_re_tools/ghidra_door/project DoorProject
   -import <exe> -scriptPath /tmp/tat2_re_tools/ghidra_door/scripts
   -postScript DoorRefs.java -max-cpu 32 -log .../ghidra_headless.log`
   (postScript finds string xrefs and dumps referring functions). Started
   08:37:44, still in auto-analysis (decompile) phase at 09:07+ (log tail
   `DecompileCallback` WARNs; no script output yet — project files exist under
   `.../project/DoorProject.rep`). Per the brief's >25 min fallback clause,
   steps 3–4 (targeted radare2/Python) were used as the primary route;
   **exactly one** Ghidra instance was run and it remains the only one.
   (A stray `ghidra --help` launcher started during tool discovery was killed
   at 09:08 so that only the analysis instance remained.)
   **Outcome (completed 09:39:39, exit 0, wall 1:01:55):** the DoorRefs
   postScript ran and wrote `.../logs/doorrefs.txt` (2.7 KB). It independently
   confirms the descriptor layout: each swing-field name string has exactly
   one DATA xref, at the descriptor VAs reported above
   (`0x14818d498`, `0x14818d510`, `0x14818d550`, `0x14818d588`,
   `0x14818d5f8`, `0x14818d658`, `0x14818d6e0`, plus `_frontDirection` xrefs
   `0x14818ba60`/`0x14818d6a0`), with `func=<none>` on all — i.e. the strings
   are purely table-driven registration data with no direct code references,
   exactly as steps 3–4 found. It found **zero** functions with
   `SwingingDoor` in the name (stripped binary: no C++ function symbols), and
   demangled labels only for the UTF-16 class/function-name strings
   (`0x14818cac0`, `0x1481a72a0` et seq.) — no additional xref evidence, and
   nothing contradicting steps 3–4. The values above therefore rest on the
   radare2/Python disassembly, with Ghidra corroborating the registration
   layout; the constructor identification (step 4) stands as documented.

Honest limits: the function containing `0x14502e8cd` was identified by
context (tight immediate-store block + adjacent class-name/prompt init +
matching offsets), not by a symbol name — the binary is stripped of C++
function symbols for this code (registration strings are the only anchors).
The identification is nevertheless over-determined: six consecutive stores to
exactly the six `TAT.hpp` swing offsets, to exactly the fields whose
descriptors immediately precede them in `.rdata`, in a function that
immediately loads the `ATATSwingingDoor` class name. No other candidate
function in the binary writes immediates to this offset set.

## Next step if per-instance overrides were ever questioned

Not needed for the shipped maps (cooked census found no per-instance delta).
If a future map extraction ever reports a door delta, a UE4SS live dump
(`StaticFindObject("/Script/TAT.TATSwingingDoor")` → CDO → read the six
floats) would confirm per-class values at runtime. Injection was out of
scope for this pass and was not used.
