# UE5.5 → Godot 4.7.2 tooling review (2026-12-08)

Purpose: record the open-source projects reviewed for extracting and porting *Thick As
Thieves* (UE 5.5 retail, IoStore), what each is good for, and what TAT-2 should adopt
versus avoid. Read-only research; nothing here is a runtime dependency.

**Licence/legal floor for every row:** TAT-2 is a private-use port. Extracted assets stay
untracked (`extracted/`, `game/assets/ue/`, `game/data/generated/`) and are never
redistributed. Tool licences are noted for maintenance risk only.

---

## 1. Accuracy hierarchy (this is the important part)

Reading order that maximises fidelity. Do not invert it.

1. **CUE4Parse with the correct `EGame.GAME_UE5_5` + the game's own `.usmap`** — reads
   Zen/IoStore packages directly. This is the reference implementation; TAT-2's
   `tools/tat-extract` already sits on it.
2. **retoc `to-legacy`** — convenience for tools that only understand `.uasset/.uexp`.
   It *rebuilds* import/export/name tables, so it is lossy relative to a direct read.
   Never treat converted packages as ground truth.
3. **FModel / umodel preview exports** — useful for eyeballing and cross-checking, not for
   fidelity claims.

A stale or missing `.usmap` is the single biggest silent-corruption risk: property names
and types become guesses. **TAT-2 already has one**
(`tools/ue4ss/output/TAT-5.5.4-….usmap`); any doc claiming it is missing is stale.

---

## 2. Projects reviewed

| Project | What it is | Use in TAT-2 | Risk / licence note |
|---|---|---|---|
| **CUE4Parse** (FabianFG) | C# UE package parser; the engine under FModel | **Adopt (already in use).** Pin the commit used by `tools/tat-extract` and record it in `tools/audit_baseline.json` so an upstream bump cannot silently change decode | MIT |
| **retoc** (trumank) | IoStore unpack/pack + Zen→legacy conversion, `manifest`/`info`/`verify` | **Evaluate** for two jobs: (a) `info`/`verify` as an integrity check on our extracted containers, (b) legacy conversion only when a tool demands `.uasset`. Do not route truth through it | MIT; Zen→legacy is lossy |
| **FModel** (4sval) | GUI data-mining on CUE4Parse; dec-2025 adds Nanite preview + Blueprint pseudo-C++ | **Reference only.** Its Blueprint decompiler emits text with `goto Label_n` — no node graph, no re-import. Good for reading a function, useless as an export path | GPL-3.0 — do not link into shipped tooling |
| **UAssetGUI / UAssetAPI** (atenfyr) | `.uasset` inspector/editor | **Avoid for truth.** Maintainer closed Zen support (wontfix); needs retoc first, which is the lossy step | MIT |
| **UEBulkExport / UnrealExporter** | CLI bulk exporters over CUE4Parse | **Evaluate** as a cross-check for mesh/texture extraction parity — run on one map and diff counts against our `mesh`/texture censuses | check repo licence |
| **umodel** (Gildor, UE5 builds) | Independent mesh/animation exporter, reads `.utoc` directly | **Use as a second opinion** on mesh/skeleton/animation correctness (different implementation from CUE4Parse). Nanite = base geometry only | free, closed-ish distribution |
| **Marauder** (2026 paper artefact) | Recovers `.usmap`-equivalent type mappings from game files alone; validated UE 4.19–5.7 across many titles | **Watch, do not adopt yet.** Relevant only if a future build loses its `.usmap`; validate per-game before trusting decoded materials/skeletons | research artefact; verify licence |
| **AESDumpster** | Recovers AES keys from a shipping `.exe` | Already behind our extraction; keep documented for reproducibility of a clean extract | standard RE caution |
| **Dumper-7 / UE4SS** | `.usmap` generation for unversioned Zen | **Document** as the recovery path if the mapping ever goes stale | MIT-ish; verify |
| **UnrealToGodot** (vortechU), **UnrealToGodotExporter** (bikouz), **GodotFAB** | Editor-plugin → glTF/JSON → Godot importer pipelines | **Not applicable.** All require an *openable UE project*; TAT-2 has only cooked retail data. Worth reading for their material/collision mapping ideas | mostly MIT |
| **UE2GD** (landscape docs), **HTerrain**, **Terrain3D** | UE landscape → Godot terrain with hole handling | **Directly relevant to #437.** UE2GD exports "exact per-chunk collision" and carries holes; HTerrain's collider explicitly *ignores* holes ("ground under hole stays solid") — which is precisely the TAT-2 defect class. Godot's `HeightMapShape3D` supports holes via **NaN** heights (standardised 2025 across GodotPhysics and Jolt) | read for approach, not as a dependency |
| **GodotGAS / Godot Ability Framework / Forge** | Community GAS ports | **Reference for #276 only.** All self-describe as "inspired by"; two are pre-1.0 and have no multiplayer/prediction. No authority over UE semantics | MIT / mixed |

---

## 3. What this means for TAT-2's known gaps

| Gap | Tool insight | Action |
|---|---|---|
| **Landscape holes (#437)** | UE2GD/HTerrain confirm the exact failure class: a collider that ignores the visibility layer. Godot 4.5+ `HeightMapShape3D` supports NaN holes | Fix in our loader from the authored mask (collision faces gated like the shader), optionally cross-check the NaN approach for a later terrain rewrite |
| **Blueprint logic (981 BP)** | Only a `UFunction` script-bytecode dump can recover anything; graphs are stripped in cooked data | Extractor spike, then treat output as *reconstruction*, never extraction |
| **Niagara graphs** | Cooked data has no graph; only parameter defaults | Keep the recorded-fallback approach; do not promise graph parity |
| **Abilities (#276)** | CDO property bags + `GE_` modifier structs *are* recoverable | Build the declarative executor + payload producer; ignore community GAS ports as behavioural truth |
| **Collision** | retoc/umodel won't help; our `AggGeom` decode is already RE-backed | Keep; audit the coalesced set |

---

## 4. Recommended tooling decisions (for the next wave)

1. **Pin CUE4Parse** to an explicit commit in the extractor project and stamp it in
   `tools/audit_baseline.json`; record the `.usmap` hash alongside.
2. **Add a `retoc info/verify` integrity check** to the extract pipeline (cheap, catches
   truncated or partially-written containers before parse).
3. **Add a umodel cross-check job** for one map: mesh count, skeleton bone count, animation
   clip count — diffed against our generated census. Any divergence is a real parser bug.
4. **Do not adopt** UAssetGUI, FModel exports, or any UnrealToGodot editor-plugin path as
   sources of truth.
5. **Re-read the landscape export notes** (UE2GD) before implementing #437, and record the
   NaN-hole option in `docs/FIDELITY_GAPS.md`.

---

## Not verified

- Exact licences for UEBulkExport / UnrealExporter / Marauder / UE4SS were not read from
  their licence files in this pass ("check repo licence" above).
- No tool was executed; every statement about behaviour is from project documentation and
  release notes, not from running the tool against TAT-2.
- CUE4Parse's current master may be newer than the commit our extractor pins; that
  comparison was not performed.
