# Adversarial audit — 2026-12-01 UTC (HEAD `bb1fc88`)

Read-only fleet audit of the TAT-2 Godot 4.7.2 port per `docs/AUDIT_PROMPT.md`.
No code fixes, no pushes, no generated-data regen. Destructive attacks in `/tmp` only.
Checkout left clean; this report is the allowed output exception.

- **Audit window:** 2026-11-30 → 2026-12-01 UTC
- **HEAD:** `bb1fc88` (merge PR #84, Alpha T2/T3 lanes), tree clean at open and close
- **Baseline:** handoff tip `a48f5ae` (Wave-1 PR #78); 6 commits ahead at audit time
- **Tools:** Godot `4.7.2.stable.official.ed1daf0bf` via `tools/godot`, `gh 2.104.0`
- **Steam reference:** read-only IoStore `appid 3341000` (never launched)
- **GPU:** one Godot at a time under `/tmp/opencode/tat2-godot.lock`; one
  self-deadlock hit and cleared (outer `flock` around `nav_runtime_probe.sh`,
  which self-locks at line 45 — inherited FD kept it stuck 2h17m; killed nav tree,
  Alpha's queued probe then acquired and ran)
- **Python:** `PYTHONPYCACHEPREFIX=$(mktemp -d)` for all Python-backed checks

## Lane verdicts

| Lane | Result | Evidence |
|---|---|---|
| Steam RE / core-loader | PASS, 2 LOW candidates filed | filelist 22005 (16791 TAT + 5214 Engine); scene-variants 222 / 70 override records on Templates/Buildings, Contract 02 `applied=0` known; spawners/buckets labelled approximations; guards 116 with bucket/layers; Niagara/fog/deferred-nav warnings counted not suppressed; usmap repo-relative + gitignored; `route_claim=none` policy enforced; `bash -n` + `py_compile` + `GENERATED_SCHEMAS PASS files=20`; parity rules 11/11 |
| Delta fidelity/perf | VERIFIED, 1 P3 recency note → #76 | beams 330/330 col-2 `max_axis_err 0.000006°` `clamped=0`; collision `min_coverage=0.869 dropped=0 planar_skipped=2 coverage_ppm=868852`; locks 162=152+10; UI 311/199/112 (producer **re-run live**, not log trust); audio 135 / VO 60 / AEM 77 / cubemap 51; P5 54 + 21 slices; texture 1567/796/1/0; E2E 311/311; run_tests 336 lines `fails=0`; nav 97; GC 55; KF27 9/9 reference-only scoping; `route_claim=none` 13/27 + 64/120; perf 78/78 wrapper-only, no VRAM/thermal claims found |
| Beta supply-chain | VERIFIED, 2 P3 watches filed | Godot hash `8d106cbe…` matches wrapper (others version-gated, documented); .NET `10.0.404` locked (`packages.lock` 44 deps, all `contentHash`); Oodle ZIP+lib SHA-256 verified pre-load; vgmstream r2168 hashes + traversal containment; `test_toolchain_pins` **72/72 live**; CI pins (`ubuntu-24.04`, py 3.11.18, SHA actions); consumers 28/28 + schemas `PASS files=20`; export `scenes/review/**` in every preset via ConfigFile parse; one-bit `/tmp` baseline mutation → `AUDIT FAILED` + attestation-tip mismatch (tamper-evident ×2); TAT2_* fail-closed defaults |
| Gamma security | 9 re-confirmed BROKEN → #74/#75 comments, no new issues | Held: tag/run-id/seed/out traversal refused exit 2, 0 `flock -c`, canary exit 1, spawn-override 8-case matrix, `p0b_capture.gd` exit 2 containment. Broken (all live `/tmp` proofs, mapped to open trackers): G-01 prefix lexical→`rm -rf`, G-02 CAPDIR executable shell text (`eval` marker), G-03 file-symlink `driver.log` truncate to 0B, G-04 finalization exit 0 (+`/tmp` litter), G-05 poststamp OUT unconstrained (mode 644), G-06 dynamic `flock -c` blind spot, G-07 missing `--usmap` traceback, G-08 manifest self-test non-hermetic, G-09 machine paths in 13 final logs (no secrets; `claim_token` prose only) |
| Visuals/geometry | VERIFIED headless, 2 doc drifts → #76 | beams 9 + landscape 7 + cubemap 51 (energy 0.001540) + AEM 77 + P5 54/21 + Den 12/44 + P1 91/49/44/31 + collision/locks/parity/cream/audit all re-ran green; 15 beam params exact (+1 port `radial_axis`); T2-04-C negatives present; light water-fill 160/16m + hero shadows; WorldGrid door/gate/fence scoped; grounded loot/civilian; slice-dot fix closed; 9 capture poses; KF27 side-on C_55-clear. No fresh GPU capture by lane design — pixel re-scores UNVERIFIABLE fresh, committed evidence self-consistent |
| Animation/AI/devices | VERIFIED, 1 doc drift → #76 | nav **97/0** clean rerun (221→80 / 216→64 / 11→4, 70°/2.5m door rule, `NavLink_71` kept-as-authored); StateTree shadow 65 + statetree 214 checks match round-2 (0/21 parity, `off` default, patrol-without-writer refused, `mutates()==false`); anims 995/995; Niagara 3695/1048/16 vs 3308/36 reconciled via `bAutoActivate`; takedown 1.74/1.76/2.39/2.41; M2.3 uncapped-fail vs `--fixed-fps 10` green = #81 exactly; DEVICES_RUNTIME 58512/0; C_20 pinned, S19/S20 gap recorded, pants closed |
| Alpha runtime | VERIFIED, sabotage red-proof green | compile 244/0; P1 safe 91 (Area7 `-15.109,26.12,82.775`, no 25.0 floor); blackjack boundary matrix; suites 89/90/T02-B; audit + ratchet PASS; locks 162; cream GREEN 5; beam GH 134 col-2; p1_beams 9/0; p1_doors 49/0; **full `run_tests.gd` `SUMMARY: fails=0` exit 0**; sabotage `INTERACT_RANGE` 1.75→2.50 (temp, reverted, tree clean) → `[phase C] FAIL … want 1.75/2.4`, `BLACKJACK_PROBE FAIL fails=1` — invariant tested, not vacuous |

## Findings filed (auto-open per owner approval)

- **#85** P3 docs: Thieves' Den port-copy cite `:362` → actually `:381` (+ HUD twin)
- **#86** P3 latent: `spawners.json sources` is `Array[String]` (records in `buckets`) — rename or assert
- **#87** watch P3: Godot >4.7.2 migration (CVE-2026-110734/35/36, Low/disputed, no upstream fix)
- **#88** watch P3: SkiaSharp CVE-2026-58641 re-evaluation on next upstream release
- **#76 comments:** D-01 aabb-assert recency (`cf15432` uncovered by `e4cb482` logs); KF27 5/9→8/9 + AGENTS 9→12/86→91 floor drifts; nav v1/v2 bidir split (35 vs 78/2)
- **#74 / #75 comments:** all 9 Gamma re-confirmed BROKEN with `bb1fc88` anchors, no new issues

## Open-issue state after audit

- Open: #13 (owner-only Cleanout capture), #74, #75 (gamma), #76 (delta docs/ratchet), #81 (M2.3 clock), #85–#88 (this audit)
- Closed verified with substance: #69–#73; W12 burndown #2–#4 #11 #24–#29 #31–#49 stay closed
- Dedupe map: M2.3→#81, pants→closed, `glow_falloff`/exposure→#76/#26, KF27 framing→closed #25, C_20/S19-S22→recorded, FFmpeg/Wwise→mitigations proven

## Residuals for remediation (no new proof needed)

1. Gamma G-01…G-09 in #74/#75 (highest player-adjacent risk: prefix `rm -rf`, CAPDIR injection, symlink redirect, exit-0 finalization)
2. Docs/ratchet bundle in #76 (D-01 gate-log refresh, KF27/FIDELITY numbers, AGENTS floors, nav split, V6-03/VO rationale)
3. Watches #87/#88 (act only on upstream releases; bump version+hash+stamp+note atomically)
4. Schema-clarity #85/#86 (comment-scale)
5. Human-blocked: #13 live capture, performance matrix (sustained/VRAM/thermal), KF27 `core_neutral` producer item, scene-variant live coverage, look adjudications

## Repro commands (from repo root)

```bash
export PYTHONPYCACHEPREFIX="$(mktemp -d)"
tools/godot --headless --path game --script res://tests/probe_lock_inventory.gd  # applied=162
tools/godot --headless --path game --script res://tests/test_w10a2_cream.gd       # GREEN 5
tools/godot --headless --path game --script res://tests/test_beam_geometry.gd    # 134 GH col-2
tools/godot --headless --path game --script res://tests/probe_p1_beams.gd        # 9/0
tools/godot --headless --path game --script res://tests/probe_p1_doors.gd        # 49/0
tools/godot --headless --path game --script res://tests/run_tests.gd            # SUMMARY fails=0
bash build/qa/nav_runtime_probe.sh        # 97/0, self-locks — never wrap in outer flock
make audit && make gate-ratchet
```
