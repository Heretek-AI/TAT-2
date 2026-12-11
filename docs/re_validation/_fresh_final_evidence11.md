# _fresh_final_evidence11 — Depth-1 Final-Evidence Lead #10 (M_Sky DXIL decompression + HorizonFalloff semantics)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence11.md`.
Scratch only under `/tmp` (`msky_harness/`, `oodle_test/`, `msky_out2/`, `ctl/`). **ZERO** Ghidra
invocations (none needed). No `make`, no Godot, no gates. No absolute home paths in repo prose
(Steam content cited relative, e.g. `TAT/Content/ShaderArchive-TAT_Chunk0-PCD3D_SM6-PCD3D_SM6.ushaderbytecode`).
DXC/DXV from `/tmp/dxil_tools_pkg/dxc/bin/` (`dxc --help` banner verbatim:
`Version: libdxcompiler.so: 1.10(5607-b6a4228f)(1.10.2611.19)`).

**Per-ticket verdicts:** 04-50 HorizonFalloff semantics **RESOLVED** (exponent on `t`, lerp weight
toward Zenith — see TASK 2; CB register naming by elimination, algebra exact). Prior
TERMINAL-DXIL chain (`_fresh_final_evidence2/3/5/7/8/9/10.md`) **SUPERSEDED** — root cause was
compressed-vs-decompressed accounting plus sequential-vs-`Offset` slicing, not truncation and not
tooling. No ticket remains TERMINAL on this leg.

Brief corrections recorded: (a) codeEntries records base is **288448** (u32 count `12922` at
288444); (b) CUE4Parse's blob array reads sequentially and therefore does **not** match entry
index on this archive (blobs are stored gap-free in `Offset` order, a permutation of entry
order) — its header types are correct, its `ShaderCode[]` assignment is not usable here;
(c) `CUE4Parse-Natives.so` exposes only `IsFeatureAvailable` (12 KB, feature not compiled in:
probe returned `Oodle available=False`), so the working decompressor is the pure-C# OodleSharp
Kraken decoder CUE4Parse itself defaults to, called on `Offset`-correct slices.

---

## TASK 1 — Decompression: COMPLETE (lengths exact; DXBC chunk walks tile; dxv rc=0 ×8)

### (a) Archive chain re-derived live (struct walk + CUE4Parse `FSerializedShaderArchive` parse agree)

Archive `TAT/Content/ShaderArchive-TAT_Chunk0-PCD3D_SM6-PCD3D_SM6.ushaderbytecode`, 128,269,275 B.
Head `02 00 00 00 41 03 00 00 …` → archive version 2 (`FShaderCodeArchive.cs` v2 pak path;
IoStore is version 1). Array chain (count u32 + records, live):

| Array | Count | Record | Records base | End |
|---|---|---|---|---|
| ShaderMapHashes | 833 | 20 B | 8 | 16668 |
| ShaderHashes | 12922 | 20 B | 16672 | 275112 |
| ShaderMapEntries | 833 | 16 B | **275116** | 288444 |
| ShaderEntries (codeEntries) | 12922 | **17 B** | **288448** | 508122 |
| PreloadEntries | 9782 | 16 B | 508126 | 664638 |
| ShaderIndices | 32760 | 4 B | 664642 | **795682 = codeStart** |

Record `Offset u64 / Size u32 / UncompressedSize u32 / Frequency u8` (Pack=1). ΣSize over all
12922 entries = 127,473,593 = file length − codeStart **exactly**; sorted by `Offset` the
`[Offset, Offset+Size)` spans tile `[0, 127473593)` with **0 gaps, 0 overlaps** (pixel-verified
this pass). M_Sky map 173 (hash `81842fd7f3adc9203071c2716ff5e0b470a6e479`,
`ShaderIndicesOffset=4560, NumShaders=8`) → indices `[3296, 3147, 934, 3297, 3298, 3150, 3299, 3300]`
(Freq: CS, VS, VS, PS, CS, VS, PS, PS) — brief targets confirmed members.

### (b) Slicing by `Offset` (not sequentially) + Oodle (Kraken) decompression

Each target blob = `file[codeStart+Offset : +Size]`, decompressed with OodleSharp 0.0.1
`OodleDecompressor.TryDecompress` (`/usr/bin/dotnet` 10.0.115; harness in `/tmp/oodle_test/`).
Every blob starts `8c 0a 00 …` (Kraken block header); sequential-position blobs do not
(first-500 census: Offset-blob `8c0a` hits 500/500, sequential-blob hits 1/500).

Decompressed length equals `UncompressedSize` **exactly** on all 8 M_Sky entries (raw harness
output, trimmed): `entry3297.comp: TryDecompress ok=True written=7539 expected=7539`,
`entry3299 … written=7663 expected=7663`, `entry3300 … written=8211 expected=8211`,
`entry3147 … written=7940 expected=7940`, `entry3150 … 7340`, `entry934 … 11348`,
`entry3296 … 16742`, `entry3298 … 24167`. The decompressed stream is
`[UE FShaderCode prefix][DXBC container][reflection tail]` — e.g. 3297 PS:
prefix 156 B, DXBC `totalSize=7252`, tail 131 B (strings `View`, `Material`, `Scene`);
3147 VS: prefix 164 B, DXBC 7612 B, tail 164 B (`View`, `Scene`, `LocalVF`, `InstanceCulling`).
`dxv` on the UE-wrapped stream fails (`rc=1`, `shader: expected top-level entity`); on the
sliced DXBC container it passes (below). The tail is UE reflection data, not shader code.

CUE4Parse path tried first (per brief): `FShaderCodeArchive` (GAME_UE5_5 `VersionContainer`)
parsed the header tables correctly (`ShaderEntries=12922 ShaderMapHashes=833 Maps=833`), but
its sequential `ShaderCode[i]` blobs failed decompression on all 8 targets
(`Failed to decompress Oodle data (Expected: 7539, Result: 0)` for 3297; same shape ×8) —
expected once storage order is `Offset`-permuted. `CUE4ParseNatives.IsFeatureAvailable("Oodle")`
returned `False` live (`CUE4Parse-Natives.so` exports only `IsFeatureAvailable`; readelf dynsym
= 6 entries, no Oodle symbols), so no native-Oodle route exists in this build; OodleSharp
pure-C# is the decompressor of record.

### (c) DXBC structure: chunk walks tile exactly on all 8

DXBC header `ver=1, nChunks=7` throughout; chunks `SFI0/ISG1/OSG1/PSV0/HASH/DXIL/PRIV`.
3297 walk (verbatim arithmetic): `@60 SFI0 size=8 end=76`, `@76 ISG1 292→376`,
`@376 OSG1 116→500`, `@500 PSV0 644→1152`, `@1152 HASH 20→1180`, `@1180 DXIL 6040→7228`,
`@7228 PRIV 16→7252` = `totalSize`. DXIL declared sizes (the brief's low16 spans 6040/6036/6580)
are the **DXIL chunk body sizes inside the decompressed container** — they exceed the
*compressed* entry `Size` (5825/5961/6233) because DXIL compresses; the "truncation" of
evidence8/9/10 was this unit mismatch. Full table:

| Entry | Freq | Size (comp) | Uncomp | DXBC@ | DXBC total | DXIL chunk | Tail |
|---|---|---|---|---|---|---|---|
| 3297 | 3 PS | 5825 | 7539 | 156 | 7252 | 6040 | 131 |
| 3299 | 3 PS | 5961 | 7663 | 156 | 7376 | 6036 | 131 |
| 3300 | 3 PS | 6233 | 8211 | 156 | 7924 | 6580 | 131 |
| 3147 | 0 VS | 5997 | 7940 | 164 | 7612 | 6400 | 164 |
| 3150 | 0 VS | 5627 | 7340 | 164 | 7012 | 5864 | 164 |
| 934 | 0 VS | 8016 | 11348 | 220 | 10908 | 9516 | 220 |
| 3296 | 5 CS | 13450 | 16742 | 264 | 16232 | 15424 | 246 |
| 3298 | 5 CS | 18200 | 24167 | 272 | 23644 | 22788 | 251 |

### (d) Oracle validation (dxv + dxc -dumpbin; controls discriminate)

Positive control (tiny DXC PS compiled this pass in `/tmp/ctl/`): `dxc rc=0`,
`dxv … Validation succeeded. rc=0`. Negative controls: truncated control (DXBC−600 B) →
`Validation failed - error code 0x80070016. rc=1`; garbage → `rc=1`; UE-wrapped stream → `rc=1`;
compressed blob → `0x80070016 rc=1`. All 8 sliced M_Sky DXBC containers:
`Validation succeeded. rc=0` (×8, no stderr). Disassembly requires `dxc -dumpbin`
(plain `-Fc` on a binary input treats it as HLSL source: `error: source file is not valid UTF-8`,
`dxc failed : Target profile argument is missing` without `-T`); with `-dumpbin`,
`dxc rc=0` ×8 and listings written to `/tmp/msky_out2/dxbc/entry*_disasm.txt`
(PS 3297: 600 lines; 3299: 607; 3300: 669; VS 3147: 680) — `EntryFunctionName: Main`,
`ps 6.6` (`!dx.shaderModel`), DXC `1.8.0.0` provenance string in-bitcode.

---

## TASK 2 — HorizonFalloff semantics (04-50): RESOLVED

### (a) Where the scalar lives (CB1 `Material`, 220 B)

Both PS cbuffers are anonymous in DXIL (`[6012 x i8]` View = CB0; `[220 x i8]` = CB1;
`%Material = { [9 x <4 x float>], 19 x i32 }`, resource props `{13, 220}`). PS loads touch
CB1 regs **0–8 only** (identical set in 3297/3299/3300). Reg 1 is the fused
`{Horizon Falloff scalar, Zenith colour}` vector: its `.x` is consumed **only** as the
Log-multiplier below (3297 disasm: `%163 = CB1[1].x`, `%165 = Log(t)`, `%166 = %165 × %163`),
while `.yzw` (`%170–172`) feed the colour funnel as a colour. Identification by elimination
against `extracted/json/Art/Environment/Weather/Skybox/Material/M_Sky.json`
`CachedExpressionData`: scalars `[NoisePower2=4.0, NoisePower1=1.0, Cloud speed=0.1,
Sun Radius=0.0003, Horizon Falloff=3.0, Sun brightness=50.0, Sun height=1.0,
Cloud opacity=1.0, Stars brightness=0.1]` — `Horizon Falloff` is the sole scalar whose use is
an exponent; no other CB1 component multiplies a `Log`. (The CB is runtime-fed by the BP MID;
default 3.0 matches ScalarValues[4]. Register *names* are inferred; the algebra is exact.)

### (b) The funnel, verbatim algebra (entry 3297; identical shape in 3299 `%117–139`, 3300 `%133–166`)

```
t  = 1 - Saturate(Dot3(dir, (0,0,-1)))                  ; %159-161 (dir = normalised view dir)
w  = (t <= 2^-25) ? 0 : Exp(Log(t) * falloff)           ; %164-168, epsilon 0x3E60000040000000 = 2.98e-08
w  = Saturate(w)                                        ; %169
out = base + (Reg1.yzw - base) * w                      ; %173-181 (lerp toward Zenith reg)
```

pow is spelled `Exp(Log(t)·falloff)` (DXIL has no pow op; `grep` census 3297: `Log`×3, `Exp`×3,
`Saturate`×7, `FMax`×3 — all three Log/Exp pairs are pow-shaped: horizon funnel, cloud-opacity
funnel via CB1 reg4, sun-disc via constant ×10). Base `= Reg0.yzw + Reg0.x·cloudTex.R`
(`%149–158`, additive — no `Overall×Horizon` or `Overall×Zenith` multiply exists in the graph;
the only colour multiplies are `(colour − base) × weight` delta forms, plus a later
`× Saturate(w²)` cloud mix `%280–286` and `×1.5` gain `%303–308`). A second additive term
(`%182–202`: `Dot(dir, Reg2.xyz)`, `1 − Saturate(Reg2.w·|dot−1|)`, `× Reg3`) adds a directional
(sun/Moon) contribution after the funnel — again additive, never a falloff multiply.

**Answer to the brief's question:** `HorizonFalloff` is the **exponent on `t`** (the
horizon-distance term `1 − saturate(dot(viewDir, up))`), and its pow result is the **lerp
weight** from the funnel base toward the Zenith colour (then saturated). It is **not** applied
to colour directly (no `pow(colour, f)`, no colour gain), it is **not** clamped/max-guarded
in-graph (no `max(falloff, ε)`; the only guard is `t ≤ 2^-25 → 0` avoiding `log(0)`), and it
enters **once**. All three PS variants share this funnel byte-for-byte in shape — the
curve-vs-flat distinction is **not** a graph branch (it is which MID values BP
`RefreshMaterial` writes: curve path writes absolute Horizon/Zenith/Cloud colours, flat path
writes instance-var colours + authored falloff, per prior 04-46). Godot's
enabled/disabled branch split (`game/src/core/tat_sky.gdshader:232–261` at HEAD) therefore has
no UE graph counterpart.

### (c) Verdict vs the port (FRESH-04-05 / 04-50 fix direction)

Port enabled branch (`tat_sky.gdshader:247,253–254`): `col = h_scaled·curve/denom` then
`mix(col, z_scaled, pow(clamp(up,0,1), max(falloff,0.001)))`. Against the decoded graph:
(1) the horizon-normalise **divide has no UE counterpart** (UE base is an additive vector sum;
curve colours reach the graph only as BP-set absolute vectors); (2) the weight's `t` differs —
UE `1 − saturate(dot)` vs port `clamp(up)` (opposite ends: UE weight is 1 at `t=1`, port weight
`pow(up)` is 1 at zenith — same endpoint only if `up` is read as UE's `t`, which the disabled
branch `:256` `pow(1−up)` presentation obscures); (3) port `max(falloff,0.001)` guard is
invented (UE guards `t`, not the exponent). Fix: single funnel
`base + (zenith − base)·saturate(pow(1−saturate(upDot), falloff))` with epsilon-guarded pow,
curve colours fed as absolute base/Zenith vectors; drop the divide and the exponent guard (or
label them `PORT_DECISION` until re-pinned). FRESH-04-05's "double-shape invented" stands,
now with the UE shape pinned; 04-50 graph leg closes.

**TASK 2 verdict: RESOLVED.** `HorizonFalloff` = exponent on `t`, pow result saturated as
Zenith-lerp weight; Overall/Horizon/Zenith enters additively (no colour multiply). Residual
caveat (honest): CB1 register→parameter *names* are by elimination (DXIL CB is anonymous);
algebra and the exponent identification are exact. VS 3147 sanity: validates, `Main`, outputs
`TEXCOORD10/11/TEXCOORD/PRIMITIVE_ID/TEXCOORD9/SV_Position` feeding the PS inputs above —
no falloff use (vertex stage), as expected.

---

## Verdict updates + counts

| Ticket | Leg | Verdict this pass |
|---|---|---|
| 04-50 | DXIL / HorizonFalloff pow-target | **RESOLVED** (`pow(t)` lerp weight to Zenith; exp/log + 2^-25 guard; ×3 PS variants) |
| 04-50 | M_Sky graph multiplies (Overall/Horizon/Zenith) | **RESOLVED** (additive base + delta×weight; no colour multiply; reg names by elimination) |
| 04-50 | TERMINAL-DXIL (evidence2–10) | **SUPERSEDED** (compressed accounting + sequential slicing; complete streams in archive) |
| FRESH-04-05 | port double-shape | **CONFIRMED invented** vs decoded UE funnel (divide + `pow(up)` + exponent guard all non-UE) |

**Counts:** RESOLVED this pass: 04-50 (both legs). TERMINAL carried: none on this leg.
Net ticket movement: **+1 ticket closed (04-50)**; evidence2–10 TERMINAL records superseded
by this file (do not cite them as current without this correction).

## Invocation + extraction records (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **Ghidra:** 0 invocations (none needed; brief ceiling unused).
- **Decompression:** `/usr/bin/dotnet` 10.0.115; harnesses `/tmp/msky_harness/` (CUE4Parse
  `FShaderCodeArchive` probe: header OK, sequential blobs `Result: 0` ×8, natives probe
  `Oodle available=False`) and `/tmp/oodle_test/` (OodleSharp 0.0.1 `TryDecompress`:
  `ok=True written==expected` ×8). Slices `/tmp/msky_out2/entry*.comp` →
  `entry*.dxil` (UE-wrapped) → `dxbc/entry*.dxbc` (sliced containers).
- **dxv/dxc:** 1 control compile (`rc=0`) + 1 control dxv (`Validation succeeded. rc=0`) +
  4 negative controls (all `rc=1`: truncated `0x80070016`, garbage, UE-wrapped, compressed) +
  8 M_Sky dxv (`Validation succeeded. rc=0` ×8) + 8 `dxc -dumpbin -Fc` (`rc=0` ×8;
  listings `/tmp/msky_out2/dxbc/entry*_disasm.txt`). Plain `-Fc` on binary recorded as-is
  (`source file is not valid UTF-8` / missing-profile errors) — `-dumpbin` is the correct mode.
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence11.md` (this file).
  Scratch (`/tmp` only): `msky_harness/`, `oodle_test/`, `msky_out2/`, `ctl/`. Zero
  `make`/Godot/gate runs; zero game-code edits.
- **Per-task verdicts:** TASK 1 **COMPLETE** (8/8 lengths exact, chunk walks tile, dxv rc=0 ×8).
  TASK 2 **RESOLVED** (HorizonFalloff = exponent on `t` → saturated Zenith-lerp weight).
