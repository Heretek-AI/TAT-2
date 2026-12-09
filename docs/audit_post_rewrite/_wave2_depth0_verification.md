# Wave-2 adversarial verification (Depth-0 orchestrator, primary evidence)

> The 5 dispatched Depth-1 verifier swarms (`_wave2_parsers_gates`, `_wave2_den_world`, `_wave2_player_ai`, `_wave2_interact_rewrite`, `_wave2_ui`) had produced **no files on disk** at check time. Rather than block, Depth-0 re-verified the load-bearing Wave-1 claims directly against HEAD/disk this turn. Verdicts below supersede/confirm Wave-1 rows where noted; swarm files, if they land later, should be appended as cross-checks — any contradiction must be resolved in favour of primary `file:line`/`git show` evidence.

## Verdicts (this turn, verbatim evidence)

| # | Wave-1 claim | Verdict | Evidence (primary) |
|---|---|---|---|
| W2-1 | 04-F1 volumetric floor 0.15 vs "0 everywhere" | **CONFIRMED** | `weather_profile.gd:98` `FOG_SKY_AFFECT_FLOOR := 0.0`; `:102` `VOLUMETRIC_FOG_SKY_AFFECT_FLOOR := 0.15`; `:1103` fog=0.0; `:1134` volumetric = 0.0 indoor else 0.15. |
| W2-2 | 04-F8 `HorizonFalloff` dead on shipped sky | **PARTIAL → CONFIRMED with nuance** | `tat_sky.gdshader:42` `horizon_falloff = 0.848437`; `:165` enabled branch computes `grad_t = pow(..., horizon_falloff)` — falloff is *consumed*. But `:147-163` colour path uses `_sky_gradient(ct)` curve-RGB normalised by horizon value (`:159-160`), i.e. 04's "curve-as-RGB-multiplier" (F8b) stands; "completely dead" overstates. UE M_Sky semantics remain UNVERIFIED — NEEDS UE5 DUMP. |
| W2-3 | 05-05 no per-character roster gate | **CONFIRMED** | `thief_character.gd:1902-1907` (read this turn): returns true iff tool in `LOADOUT_PRIMARY_TOOLS`/`LOADOUT_SECONDARY_TOOLS`; no `thief_id` check. Comment at `:1898-1901` claims roster gate; code has none. |
| W2-4 | 05 moth not selectable (identity-only survival) | **CONFIRMED (as scoped)** | No roster/selectable hits for moth in `game_state.gd`/`thief_character.gd` greps this turn; 05-03 already scopes mechanic-dead/identity-live. |
| W2-5 | 04-F10 collider predicate ignores partition caps | **CONFIRMED** | `level_loader.gd:6131ff` (read this turn): `if dropped <= 0 and total <= total_cap: return true` — `building_cap`/`MAX_CURB_SHAPES` appear only in error string. Caps: `MAX_BUILDING_SHAPES=31_400`, `MAX_CURB_SHAPES=600`, `MAX_TOTAL_SHAPES=32_000`. |
| W2-6 | 08 ratchet floors 205/167/38 not 222/186/36; manifest red at HEAD | **CONFIRMED** | `git show HEAD:tools/gate_ratchet.json`: `tracked: 205` (:119), `reachable: 167` (:117). `git show HEAD:build/qa/retired_tests.txt:32` lists `probe_t08_red.gd`; `git ls-tree HEAD -- game/tests/probe_t08_red.gd` empty → retire entry orphaned at HEAD, corroborating 08 Leaf-A `222/185/38 FAIL`. |
| W2-7 | 04-F3 fallback env second owner | **CONFIRMED** | `mission_controller.gd:1083-1096` (read this turn): invented ambient 0.38, fog 0.008, glow 0.65/0.22. |
| W2-8 | 02 `st_port.json` 59→90 not 92 | **CONFIRMED** | WT `count: 90`; `git show HEAD:` `count: 59`. |
| W2-9 | P0-A HEAD preloads deleted `lockable_door.gd` | **CONFIRMED (prior turn)** | `git show HEAD:` ×3 files preload deleted path; staged-only fix. Corroborated by 03/07/08/09. |
| W2-10 | Tracker #449–#456 OPEN despite "Fixed" | **CONFIRMED (prior turn)** | `gh issue list` ×8 OPEN. |

## Corrections to Wave-1 imposed by Wave-2
- **04-F8 severity/wording:** Depth-0 found `horizon_falloff` consumed at `tat_sky.gdshader:165`; Wave-2 den/world (shader line-by-line) rules it **dead in the enabled branch** (primary colour path is curve-RGB) — adopt Wave-2/F8 as correct on the enabled path; Depth-0 "PARTIAL" over-read the pow fallback. M_Sky curve semantics remain UNVERIFIED — NEEDS UE5 DUMP. #450 deletions CONFIRMED at HEAD (den_world).
- **04-F10 collider caps (den_world §4c):** "partition caps unenforced / over-partition build passes" **REFUTED at creation** (caps enforced where shapes are created); **PARTIAL overall** — predicate + mission gate remain log-only. Fix direction stands (enforce in predicate/test), site broader than Wave-1 stated.
- **05 fairy (player_ai + 05 Leaves B/D):** CDO-citation-format flaw CONFIRMED, but numeric values **authored** (`extracted/json/.../BP_PickpocketFairy_FollowActor.json:625-630`); Wave-1 "unverifiable tool" framing REFUTED-in-part. Real P1s are false hold-acquire plumbing + missing distance-toggle verb; `FAIRY_FAIL_RADIUS_M=8.0` invented-CONFIRMED.
- **05 moth (player_ai):** survivor inventory CONFIRMED; "identity live" framing PARTIAL — moth is **not selectable anywhere** (absence-confirmed); risk is net/save-compat shims + stale comments, not gameplay.
- **P0-A test-file count (interact_rewrite §1b):** "+7 test files" REFUTED as an exact count (direction confirmed) — reconciled count is **11 test files at HEAD** (3 direct `load`/`preload`, 5 via `LOCKABLE_SCRIPT`, 3 via e2e helpers), all staged-fixed only. Use 11.
- **01 Claim-1 scope (parsers_gates §1):** Wave-1 "fixes worktree-only" is PARTIAL — `parse_tables.py`/`parse_materials.py` Wave-1 fixes **are committed** (`eb4d2b0f`, REFUTED-as-worktree-only); only enforcement plumbing (key contracts refresh, baseline stamps, `EXPECTED_FILE_DECREASES`, attestation) + `build_port_copy_table`/`st_port` refresh are worktree-only CONFIRMED. `gate_ratchet.json` byte-identical HEAD↔staged — no floor moved in any tree.
- **07 Lane-4 new P1 (post-Wave-2):** co-op client pause→Den abandon double-banks — HUD settle (`hud.gd:6592-6611`) has zero NetManager routing and sets only a HUD-local flag, so the host record banks again under a different `loot_run_id`; latent `_on_extracted` bypass wrapper (`mission_controller.gd:6874-6875`, P2, test-only callers). Full end-state matrix in `07` Lane-4 (§F2/F3).
- **06 Leaf-2 new P1:** `reaction_roles.gd:221-224` combat-cap reopen every ~6 s (prune at grace+1000 then recreate fresh); guard_alert bypass upgraded P2→P1.
- **05 mantle regen bypass (Depth-0 primary read):** `thief_character.gd` mantle branch `stamina + stamina_regen*delta` unconditional vs normal path gated on `_stamina_regen_delay_s <= 0.0` — CONFIRMED bypass of regen-delay window (05 Leaf-A pre-verified; full sweep pending lead).
- **05 Leaf-A pre-verified:** clamp gate `stamina <= 2.0` at `:3372` CONFIRMED read; speeds walk 3.6/sprint 5.4/crouch 1.8/jump 5.5 match Leaf-D §4 (exports, unbound from `character_movement.json`).

## Closure-round primary resolutions (orchestrator, extracted JSON)
- **DA_CharactersMetadata** (`extracted/json/Character/Player/DA_CharactersMetadata.json`, read this turn): exactly **2 characters**; both `ToolLoadoutConfig.LoadoutSlotBlocks = [PrimaryTool×1, SecondaryTool×2]`, `AbilityLoadoutConfig = [MovementAbility×1]`. Chameleon defaults Glamour+Smoke, Zipwire character defaults Zipwire+Smoke; AvailableLoadout adds Pickpocket/CuckooClock/MagicSlime to both. → 05 roster claims adjudicated: authored seats 1P+2S+1Move CONFIRMED; per-character *availability* differs only in Primary default tool (both lists otherwise identical), so 05-05 category-only gate is PARTIAL vs authored (Primary-restricted), not wholly invented. Moth: no third character — CONFIRMED absent.
- **Fairy CDO** (`extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json[2].Properties`, read this turn): `FairySpeed=450.0`, `FairyLifeDuration=20.0`, `MaximumFacingAngleToBlock=30.0` — authored values CONFIRMED (Wave-2 player_ai §2a). `FAIRY_FAIL_RADIUS_M=8.0` remains invented (no such property).
- **07 Lane-2 correction (concurrent):** #451 only partially closed (extra-spawner truncation + inert quest slot-cost plumbing) — supersedes 07's earlier "clean" for multi-slot; see updated 07 file.

## Still unverified (open Wave-2 debt)
- Swarm files `_wave2_*.md` absent; Depth-2 leaf lanes pending in 01 (B/C/E/F), 02 (6), 04 (B/E, F26–F44), 05 (A/B/C/D), 06 (3 passes), 07 (lanes 1/3/5 + lane-4 full table), 08 (B/C/E), 09 (eb4d2b0f/WT/claims leaves).
- UE5 semantics: M_Sky curve/horizon composition, volumetric sky-affect, fog density scale (0.03), RectLight mapping, Dash/fairy/noise constants, Den KF visuals (KF020/KF021 mismatch), deco manager contract. All remain `UNVERIFIED — NEEDS UE5 DUMP` in domain files.
- Runtime behaviour (compile/pass counts) was out of scope by brief (no make/Godot); summary PASS counts remain unproven, not refuted by execution.

## Counts after Wave-2 corrections
P0 root causes: 1 (P0-A) + 2 gate/summary artefacts (P0-B/C staged) — unchanged. 04-F8 reclassified PARTIAL (P1 count −0 net: F8→F8b merged). No Wave-1 P0/P1 was REFUTED outright this turn.
