# Team 05

## A05 Cloth (cycle5-w2)

Decision (auditor-verified, not relitigated): faithful lightweight consumer
is a verlet core in `game/src/ui/menu_cloth.gd` whose authored pinning makes
the shipped meshes static drapes. Renders via `SKM_TarpA.glb` instances (BP
default TarpMesh mesh). No invented gravity/wind/collision/density defaults:
absent fields stay absent; missing `physical_mesh` yields an empty state and
leaves placements untouched.

Evidence (extracted/json/ClothSimulation, SKM_TarpA/B/C via SK_TarpA/B/C
skeleton_package):

- InverseMasses ALL 0.0: TarpA 599/599, TarpB 542/542, TarpC 744/744 pinned.
- SelfCollisionVertexSet empty on all three; SelfCollisionIndices empty.
- ChaosClothConfig: A/B SelfCollisionThickness=1.0 and no Density; C
  Density=35.0 and no SelfCollisionThickness; CollisionThickness=0.0 all.
- ChaosClothSharedSimConfig MaxIterationCount=1 on all three.
- BP_PhysicalCloth TarpMesh: TickInterval 0.04, TG_PostPhysics,
  skeletal_mesh=/Game/ClothSimulation/SKM_TarpA.
- Level BeautifulCorner_Startscreen_P: 12 BP_PhysicalCloth_C actors; 3
  coincide exactly (<0.01 m) with SM_Tarp* mesh placements, leaving 9
  cloth-only placements for the drape spawn.

Files changed:

- `game/src/ui/menu_cloth.gd` (new): static verlet consumer —
  `mesh_record`, `tick_interval`, `drape_mesh_path`, `make_state`
  (cm->m `Vector3(x, z, -y)/100`, deduped triangle-edge constraints,
  authored-only thickness/density keys), `step`
  (plain verlet factor 1.0, simultaneous Jacobi constraint passes — a
  sequential pass let later edges undo earlier ones in the auditor probe),
  `advance` (authored-tick accumulator), `pinned_count`,
  `cloth_only_placements`. Every function carries a `## Steam:` cite.
- `tools/parse_cloth_simulation.py`: `_mesh_record` now emits
  `physical_mesh` {vertices, indices, inverse_masses,
  self_collision_vertex_set} from ClothingAssetCommon
  LODData[0].PhysicalMeshData verbatim; `physical_vertex_count` kept.
  Regenerated JSON verified key-identical to HEAD except the added
  `physical_mesh` per mesh (599/542/744 verts, 0 nonzero inverse masses).
- `game/src/ui/main_menu.gd`: `_bind_menu_cloth_config(scene_root, loader)`
  loads cloth_simulation.json + level, builds the state, spawns
  SKM_TarpA.glb at the 9 cloth-only placements (loader-generic
  pos/basis/scale transform, `ue_mesh` meta, loader material slots,
  cast_shadow on), `_process` advances on the authored tick, one summary
  print. Absent GLB/JSON/level degrades with a warning, placements
  untouched.

Probe commands:

- `tools/godot --headless --path game -s /tmp/opencode/a05_cloth_probe.gd`
  (auditor probe, labels 1-6): all `PROBE_OK`, `failures=0`.
- `python3 tools/parse_cloth_simulation.py`
- `python3 -c` json sanity on `cloth_simulation.json` physical_mesh sizes.
- `gdstyle check` + `gdstyle fmt --check` on touched .gd files.
- Headless main-menu boot (assets present):
  `[main_menu] cloth: 9 placement(s) bound /Game/ClothSimulation/SKM_TarpA (tick 0.040, iter 1, pinned 599/599)`;
  assets absent in the w2 worktree it warns and binds 0 with the same state.
