# CYCLE 4 STATE — Thick As Thieves 1:1 port (2026-12-11)

Branch `dump2`, HEAD `a3e6e971` + fix commits `9943976e`…`2d97a58`.
Working tree: sibling-lane dirt only (materials 8-1, stash fix, UI leaf).

## Verified this cycle (live runs, verbatim tails quoted in commits)

- Missions/economy: £0 purchase gate, QG variant wiring (trait-gated
  union — A/B-proven pool/guard counts), KF104 S5.9 (£625 banked),
  B4 ledger dedupe. `LEDGER PASS 10/0`, `W7E fails=0`, `B4 11/0`,
  `C5 12/0`, `GUARD_CHECK PASS guards=42`.
- Pickpocket: Deployed gate, loot-type selector, zipwire trace cap,
  sprint storage-write adoption. `C10 fails=0/46`, `INPUT_AUDIT2
  fails=0/107`.
- Devices: beam null-power fail-closed, significance bands, turret
  near-clip. `EYES_BEAMS 21/0`, `DEVICE_LANE 11/0`, clinic 18/0.
- Audio/UI/Anim/AI/Core/Tools lane commits as listed in git log.
- Compile `686, broken: 0`; producers `--check PASS` after regen;
  schemas `GENERATED_SCHEMAS PASS`, `KEY_CONTRACTS PASS`.

## Gate status (last full parallel pass: 142 gates, 18 fails)

Fixed since: compile/m2 (contention timeouts, rerun PASS), gate_manifest
(suites 281–296 wired), producer_cli/producer_tests (standalone regen),
probe_auto_exposure + suites 52/159/173/183/98 re-pinned, wave2 leak
(time-bounded audio drain; bundle PASS 9/9), guard_positions/route_npcs
(variant composition), C10/input-audit2 (sprint).

Still open at write time:
- Stale-pin suites awaiting subset rerun confirmation: 52/98/123/159/
  173/183 (AEM meter default + 122-system census re-pins landed).
- Suite 97 investigator cap 1/3 vs 2/2 (inline leg; comments-only roster
  commit cannot explain it — determinism check on final rerun).
- e2e T2-06/T4-12 Niagara renderer data; A2 lounge C_97 + civ-count
  (same spawn family — recheck after variant fix).
- `oracle_gate` 241 UNRESIDENT — dump2 residency goal, not a code bug.
- `visual_gate` odiff binary missing on host (environment).
- `make audit`: 51 stamp drifts — refresh needs independent
  `APPROVED_BY` attestation (BETA-09); not fabricatable by agent.
- `gate_ratchet`: `measured_on c9442f18` stale; restamp ONLY from a
  clean rerun.

## Portfolio census (swarm-verified 2026-12-11)

- `PORT_DECISION`: 105 hits / 28 files. Legit (expansion-labelled):
  `parity_governance.gd`, radial binding, expansion slab — small.
  Bulk = unproven shipped behaviour → downgrade to STILL_UNVERIFIED
  RE gaps per owner rule (precedent: ladder + steer-rate already
  downgraded). Top files: mission_controller 17, thief_character 15,
  input_actions 9, guard_ai 8, weather_visuals 7.
- `STILL_UNVERIFIED`: 46 hits / 22 files. `INVENTED_IN_PORT`: 8 hits.
  TODO/FIXME/HACK: 0.
- Data locations verified on disk (see dump2 handoff): paks 2.8G,
  ref-build 3.6G, extracted 7.4G (json 12,545 exact), generated 592
  files exact. `/tmp/opencode/dump2` survived (36M) but is tmpfs —
  durable record is committed docs + producers.

## RE porting plan (from dump2 review, priority order)

1. **FTUE_P entry** — tutorial unplayable end-to-end; needs Ghidra Q1/Q2
   (travel early-out + FName ABI). Ghidra DoorProject analysis running
   in tmux (`ghidra_door`); verify state before spending queries.
2. **Door/clue/device activation** — vault interior island
   (`path_polys=0`), clue walker wedge 365.7cm. Collision-aware nav.
3. **N1+N7 loot/slot math** — GetRandomLootItem %/weights; quest pickup
   slot charges. Haul £ correctness.
4. **N2 hearing decay** — `SpeedOfSoundSq=0.0` live; guard alertness feel.
5. **Wire 37 producers into `make normalize`** — BT/BB/EQS/ABP (scaffolding
   exists, standalone-only), GAS EffectSets, anim DAM/BlendSpace sets,
   camera configs, `C_Ranking_EscapeOrderBonus` curve (0,100)(1,50)
   (2,25)(3,15), `BP_PhysicalCloth` tarp. Root cause for missing107:
   Exporter `Tables()` roots skip ClothSimulation/Matchmaking/etc.
   (`Makefile:85-108`) — fix roots, not parsers.
6. **PORT_DECISION downgrade sweep** — reclassify (b)-cluster labels to
   STILL_UNVERIFIED with named closers (list in census report).
7. **gdstyle sweep** — install, format all `.gd`, dead-code report.

## Next cycle entry criteria

- Failed-subset serialized rerun green (except oracle/visual env).
- Ratchet restamp from that clean run + checker PASS.
- `docs/loop/CYCLE_5_STATE.md` opened with RE queue above.
