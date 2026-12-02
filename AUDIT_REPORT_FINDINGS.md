# AUDIT_REPORT_FINDINGS: heretek-ai/tat-2
## Baseline
- **Commit SHA**: `64ec89d25a20918b6a04ded949657dd0d5b2279d`
- **Commit date**: 2026-12-01 17:46:33 -0500 (Merge pull request #193)
- **Audit UTC timestamp**: 2026-12-02T00:13:14Z
- **Tool versions**: Godot 4.7.2.stable (tools/godot), Python 3.x, ffmpeg/ffprobe, gh (BillyOutlast), actionlint, zizmor 1.33.1, gitleaks, trivy, shellcheck
- **Ground-truth inventory**: UE 5.5 build 62 .pak/.utoc/.ucas packages; 101 video files in /home/john/Videos/tat2_ref_20261127/ (route_lossless.mkv 600s, route_lossless_part3.mkv 600s, test10.mkv 10s, canonical clip 3840x2160 225.53s); KF01..KF30 (30 clean frames) in docs/reference/clip_1795033698901/
- **Checks that could not run**: vgmstream-cli/wwiser missing (audio deep decode); retoc/repak/umodel/FModel missing (no new UE5 extraction; ground truth came from extracted/json dump); perf matrix not run (thermal gate waived, host ~80 C); exported-binary FPS measurement environment-limited (5-29 fps sampled, not a valid 60 FPS verdict).
- **Working tree at audit start**: clean. Audit performed read-only; main checkout untouched except final AUDIT_REPORT_FINDINGS.md. Sabotage executed only in /tmp/tat2-audit-SgLq6o/wt and restored.
- **Existing GitHub issues snapshot**: 107 issues (open+closed) used for deduplication.

## Executive Verdict
The port is broadly functional and most gates are green on HEAD, but `make audit` is currently RED on a clean tree due to a stale producer baseline (23 mismatches) and a check-greps false positive on `build/qa/route_driver.sh:295`, and the gate manifest is red due to 3 orphaned probes. Two concrete UE5-authored numeric discrepancies were found (civilian wander/flee speeds), plus a real `_eval_keys` degenerate-boundary bug, a viewmodel placement regression (M2.3), an A2-WHITE material-binding defect (LensLamp), an unscorable route-audio capture contract, and several gate-honesty/allowlist issues. No P0 crashes, security boundary bypasses, leaked secrets, or committed retail assets were found; CI workflows are well-hardened (SHA-pinned, least-privilege, actionlint+zizmor clean). Top blockers for release readiness: stale audit baseline + check-greps (P1), orphan probes (P1), civilian speed drift (P1), and the gate-honesty defects that allow misconfigured allowlists to pass silently (P1).

## Prioritized Defect Matrix & Issue Index
| Finding ID | Priority | Claim | Area | Touch Surface | GitHub Issue | Summary |
|---|---|---|---|---|---|---|
| TAT2-PL-GATE-MANIFEST-ORPHAN-TESTS | P1 | Claim 4.3 | area:qa-gates | build/qa/gate_manifest.py, build/qa/run_final_gates.sh, b... | #198 | 3 orphan probes |
| TAT2-PL-RUNTIME-SMOKE-ALLOWLIST-UNTRACKED | P1 | Claim 4.3 | area:qa-gates | build/qa/runtime_smoke_scan.sh, .gitignore, build/qa/e2e_... | #199 | smoke allowlist gitignored |
| TAT2-RE-CIV-WALK-SPEED | P1 | Claim 1.2 | area:ue5-re-data | game/src/ai/civilian_npc.gd | #195 | civilian wander speed 1.4 vs authored 2.0 m/s |
| TAT2-SC-AUDIT-BASELINE-STALE | P1 | Claim 4.2 / 5.1 | area:ci-security-hygiene | tools/audit_baseline.json, tools/parse_*.py, tools/tat-ex... | #196 | make audit red (23 producer mismatches) |
| TAT2-SC-CHECK-GREPS-FALSE-POSITIVE | P1 | Claim 4.2 / 5.1 | area:ci-security-hygiene | build/qa/route_driver.sh, tools/check_literal_greps.py | #197 | route_driver.sh:295 flock line |
| TAT2-AV-AUDIOREF | P2 | Claim 2.5 | area:audio-wwise | build/qa/p0b_route.sh, build/qa/p0b_audio_stats.py | #210 | route audio capture unscorable by p0b_audio_stats |
| TAT2-AV-EVALKEYS | P2 | Claim 2.x | area:pipeline-export | game/src/core/game_data.gd | #140 (reopened) | _eval_keys degenerate equal-time boundary returns first value |
| TAT2-AV-TESTISOLATION | P2 | Claim 2.x | area:gameplay-ai | game/tests/run_tests.gd, game/src/missions/mission_contro... | #209 | suite 65 difficulty index contaminated by suite 34 |
| TAT2-PL-ANALYZE-COUNTS-HARDCODED-HEADLINES | P2 | Claim 4.5 | area:pipeline-export | audit/delta-fidelity/analyze_counts.py | #206 | doc string pins |
| TAT2-PL-CHECK-NAV-CENSUS-HARDCODED-EXPECTATIONS | P2 | Claim 4.5 | area:pipeline-export | build/qa/check_nav_census.py | #205 | authored totals hardcoded |
| TAT2-PL-PROBE-TURRET-TRACKING-HANG | P2 | Claim 4.1 | area:qa-gates | game/tests/probe_turret_tracking.gd | #207 | fails to compile (GameState not found) |
| TAT2-PL-RATCHET-ANALYZE-COUNTS-EXACT-PIN | P2 | Claim 4.5 | area:pipeline-export | audit/delta-fidelity/analyze_counts.py, tools/gate_ratche... | #203 | exact pins not floors |
| TAT2-PL-RATCHET-STALE-MEASURED-ON | P2 | Claim 4.3 | area:qa-gates | tools/gate_ratchet.json, tools/check_gate_ratchet.py | #202 | measured_on a0030f6 vs HEAD |
| TAT2-PL-RUNTIME-SMOKE-OVERSUBTRACTION-CLAMP | P2 | Claim 4.3 | area:qa-gates | build/qa/runtime_smoke_scan.sh | #204 | negative clamped to 0 |
| TAT2-RE-CIV-FLEE-SPEED | P2 | Claim 1.2 | area:ue5-re-data | game/src/ai/civilian_npc.gd | #200 | civilian flee 3.2 vs authored sprint 4.25 m/s |
| TAT2-RT-A2-WHITE-LENSLAMP | P2 | Claim 2.4 / 4.3 | area:rendering-lighting | game/src/devices/security_turret.gd | #208 | LensLamp binds material only via override |
| TAT2-RT-M2-1P-TOOL-FRONT | P2 | Claim 2.1/2.2/3.4 | area:rendering-lighting | game/src/player/thief_character.gd, game/tests/test_m2_pl... | #81 (comment) | M2.3 zipwire tool z=-0.046 vs threshold -0.05 |
| TAT2-SC-OCR-DANGEROUS-TRIGGER-SUPPRESSED | P2 | Claim 5.1 | area:ci-security-hygiene | .github/workflows/ocr.yml, Heretek-AI/.github (reusable) | #201 | issue_comment trigger suppressed |
| TAT2-AV-STALEGEN | P3 | Claim 2.x | area:pipeline-export | game/data/generated/gameplay/character_movement.json, too... | #224 | generated character_movement.json stale |
| TAT2-AV-UIPIXEL | P3 | Claim 2.4 | area:ui-hud | build/qa/capture_p5_ui.gd, build/qa/ui_pixel_stats.py, ga... | #225 | crank gem nearly dark (lit=0.002) and prompt clipping |
| TAT2-PL-CAPTURE-SCRIPTS-SET-PLUS-E | P3 | Claim 4.1 | area:qa-gates | build/qa/capture_e2e_parity.sh, capture_landscape.sh, cap... | #221 | 10 scripts disable errexit |
| TAT2-PL-CHECK-LANDSCAPE-UNGATED-DIAGNOSTIC | P3 | Claim 4.5 | area:pipeline-export | build/qa/check_landscape.py | #218 | no assertions |
| TAT2-PL-E2E-ERRSCAN-CEILING-HEADROOM | P3 | Claim 4.3 | area:qa-gates | build/qa/e2e_errscan.sh, build/qa/e2e_errscan_allowlist.txt | #216 | per-class maxima exceed measured counts |
| TAT2-PL-GATE-COUNT-HARDCODED | P3 | Claim 4.3 | area:qa-gates | build/qa/run_final_gates.sh | #222 | EXPECTED_GATES=64 manual constant |
| TAT2-PL-GLB-SLOTS-UNGATED-DIAGNOSTIC | P3 | Claim 4.5 | area:pipeline-export | build/qa/glb_slots.py | #217 | diagnostic not gated |
| TAT2-PL-MAKEFILE-USMAP-SILENT-FALLBACK | P3 | Claim 4.5 | area:pipeline-export | Makefile | #219 | USMAP fallback to main checkout |
| TAT2-PL-UID-FILES-NOT-GITIGNORED | P3 | Claim 4.1 | area:qa-gates | .gitignore, game/tests/*.gd.uid | #220 | .uid sidecars not ignored |
| TAT2-RE-CIV-WANDER-RADIUS | P3 | Claim 1.3 | area:ue5-re-data | game/src/ai/civilian_npc.gd | #211 | wander radius 6.0 has no authored source |
| TAT2-RE-EXTRACTION-CEILING | P3 | Claim 1.1 | area:ue5-re-data | tools/parse_audio_control.py, docs/FIDELITY_GAPS.md | #212 | music/bus/emitter/lockpick UMG unrecoverable |
| TAT2-RE-LOCKPICK-NATIVE-CDO | P3 | Claim 1.4 | area:ue5-re-data | build/qa/w10/check_lock_cdo.py | #213 | native TATSwingingDoor/TATLockableToggle CDO unreadable |
| TAT2-RT-PERF-UNVERIFIED | P3 | Claim 3.5 | area:pipeline-export | build/qa/measure_fps.sh, docs/PERFORMANCE.md | #223 | 60 FPS claim unverifiable on this host |
| TAT2-SC-OMO-TRACKED-BLOAT | P3 | Claim 5.4 | area:ci-security-hygiene | .omo/**, docs/reports/logs/**, .github/workflows/hygiene.yml | #215 | ~29 MB tracked evidence |
| TAT2-SC-ZIZMOR-SUPPRESSED-REFVERSION | P3 | Claim 5.5 | area:ci-security-hygiene | zizmor.yml | #214 | ref-version-mismatch suppressed |

## Findings

### TAT2-PL-GATE-MANIFEST-ORPHAN-TESTS (P1)
- **Claim**: Claim 4.3  |  **Area**: area:qa-gates  |  **Issue**: #198
- **Summary**: HEAD added three tracked probes (probe_safe_dressing, probe_turret_120_122, probe_turret_tracking) without registering or retiring them; gate_manifest.py fails closed on orphans, so the gate is red. ratchet tracked floor also stale (115 vs 118).
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/gate_manifest.py` - Expected files modified by fix: `build/qa/gate_manifest.py, build/qa/run_final_gates.sh, build/qa/retired_tests.txt, game/tests/probe_safe_dressing.gd, game/tests/probe_turret_120_122.gd, game/tests/probe_turret_tracking.gd`
- **Repro command**: `python3 build/qa/gate_manifest.py`
- **Verbatim output**: `tracked=118 reachable=76 retired=39 orphans=3 (FAIL)`
- **Root cause**: New tracked tests neither reachable from an entry point nor listed in retired_tests.txt.
- **Cross-examination**: BETA lane identified; verified orphans=3. probe_turret_tracking also fails to compile (GameState not found).
- **Verification command**: `Register the three in run_final_gates.sh (and raise ratchet tracked floor) or retire with reasons; probe_turret_tracking must be fixed or retired.`

### TAT2-PL-RUNTIME-SMOKE-ALLOWLIST-UNTRACKED (P1)
- **Claim**: Claim 4.3  |  **Area**: area:qa-gates  |  **Issue**: #199
- **Summary**: Unlike e2e_errscan_allowlist.txt (tracked), runtime_smoke_allowlist.txt is gitignored by the broad build/qa/* rule, so site-specific suppressions live only on one machine and cannot be reviewed. Scanner reads it if present with no audit trail.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/runtime_smoke_scan.sh` - Expected files modified by fix: `build/qa/runtime_smoke_scan.sh, .gitignore, build/qa/e2e_errscan_allowlist.txt`
- **Repro command**: `git check-ignore build/qa/runtime_smoke_allowlist.txt`
- **Verbatim output**: `build/qa/runtime_smoke_allowlist.txt (ignored)`
- **Root cause**: runtime_smoke_scan.sh reads external allowlist if present; no tracked counterpart.
- **Cross-examination**: BETA lane identified.
- **Verification command**: `Track the file (add !build/qa/runtime_smoke_allowlist.txt) or remove external override and fold patterns into embedded defaults.`

### TAT2-RE-CIV-WALK-SPEED (P1)
- **Claim**: Claim 1.2  |  **Area**: area:ue5-re-data  |  **Issue**: #195
- **Summary**: Civilian wander speed is hardcoded to 1.4 m/s, but the authored NPC movement component (BP_NPC_Base, inherited by BP_CivilianBase) sets MaxWalkSpeed = 200 cm/s = 2.0 m/s. Every civilian wanders 30% slower than authored.
- **Ground truth**: - **UE 5.5 Build**: extracted/json/Character/NPCs/BP_NPC_Base.json CharMoveComp.MaxWalkSpeed = 200.0 (cm/s) - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `game/src/ai/civilian_npc.gd` - Expected files modified by fix: `game/src/ai/civilian_npc.gd`
- **Repro command**: `python3 -c "import json; d=json.load(open('extracted/json/Character/NPCs/BP_NPC_Base.json')); [print('MaxWalkSpeed:',o['Properties']['MaxWalkSpeed']) for o in d if o.get('Name')=='CharMoveComp']" ; grep -n WALK_SPEED_M_S game/src/ai/civilian_npc.gd`
- **Verbatim output**: `MaxWalkSpeed: 200.0 ; 57:const WALK_SPEED_M_S: float = 1.4`
- **Root cause**: BP_CivilianBase inherits BP_NPC_Base's TATCharacterAIMovement component; the cook serialises the delta so MaxWalkSpeed is absent on the civilian CDO and lives on the native/archetype parent. The port treated that absence as 'no authored source' and substituted 1.4 m/s.
- **Cross-examination**: UE5-RE lane identified; ALPHA/BETA did not refute. Cross-exam: constants verified against extracted dump; no other lane contradicted.
- **Verification command**: `grep -n 'MaxWalkSpeed' extracted/json/Character/NPCs/BP_NPC_Base.json (expect 200.0); after fix WALK_SPEED_M_S == 2.0`

### TAT2-SC-AUDIT-BASELINE-STALE (P1)
- **Claim**: Claim 4.2 / 5.1  |  **Area**: area:ci-security-hygiene  |  **Issue**: #196
- **Summary**: audit_baseline.json (written 2026-11-30T18:18:28Z) was not refreshed after later producer/extractor commits, so 23 producer source hashes and 2 output-content hashes no longer match. make audit exits non-zero on a clean tree.
- **Ground truth**: - **UE 5.5 Build**: N/A (producer baseline) - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `tools/audit_baseline.json` - Expected files modified by fix: `tools/audit_baseline.json, tools/parse_*.py, tools/tat-extract/Program.cs, tools/tat-extract/Exporter.cs`
- **Repro command**: `python3 tools/manifest_audit.py --min-coverage 0.99 --min-exact-coverage 0.99 --require-usmap`
- **Verbatim output**: `FAIL: baseline: producer tools/parse_state_tree.py changed since the baseline (sha256 1819d2c4fe62 -> 92718df11b06); ... (23 producer mismatches total)`
- **Root cause**: audit_baseline.json stale relative to current producers; not regenerated at merged HEAD.
- **Cross-examination**: GAMMA lane identified; BETA confirmed make audit red. Cross-exam: make audit exit 2 reproduced by ALPHA too.
- **Verification command**: `make audit -> exit 0 after maintainer runs make normalize + refresh-stamps at merged HEAD`

### TAT2-SC-CHECK-GREPS-FALSE-POSITIVE (P1)
- **Claim**: Claim 4.2 / 5.1  |  **Area**: area:ci-security-hygiene  |  **Issue**: #197
- **Summary**: check_literal_greps flags build/qa/route_driver.sh:295 because TMPLOG is assigned via mktemp command substitution (tainted), and the same logical flock line pipes to tee "$TMPLOG", tripping the indirect-dynamic rule. Breaks make audit on HEAD.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/route_driver.sh` - Expected files modified by fix: `build/qa/route_driver.sh, tools/check_literal_greps.py`
- **Repro command**: `make check-greps`
- **Verbatim output**: `LITERAL_GREPS FAIL build/qa/route_driver.sh:295: flock-c: ... | tee "$TMPLOG" [indirect-dynamic] ; make: *** [Makefile:192: check-greps] Error 1`
- **Root cause**: TMPLOG tainted by command substitution; scanner cannot distinguish path-valued from option-valued substitution. Either avoid tainted var on flock logical line or exempt documented safe sink.
- **Cross-examination**: GAMMA primary; ALPHA independently reproduced (TAT2-RT-AUDIT-LITERAL-GREP-ROUTE-DRIVER). Merged into this single finding.
- **Verification command**: `make check-greps -> LITERAL_GREPS PASS ... flock_c_hits=0 and make audit reaches manifest_audit`

### TAT2-AV-AUDIOREF (P2)
- **Claim**: Claim 2.5  |  **Area**: area:audio-wwise  |  **Issue**: #210
- **Summary**: Route capture marks carry beat="" (labels like 'S01_startscreen' instead of 'S01') and the WAV is named audio.wav, but p0b_audio_stats.py keys off mark.beat and audio_on.wav. Result: P0B_AUDIO_FAIL no audio_*.wav and ref_compare=none for every mark; no route beat is actually compared.
- **Ground truth**: - **UE 5.5 Build**: docs/reference/clip_1795033698901/KEYFRAME_INDEX.md sec 4 (per-segment dBFS) - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/p0b_route.sh` - Expected files modified by fix: `build/qa/p0b_route.sh, build/qa/p0b_audio_stats.py`
- **Repro command**: `python3 build/qa/p0b_audio_stats.py --capture-dir build/qa/p0b_route/route2-clean`
- **Verbatim output**: `P0B_AUDIO_FAIL no audio_*.wav ; ref_compare=none for all marks`
- **Root cause**: Capture/tool contract mismatch: beat vs label, audio.wav vs audio_on.wav.
- **Cross-examination**: PARITY-AV lane.
- **Verification command**: `After change, --route comparison prints ref_compare values other than none for route beats.`

### TAT2-AV-EVALKEYS (P2)
- **Claim**: Claim 2.x  |  **Area**: area:pipeline-export  |  **Issue**: #140 (reopened)
- **Summary**: _eval_keys leading-time early return (x <= first.Time -> first.Value) bypasses the degenerate is_equal_approx(t0,t1) -> v1 branch, so equal-time keys at their own time return the first value (5.0) instead of the last (9.0). Suite 65 expects 9.0.
- **Ground truth**: - **UE 5.5 Build**: N/A (authored curve semantics) - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `game/src/core/game_data.gd` - Expected files modified by fix: `game/src/core/game_data.gd`
- **Repro command**: `tools/godot --headless --path game --script res://tests/run_tests.gd  (suite 65)`
- **Verbatim output**: `FAIL: 65 _eval_keys lerp/degenerate`
- **Root cause**: Leading-time early return bypasses degenerate branch. Related to closed issue #140 (curve semantics overclaims).
- **Cross-examination**: PARITY-AV lane applied a fix (walk leading equal-time run, return last) and verified suite 65 passes; reverted here to keep audit read-only. Root cause confirmed by code inspection.
- **Verification command**: `Suite 65 lerp/degenerate passes (no FAIL line).`

### TAT2-AV-TESTISOLATION (P2)
- **Claim**: Claim 2.x  |  **Area**: area:gameplay-ai  |  **Issue**: #209
- **Summary**: MissionController._ready publishes current_difficulty_index even during test scene instantiation (suite 34 deploys a mission), leaking state into suite 65, which needs current_difficulty_index < 0 to exercise the quest-graph endgame path (expects 300s).
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `game/tests/run_tests.gd` - Expected files modified by fix: `game/tests/run_tests.gd, game/src/missions/mission_controller.gd, game/src/core/game_state.gd`
- **Repro command**: `tools/godot --headless --path game --script res://tests/run_tests.gd  (suite 65)`
- **Verbatim output**: `FAIL: 65 KF13>ladder>QG endgame precedence`
- **Root cause**: State leak from suite 34 scene deploy into suite 65. PARITY-AV added clear_difficulty_index() helper + call; reverted to keep audit read-only. Underlying leak (publish on _ready during tests) remains.
- **Cross-examination**: PARITY-AV lane; cross-exam: root cause (MissionController._ready publishes difficulty) confirmed by code path.
- **Verification command**: `Suite 65 KF13>ladder>QG endgame precedence passes (no FAIL line).`

### TAT2-PL-ANALYZE-COUNTS-HARDCODED-HEADLINES (P2)
- **Claim**: Claim 4.5  |  **Area**: area:pipeline-export  |  **Issue**: #206
- **Summary**: Delta-fidelity relies on exact string matches in prose docs (contract_table_ui.gd:381, 336 PASS, 311/311); a documentation refresh can silently satisfy the gate without evidence.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `audit/delta-fidelity/analyze_counts.py` - Expected files modified by fix: `audit/delta-fidelity/analyze_counts.py`
- **Repro command**: `grep -n 'contract_table_ui.gd:381\|336 PASS\|311/311' audit/delta-fidelity/analyze_counts.py | head`
- **Verbatim output**: `string-pinned tokens present`
- **Root cause**: Gate anchors to prose rather than committed logs.
- **Cross-examination**: BETA lane.
- **Verification command**: `Anchor checks to committed logs only, not prose.`

### TAT2-PL-CHECK-NAV-CENSUS-HARDCODED-EXPECTATIONS (P2)
- **Claim**: Claim 4.5  |  **Area**: area:pipeline-export  |  **Issue**: #205
- **Summary**: Authored nav totals (80/64/4 links, 78/60/4 bidir, etc.) are hardcoded constants in EXPECT, not derived from the producer; no automatic re-baseline path, so legitimate asset changes fail the gate.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/check_nav_census.py` - Expected files modified by fix: `build/qa/check_nav_census.py`
- **Repro command**: `sed -n '1,80p' build/qa/check_nav_census.py | grep -n EXPECT`
- **Verbatim output**: `EXPECT dict with hardcoded counts`
- **Root cause**: Hardcoded expectations require manual edits for any real data change.
- **Cross-examination**: BETA lane; sabotage S3 verified fail on wrong count.
- **Verification command**: `Generate EXPECT from a manifest sidecar or add a reviewed refresh command.`

### TAT2-PL-PROBE-TURRET-TRACKING-HANG (P2)
- **Claim**: Claim 4.1  |  **Area**: area:qa-gates  |  **Issue**: #207
- **Summary**: probe_turret_tracking.gd fails to compile headless: 'Identifier not found: GameState' at security_turret.gd:196, then 'Nonexistent function new' at _run:119. Dead code that can never pass; also an orphan (gate manifest).
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `game/tests/probe_turret_tracking.gd` - Expected files modified by fix: `game/tests/probe_turret_tracking.gd`
- **Repro command**: `tools/godot --headless --path game --script res://tests/probe_turret_tracking.gd`
- **Verbatim output**: `SCRIPT ERROR: Compile Error: Identifier not found: GameState ; Invalid call. Nonexistent function 'new' in base 'GDScript'.`
- **Root cause**: Probe cannot compile under current autoload/class setup; GameState reference unresolved when device script loads.
- **Cross-examination**: BETA lane; verified compile failure.
- **Verification command**: `Run with timeout and capture full log; fix or retire.`

### TAT2-PL-RATCHET-ANALYZE-COUNTS-EXACT-PIN (P2)
- **Claim**: Claim 4.5  |  **Area**: area:pipeline-export  |  **Issue**: #203
- **Summary**: analyze_counts.py hard-pins exact values (== 244, tracked == 115, reachable == 76, poses == 9) instead of >= floors, coupling doc claims to ratchet internals; raising a floor requires simultaneous edits.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `audit/delta-fidelity/analyze_counts.py` - Expected files modified by fix: `audit/delta-fidelity/analyze_counts.py, tools/gate_ratchet.json`
- **Repro command**: `grep -n '== 244\|tracked == 115\|reachable == 76\|poses == 9' audit/delta-fidelity/analyze_counts.py`
- **Verbatim output**: `exact-match assertions present`
- **Root cause**: Analyzer uses exact equality, so count drift requires coordinated code+doc edits rather than a floor raise.
- **Cross-examination**: BETA lane.
- **Verification command**: `Change pins to >= or regenerate together.`

### TAT2-PL-RATCHET-STALE-MEASURED-ON (P2)
- **Claim**: Claim 4.3  |  **Area**: area:qa-gates  |  **Issue**: #202
- **Summary**: gate_ratchet.json measured_on is a0030f6 while HEAD is 64ec89d; compile floor 244 vs actual 247. Floors are minimums so it stays green, masking drift.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `tools/gate_ratchet.json` - Expected files modified by fix: `tools/gate_ratchet.json, tools/check_gate_ratchet.py`
- **Repro command**: `git rev-parse HEAD; grep measured_on tools/gate_ratchet.json`
- **Verbatim output**: `64ec89d... ; measured_on a0030f6`
- **Root cause**: Ratchet stamped at older commit and never re-stamped after merges; floors lag actual counts.
- **Cross-examination**: BETA lane; GAMMA confirmed gate-ratchet PASS on stale stamp.
- **Verification command**: `Re-run make gate-ratchet at HEAD and update measured_on.`

### TAT2-PL-RUNTIME-SMOKE-OVERSUBTRACTION-CLAMP (P2)
- **Claim**: Claim 4.3  |  **Area**: area:qa-gates  |  **Issue**: #204
- **Summary**: When an allowlist regex matches non-error lines, RAW - ALLOWED can go negative; code clamps ERRORS=0, silently passing a misconfigured allowlist.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/runtime_smoke_scan.sh` - Expected files modified by fix: `build/qa/runtime_smoke_scan.sh`
- **Repro command**: `grep -n 'ERRORS.*-lt 0' build/qa/runtime_smoke_scan.sh`
- **Verbatim output**: `if [ "$ERRORS" -lt 0 ]; then ERRORS=0; fi`
- **Root cause**: Clamp converts a misconfigured allowlist into a green gate.
- **Cross-examination**: BETA lane.
- **Verification command**: `Make negative ERRORS a failure (exit 1) instead of clamping.`

### TAT2-RE-CIV-FLEE-SPEED (P2)
- **Claim**: Claim 1.2  |  **Area**: area:ue5-re-data  |  **Issue**: #200
- **Summary**: Civilian flee speed hardcoded to 3.2 m/s; authored NPC sprint (BP_NPC_Base MaxWalkSpeed 200 + SprintSpeedIncrementBase 225 + Forward 0) = 425 cm/s = 4.25 m/s, using the same increment rule as the player.
- **Ground truth**: - **UE 5.5 Build**: extracted/json/Character/NPCs/BP_NPC_Base.json CharMoveComp: MaxWalkSpeed=200.0, SprintSpeedIncrementBase=225.0, SprintSpeedIncrementForward=0.0 - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `game/src/ai/civilian_npc.gd` - Expected files modified by fix: `game/src/ai/civilian_npc.gd`
- **Repro command**: `python3 -c "import json; d=json.load(open('extracted/json/Character/NPCs/BP_NPC_Base.json')); [print({k:o['Properties'][k] for k in ('MaxWalkSpeed','SprintSpeedIncrementBase','SprintSpeedIncrementForward')}) for o in d if o.get('Name')=='CharMoveComp']"`
- **Verbatim output**: `{'MaxWalkSpeed': 200.0, 'SprintSpeedIncrementBase': 225.0, 'SprintSpeedIncrementForward': 0.0}`
- **Root cause**: No DA_AIStatesToSpeed row for civilians, but inherited NPC movement component authors a sprint speed of 4.25 m/s via the same increment rule used for the player. Port substituted 3.2 m/s. If civilians should never sprint, document as port decision.
- **Cross-examination**: UE5-RE lane; cross-exam confirmed authored sprint formula.
- **Verification command**: `same grep; expected authored sprint 4.25 m/s`

### TAT2-RT-A2-WHITE-LENSLAMP (P2)
- **Claim**: Claim 2.4 / 4.3  |  **Area**: area:rendering-lighting  |  **Issue**: #208
- **Summary**: LensLamp sphere binds its unshaded material only via material_override; the A2-WHITE audit samples surface materials (surface_get_material), so the mesh reads as glTF-default white. Same class as the documented SafeRoomPortalOutline fix.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `game/src/devices/security_turret.gd` - Expected files modified by fix: `game/src/devices/security_turret.gd`
- **Repro command**: `tools/godot --headless --path game --script res://tests/e2e/run_e2e_tests.gd -- --tier=a2`
- **Verbatim output**: `A2_WHITE unexplained key=<no ue_mesh> MeshInstance3D count=229 sample=/root/.../LensLamp detail=[0]null(glTF-default) ; FAIL: [A2-WHITE] no unexplained near-white visible mesh ... ; SUMMARY: fails=1 passed=21 total=22`
- **Root cause**: security_turret.gd _build() sets _lamp.material_override = _lamp_mat but never binds on the surface, so the A2-WHITE surface sampler reads glTF default white.
- **Cross-examination**: ALPHA lane; cross-exam: code inspection confirms material_override only at line 294.
- **Verification command**: `Same command must print SUMMARY: fails=0 passed=22 total=22.`

### TAT2-RT-M2-1P-TOOL-FRONT (P2)
- **Claim**: Claim 2.1/2.2/3.4  |  **Area**: area:rendering-lighting  |  **Issue**: #81 (comment)
- **Summary**: M2.3 asserts the zipwire 1P tool sits in front of the camera (z < -0.05). Baseline recorded z=-0.094 (PASS); this environment measures z=-0.0467 (FAIL). Tool is still in front but below the 0.05 m guard. Open issue #81 tracks host-frame-pacing root cause.
- **Ground truth**: - **UE 5.5 Build**: N/A (UE5 viewmodel not directly comparable) - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `game/src/player/thief_character.gd` - Expected files modified by fix: `game/src/player/thief_character.gd, game/tests/test_m2_player.gd`
- **Repro command**: `tools/godot --headless --path game --script res://tests/test_m2_player.gd`
- **Verbatim output**: `FAIL: M2.3 1P anim check failed: zw=true(AN_ThiefNisha_Zipwire_StandIdle) cam_pos=(..., -0.0467); M2_SUMMARY: fails=1`
- **Root cause**: Zipwire idle animation hand-bone transform now places tool root only 0.047 m in front of camera. Arm skeleton/animation GLB mtimes unchanged since 2026-11-21; no code change to FP_TOOL_BONES. Likely data/import-cache drift or retargeting regression in animation_library.gd. Needs owner investigation; not fixed here (would require weakening assertion).
- **Cross-examination**: ALPHA primary (TAT2-RT-M2-1P-TOOL-FRONT); PARITY-AV independently found same failure (TAT2-AV-M2ANIM). Merged. Open issue #81 exists -> comment with fresh proof rather than new issue.
- **Verification command**: `Re-run after any arm/anim change; expect tool_in_cam.z < -0.05. Also see #81.`

### TAT2-SC-OCR-DANGEROUS-TRIGGER-SUPPRESSED (P2)
- **Claim**: Claim 5.1  |  **Area**: area:ci-security-hygiene  |  **Issue**: #201
- **Summary**: The issue_comment trigger's dangerous-triggers audit is suppressed inline. Mitigations (association gating + explicit command prefix + least-privilege + no PR-code execution) are documented and re-checked in a reusable workflow in another repo, which cannot be audited from this tree.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `.github/workflows/ocr.yml` - Expected files modified by fix: `.github/workflows/ocr.yml, Heretek-AI/.github (reusable)`
- **Repro command**: `grep -n 'zizmor: ignore' .github/workflows/ocr.yml`
- **Verbatim output**: `issue_comment: # zizmor: ignore[dangerous-triggers] ...`
- **Root cause**: Suppression disables zizmor's dangerous-triggers check for the issue_comment trigger; the gating lives in an unauditable reusable workflow.
- **Cross-examination**: GAMMA lane; cross-exam: zizmor reports 1 ignored, 5 suppressed.
- **Verification command**: `Audit Heretek-AI/.github/.github/workflows/ocr-review.yml for the same gating and record its SHA; re-run zizmor with suppression removed.`

### TAT2-AV-STALEGEN (P3)
- **Claim**: Claim 2.x  |  **Area**: area:pipeline-export  |  **Issue**: #224
- **Summary**: Generated character_movement.json was stale relative to producer (missing wall_climbable_surfaces / surface_wall_climb_by_name keys); M2.0b wall-climb gate failed. Regenerating via producer restores them. Gitignored, so per-worktree regeneration required; fresh worktree must run make normalize. Related to closed #125.
- **Ground truth**: - **UE 5.5 Build**: N/A (producer) - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `game/data/generated/gameplay/character_movement.json` - Expected files modified by fix: `game/data/generated/gameplay/character_movement.json, tools/parse_gameplay.py`
- **Repro command**: `python3 tools/parse_gameplay.py --check`
- **Verbatim output**: `CHECK FAILED: 2 drifted file(s) (character_movement.json, player_tools.json)`
- **Root cause**: Generated data out of date vs producer.
- **Cross-examination**: PARITY-AV lane regenerated via producer; noted as operational requirement.
- **Verification command**: `parse_gameplay --check clean for those files after make normalize`

### TAT2-AV-UIPIXEL (P3)
- **Claim**: Claim 2.4  |  **Area**: area:ui-hud  |  **Issue**: #225
- **Summary**: ui_pixel_stats on P5 captures: crank shot gem lit=0.002 (essentially fully dark) at both 1280 and 1920; safe_room gem lit=0.012. Prompt ROIs report clip=top/bottom at both resolutions; secondary prompt clip=top,bottom on doors shot. Needs visual adjudication; recorded as measurement, not verdict.
- **Ground truth**: - **UE 5.5 Build**: docs/reference/clip_1795033698901/_build/hud-semantics.md (Light Gem lit sector = exposure amount/direction) - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/capture_p5_ui.gd` - Expected files modified by fix: `build/qa/capture_p5_ui.gd, build/qa/ui_pixel_stats.py, game/src/ui/hud.gd`
- **Repro command**: `python3 build/qa/ui_pixel_stats.py --dir /tmp/opencode/p5-ui-captures/20261201T050402Z`
- **Verbatim output**: `crank@... gem lit=0.002 ; doors@... prompt_secondary ... clip=top,bottom`
- **Root cause**: Either gem lit sector not responding to crank pose lighting, or capture pose places player in deep shadow; prompt clipping suggests ROI margins too tight.
- **Cross-examination**: PARITY-AV lane; cross-exam: measurement only, visual adjudication pending.
- **Verification command**: `Re-capture crank pose and compare gem lit fraction to safe_room (0.012)`

### TAT2-PL-CAPTURE-SCRIPTS-SET-PLUS-E (P3)
- **Claim**: Claim 4.1  |  **Area**: area:qa-gates  |  **Issue**: #221
- **Summary**: 10 capture/perf scripts use set +e combined with || true, so failures can be swallowed. Not gates but fail-open by construction.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/capture_e2e_parity.sh` - Expected files modified by fix: `build/qa/capture_e2e_parity.sh, capture_landscape.sh, capture_lighting.sh, capture_track_c.sh, capture_vf.sh, run_vulkan_tests.sh, run_vulkan_vf_test.sh, capture_zipwire_hang.sh, run_perf_matrix.sh, perf_probe.sh`
- **Repro command**: `grep -RIn 'set +e' build/qa | wc -l`
- **Verbatim output**: `10`
- **Root cause**: Capture/perf scripts disable errexit locally.
- **Cross-examination**: BETA lane.
- **Verification command**: `Audit each; convert to explicit error handling or mark perf-only`

### TAT2-PL-CHECK-LANDSCAPE-UNGATED-DIAGNOSTIC (P3)
- **Claim**: Claim 4.5  |  **Area**: area:pipeline-export  |  **Issue**: #218
- **Summary**: check_landscape.py reads extracted/json/Maps/Guildhall/Guildhall_Landscape.json and prints; not a gate, no assertions, no fail-closed. Landscape invariants only checked by probe_landscape_mask.gd (headless, different concern).
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/check_landscape.py` - Expected files modified by fix: `build/qa/check_landscape.py`
- **Repro command**: `python3 build/qa/check_landscape.py | head`
- **Verbatim output**: `prints only, no assertions`
- **Root cause**: One-off diagnostic.
- **Cross-examination**: BETA lane.
- **Verification command**: `Add assertions or retire`

### TAT2-PL-E2E-ERRSCAN-CEILING-HEADROOM (P3)
- **Claim**: Claim 4.3  |  **Area**: area:qa-gates  |  **Issue**: #216
- **Summary**: Ceilings 33/2/578; fd max 500 vs measured 480, font max 10 vs measured 8 => 20+ lines of headroom that can hide new errors of allowlisted classes.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/e2e_errscan.sh` - Expected files modified by fix: `build/qa/e2e_errscan.sh, build/qa/e2e_errscan_allowlist.txt`
- **Repro command**: `grep -n 'CEILING\|MIN_TOTAL\|max' build/qa/e2e_errscan.sh | head`
- **Verbatim output**: `ceilings 33/2/578 ; fd max 500, font max 10`
- **Root cause**: Reviewed raises added bounded headroom (documented) but per-class maxima exceed measured counts.
- **Cross-examination**: BETA lane.
- **Verification command**: `Tighten maxima to measured counts or document headroom rationale per class`

### TAT2-PL-GATE-COUNT-HARDCODED (P3)
- **Claim**: Claim 4.3  |  **Area**: area:qa-gates  |  **Issue**: #222
- **Summary**: run_final_gates.sh asserts an executed-count via a manual EXPECTED_GATES=64 constant; a skipped gate with unchanged count can pass the assertion.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/run_final_gates.sh` - Expected files modified by fix: `build/qa/run_final_gates.sh`
- **Repro command**: `grep -n 'EXPECTED_GATES' build/qa/run_final_gates.sh`
- **Verbatim output**: `EXPECTED_GATES=64`
- **Root cause**: Executed-count assertion is a manual constant, not derived from the gate list.
- **Cross-examination**: BETA lane.
- **Verification command**: `Derive count from declared gates or assert gate names`

### TAT2-PL-GLB-SLOTS-UNGATED-DIAGNOSTIC (P3)
- **Claim**: Claim 4.5  |  **Area**: area:pipeline-export  |  **Issue**: #217
- **Summary**: glb_slots.py hardcodes six GLB paths and is not invoked by run_final_gates.sh or make; missing GLB returns 2 (fail-closed) but never runs in CI. Hardcoded asset paths drift from current extraction.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/glb_slots.py` - Expected files modified by fix: `build/qa/glb_slots.py`
- **Repro command**: `python3 build/qa/glb_slots.py; echo exit=$?`
- **Verbatim output**: `exit 2 on missing GLB (but never invoked by gates)`
- **Root cause**: Diagnostic script with no gate wiring.
- **Cross-examination**: BETA lane.
- **Verification command**: `Wire into audit or retire with reason`

### TAT2-PL-MAKEFILE-USMAP-SILENT-FALLBACK (P3)
- **Claim**: Claim 4.5  |  **Area**: area:pipeline-export  |  **Issue**: #219
- **Summary**: make json/extract resolve USMAP from main checkout when worktree lacks tools/ue4ss/output, masking missing inputs; make audit uses --require-usmap (fail-closed) but other targets do not.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `Makefile` - Expected files modified by fix: `Makefile`
- **Repro command**: `grep -n 'ue4ss/output\|MAIN_CHECKOUT\|USMAP' Makefile | head`
- **Verbatim output**: `fallback present`
- **Root cause**: Fallback contradicts fail-closed audit stance for non-audit targets.
- **Cross-examination**: BETA lane.
- **Verification command**: `Require USMAP explicitly for all targets or document the fallback`

### TAT2-PL-UID-FILES-NOT-GITIGNORED (P3)
- **Claim**: Claim 4.1  |  **Area**: area:qa-gates  |  **Issue**: #220
- **Summary**: Godot import generates *.uid sidecars (probe_safe_dressing, probe_turret_120_122, probe_turret_tracking) that are untracked; .gitignore has no *.uid rule, so they pollute working trees and can be accidentally committed.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `.gitignore` - Expected files modified by fix: `.gitignore, game/tests/*.gd.uid`
- **Repro command**: `git status --short | grep '\.uid'`
- **Verbatim output**: `?? game/tests/probe_*.gd.uid`
- **Root cause**: Import sidecars not ignored.
- **Cross-examination**: BETA lane.
- **Verification command**: `Add *.uid to .gitignore (confirm no tracked .uid needed)`

### TAT2-RE-CIV-WANDER-RADIUS (P3)
- **Claim**: Claim 1.3  |  **Area**: area:ue5-re-data  |  **Issue**: #211
- **Summary**: WANDER_RADIUS_M = 6.0 m has no authored source (searched BP_CivilianBase, BP_NPC_Base, AIC_Civilian, DA_DetectionSettings_Civilian). Labelled approximation is accurate; record as HARD_LIMIT.
- **Ground truth**: - **UE 5.5 Build**: none found (grep WanderRadius/Wander.*Radius in extracted/json -> no matches) - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `game/src/ai/civilian_npc.gd` - Expected files modified by fix: `game/src/ai/civilian_npc.gd`
- **Repro command**: `grep -rl 'WanderRadius\|Wander.*Radius' extracted/json | head`
- **Verbatim output**: `(no matching files)`
- **Root cause**: Genuinely unauthored; label accurate. No change required unless an authored source is later found.
- **Cross-examination**: UE5-RE lane.
- **Verification command**: `rerun grep; expect no matches`

### TAT2-RE-EXTRACTION-CEILING (P3)
- **Claim**: Claim 1.1  |  **Area**: area:ue5-re-data  |  **Issue**: #212
- **Summary**: Cooked UE5.5 dump has no names for 3 music-switch keys, 0/91 AudioBus names, 6 convolution-reverb IR entries unresolved, and no UMG widget tree for the circular lockpick. Extraction ceiling, not a port bug; already tracked as HARD_LIMIT.
- **Ground truth**: - **UE 5.5 Build**: extracted/json (no /Script packages: grep -rl '"Package": "/Script"' extracted/json | wc -l -> 0) - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `tools/parse_audio_control.py` - Expected files modified by fix: `tools/parse_audio_control.py, docs/FIDELITY_GAPS.md`
- **Repro command**: `grep -rl '"Package": "/Script"' extracted/json | wc -l`
- **Verbatim output**: `0`
- **Root cause**: Extraction ceiling, not a port bug. Exporter allow-list is 15 roots; anything outside is a visible [tables-filtered] line, not a silent hole.
- **Cross-examination**: UE5-RE lane.
- **Verification command**: `make audit (baseline pinned) and producer tests; no code change`

### TAT2-RE-LOCKPICK-NATIVE-CDO (P3)
- **Claim**: Claim 1.4  |  **Area**: area:ue5-re-data  |  **Issue**: #213
- **Summary**: No /Script package is exported, so the native C++ initialiser of CanBeLockpicked cannot be read. Resolved value (true) forced by delta rule and same-class FTUE instance writing false explicitly. Confidence high for resolved value, unverifiable for initialiser.
- **Ground truth**: - **UE 5.5 Build**: extracted/json (no /Script packages) - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/w10/check_lock_cdo.py` - Expected files modified by fix: `build/qa/w10/check_lock_cdo.py`
- **Repro command**: `grep -rl '"Package": "/Script"' extracted/json | wc -l`
- **Verbatim output**: `0`
- **Root cause**: Extraction ceiling; labelled in check_lock_cdo.py.
- **Cross-examination**: UE5-RE lane.
- **Verification command**: `python3 build/qa/w10/check_lock_cdo.py (expect LOCK_CDO PASS)`

### TAT2-RT-PERF-UNVERIFIED (P3)
- **Claim**: Claim 3.5  |  **Area**: area:pipeline-export  |  **Issue**: #223
- **Summary**: Exported binary runs but sampled frame rate (5-29 fps) is dominated by host/GPU environment (wayland driver path, no proper Vulkan display), not a reproducible 60 FPS measurement. Perf matrix already recorded as not run (thermal waived). No code change implied.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `build/qa/measure_fps.sh` - Expected files modified by fix: `build/qa/measure_fps.sh, docs/PERFORMANCE.md`
- **Repro command**: `build/qa/measure_fps.sh "contract_2" "1280x720" 120 "audit"`
- **Verbatim output**: `samples 8 ; fps min/p10/median/mean/p90/max 5 5 11.0 12.6 29 29 ; mspf median 94.02`
- **Root cause**: Environment-limited measurement; cannot verify 60 FPS claim on this host.
- **Cross-examination**: ALPHA lane.
- **Verification command**: `Run full run_perf_matrix.sh on a cool host with real display/Vulkan context`

### TAT2-SC-OMO-TRACKED-BLOAT (P3)
- **Claim**: Claim 5.4  |  **Area**: area:ci-security-hygiene  |  **Issue**: #215
- **Summary**: ~680 tracked files (~29 MB) of agent evidence logs/frames/screenshots are tracked and excluded from the hygiene path scan, keeping machine-local paths in tracked evidence and bloating the repo.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `.omo/**` - Expected files modified by fix: `.omo/**, docs/reports/logs/**, .github/workflows/hygiene.yml`
- **Repro command**: `git ls-files .omo docs/reports/logs | wc -l ; git ls-files .omo docs/reports/logs | xargs -r du -ch 2>/dev/null | tail -1`
- **Verbatim output**: `680 ; 28.8M total`
- **Root cause**: Evidence bloat; hygiene CI excludes these dirs so the leak is not caught.
- **Cross-examination**: GAMMA lane.
- **Verification command**: `git ls-files .omo docs/reports/logs | wc -l should trend to 0 after moving evidence to untracked storage`

### TAT2-SC-ZIZMOR-SUPPRESSED-REFVERSION (P3)
- **Claim**: Claim 5.5  |  **Area**: area:ci-security-hygiene  |  **Issue**: #214
- **Summary**: Org repo publishes no tags, so zizmor's ref-version-mismatch audit cannot be satisfied for the two reusable-workflow caller files; suppressed for both hygiene.yml and ocr.yml. Workflow pins are immutable SHAs, but SHA-to-tag cross-check is disabled, leaving version comment (# main) as only provenance.
- **Ground truth**: - **UE 5.5 Build**: N/A - **Video Reference**: N/A - **Keyframe Baseline**: N/A
- **Affected**: - Primary location: `zizmor.yml` - Expected files modified by fix: `zizmor.yml`
- **Repro command**: `uvx zizmor@1.33.1 --format=plain .`
- **Verbatim output**: `No findings to report. Good job! (1 ignored, 5 suppressed)`
- **Root cause**: Suppression disables ref-version-mismatch audit for reusable-workflow callers.
- **Cross-examination**: GAMMA lane.
- **Verification command**: `Publish version tags in Heretek-AI/.github (or record verified tag SHAs) and remove suppression; zizmor should report 0 suppressed.`

## Claim Ledger
| Claim | Owner | Status | Evidence |
|---|---|---|---|
| Claim 1.1 | UE5-RE | PARTIAL | TAT2-RE-EXTRACTION-CEILING (P3) |
| Claim 1.2 | UE5-RE | BROKEN | TAT2-RE-CIV-WALK-SPEED (P1), TAT2-RE-CIV-FLEE-SPEED (P2) |
| Claim 1.3 | UE5-RE | PARTIAL | TAT2-RE-CIV-WANDER-RADIUS (P3) |
| Claim 1.4 | UE5-RE | PARTIAL | TAT2-RE-LOCKPICK-NATIVE-CDO (P3) |
| Claim 2.1 | PARITY-AV | PARTIAL | TAT2-RT-M2-1P-TOOL-FRONT (P2, #81) |
| Claim 2.2 | PARITY-AV | PARTIAL | TAT2-RT-M2-1P-TOOL-FRONT (P2) |
| Claim 2.3 | PARITY-AV | PARTIAL | TAT2-RT-A2-WHITE-LENSLAMP (P2) |
| Claim 2.4 | PARITY-AV | PARTIAL | TAT2-AV-UIPIXEL (P3); prompt colour 9/9 PASS |
| Claim 2.5 | PARITY-AV | PARTIAL | TAT2-AV-AUDIOREF (P2) |
| Claim 3.1 | ALPHA | VERIFIED | run_tests/e2e/runtime_smoke all PASS |
| Claim 3.2 | ALPHA | PARTIAL | TAT2-RT-PERF-UNVERIFIED (P3); export presets guard PASS |
| Claim 3.3 | ALPHA | VERIFIED | nav_runtime_probe 97/0; guard AI checks pass |
| Claim 3.4 | ALPHA | PARTIAL | TAT2-RT-M2-1P-TOOL-FRONT (P2) |
| Claim 3.5 | ALPHA | UNVERIFIABLE | TAT2-RT-PERF-UNVERIFIED (P3) |
| Claim 4.1 | BETA | PARTIAL | TAT2-PL-GATE-MANIFEST-ORPHAN-TESTS (P1), TAT2-PL-PROBE-TURRET-TRACKING-HANG (P2), TAT2-PL-UID-FILES-NOT-GITIGNORED (P3) |
| Claim 4.2 | BETA | BROKEN | TAT2-SC-AUDIT-BASELINE-STALE (P1), TAT2-SC-CHECK-GREPS-FALSE-POSITIVE (P1) |
| Claim 4.3 | BETA | BROKEN | TAT2-PL-GATE-MANIFEST-ORPHAN-TESTS (P1), TAT2-PL-RUNTIME-SMOKE-ALLOWLIST-UNTRACKED (P1), TAT2-PL-RUNTIME-SMOKE-OVERSUBTRACTION-CLAMP (P2) |
| Claim 4.4 | BETA | PARTIAL | retired_tests audit: orphans not retired; tracked count drift |
| Claim 4.5 | BETA | PARTIAL | TAT2-PL-CHECK-NAV-CENSUS-HARDCODED-EXPECTATIONS, TAT2-PL-ANALYZE-COUNTS-HARDCODED-HEADLINES, TAT2-PL-GLB-SLOTS-UNGATED-DIAGNOSTIC, TAT2-PL-CHECK-LANDSCAPE-UNGATED-DIAGNOSTIC, TAT2-PL-MAKEFILE-USMAP-SILENT-FALLBACK |
| Claim 4.6 | BETA | PARTIAL | Stale docs/ratchet measured_on; analyze_counts exact pins |
| Claim 5.1 | GAMMA | PASS | actionlint 0, zizmor 0, sabotage 5.1 caught |
| Claim 5.2 | GAMMA | PASS | Sonar exclusions cover only derived/privacy trees |
| Claim 5.3 | GAMMA | PASS | No injection/deserialization/path-traversal sinks |
| Claim 5.4 | GAMMA | PASS (runtime) / PARTIAL (bloat) | TAT2-SC-OMO-TRACKED-BLOAT (P3); no secrets, no retail binaries, no machine paths in code |
| Claim 5.5 | GAMMA | PASS w/ exceptions | TAT2-SC-ZIZMOR-SUPPRESSED-REFVERSION (P3), TAT2-SC-OCR-DANGEROUS-TRIGGER-SUPPRESSED (P2) |

## Sabotage Results
| Claim | Sabotage (file:line, before -> after) | Gate Run | Result | Caught? |
|---|---|---|---|---|
| 4.1 [S] | game/src/missions/mission_controller.gd boot: push_error("TAT2_AUDIT_SABOTAGE") | runtime_smoke | RUNTIME_SMOKE_SCAN FAIL errors=1 | YES |
| 4.2 [S] | docs/reports/logs/final/compile.log: scripts checked 244 -> 1 | gate-ratchet | FAIL: compile.checked=1 below floor 244 | YES |
| 4.3 [S] | build/qa/check_nav_census.py: guildhall links 80 -> 999 | NAV_CENSUS | guildhall: logical links 80 != 999 | YES |
| 4.3 [S] | game/export_presets.cfg: exclude_filter loses scenes/review/** | EXPORT_PRESET_GUARD | preset.0 exclude_filter lacks exact token | YES |
| 4.3 [S] | game/tests/probe_landscape_mask.gd: _fails += 1 before summary | LANDSCAPE_MASK | FAIL fails=1 checks=7 | YES |
| 4.1 [S] (e2e) | docs/reports/logs/final/e2e.log: append ERROR line | E2E_ERRSCAN | ERRSCAN NEW e2e: TAT2_AUDIT_SABOTAGE | YES |
| 5.1 [S] | .github/workflows/hygiene.yml line 2: unterminated flow sequence | actionlint | could not parse as YAML | YES |

## Regression Ledger
No prior `AUDIT_REPORT_FINDINGS.md` existed, so there is no previous finding-ID ledger to carry forward. Regression checks were performed against the 107 existing GitHub issues; surviving cross-references:

| Existing Issue | Status | Relation to this audit |
|---|---|---|
| #81 | OPEN | TAT2-RT-M2-1P-TOOL-FRONT / TAT2-AV-M2ANIM: M2.3 still FAILS on HEAD; commented with fresh proof, needs-remediation added. |
| #140 | CLOSED->REOPENED | TAT2-AV-EVALKEYS: _eval_keys degenerate boundary now asserted and failing; reopened with proof. |
| #125 | CLOSED | TAT2-AV-STALEGEN relates (parse_gameplay climbable-surface gate); data staleness is a separate operational item. |
| #43 | CLOSED | TAT2-SC-CHECK-GREPS-FALSE-POSITIVE precursor (flock -c injection) is closed and distinct; new false-positive is a scanner taint issue. |
| #97 | CLOSED | TAT2-RT-A2-WHITE-LENSLAMP same defect class as SafeRoomPortalOutline (fixed) but LensLamp still uses override-only binding. |
| #141/#105/#102/#89 | CLOSED | Civilian-related prior issues; new finding is a numeric speed drift, not a duplicate. |

## Not Audited / Unverifiable
- **UE5 native CDO defaults** (TATSwingingDoor/TATLockableToggle `CanBeLockpicked` initialiser): unreadable because no `/Script` package is exported (0 matches). Resolved value (`true`) inferred via delta rule; high confidence but unverifiable initialiser. (TAT2-RE-LOCKPICK-NATIVE-CDO)
- **Music/bus/emitter params/lockpick UMG art**: extraction ceiling; 3 music-switch keys unnamed, 0/91 AudioBus names, 6 conv-reverb IRs unresolved, no UMG widget tree. Tracked as HARD_LIMIT. (TAT2-RE-EXTRACTION-CEILING)
- **60 FPS performance**: perf matrix not run (thermal gate waived, host ~80 C); sampled exported-binary FPS 5-29 is environment-limited and not a valid verdict. (TAT2-RT-PERF-UNVERIFIED)
- **Audio parity scoring**: route capture marks carry `beat=""` and WAV named `audio.wav`, so `p0b_audio_stats.py` cannot score any route beat. Capture/tool contract mismatch. (TAT2-AV-AUDIOREF)
- **UI gem lighting**: crank gem lit=0.002 needs visual adjudication; recorded as measurement, not verdict. (TAT2-AV-UIPIXEL)
- **StateTree runtime**: remains shadow-only (`TAT2_STATETREE=off`); parity coverage 0/21 trees fully covered. Not re-audited this run (covered by W9 evidence).
- **Civilian wander radius 6.0 m**: no authored source found; labelled approximation is accurate. (TAT2-RE-CIV-WANDER-RADIUS)
- **vgmstream/wwiser/retoc/umodel/FModel**: not installed; no new extraction performed. Ground truth came from the existing read-only dump.
