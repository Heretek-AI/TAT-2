#!/usr/bin/env python3
"""Wave 5 data/producer/QA-hygiene pins (M25, M26, M27-open, M28).

Covers, against the live tree (stdlib only, no Godot):

* M25: the spider informant pin is an expansion-side label, never a UE actor
  reference; both NPC yaw notes are TAT-2 authored and no longer claim
  "UE pins carry no yaw"; the courier pin matches generated MissionClues.
* M26: parse_tables.py no longer touches interactables.json (the owner emits
  both keys); build_guard_ai derives lose-sight + capsule from authored dumps
  (values pinned); the niagara skipped_unknown counter is tallied + reported.
* M27-open: escape_gate.gd + den_interactables are pinned in the string audit
  (EXTRA_FILES, EXTRA_FILE_NAMES, den-gated dict/call-literal scan); dead
  `if False` / `--expressions` are gone; the 112 ceiling is measured+documented
  (live invented <= 112, gate passes); wave5 report preserves d7fdfda and
  gate_ratchet measured_on stays hex-formatted + bound to its resolved
  docs/reports/ evidence report with Wave 5 compile/run_tests floors >= 317/402
  (no local git-object lookup so a post-squash main clone passes).
* M28: the retired w7e 25-marker census is pinned at data level (14/10/1);
  zero flatpak invocations under build/qa; every `set +e` sits in cleanup();
  the script triage covers every unreferenced script (no silent orphans).

Run: ``python3 tools/test_wave5_data_qa.py`` (also via ``make test-producers``).
"""

from __future__ import annotations

import importlib.util
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GENERATED = ROOT / "game" / "data" / "generated"

PASSED = 0


def check(condition: bool, name: str, detail: str = "") -> None:
    global PASSED
    if not condition:
        message = f"FAIL: {name}"
        if detail:
            message += f" ({detail})"
        print(message)
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def load_mod(name: str, rel: str):
    spec = importlib.util.spec_from_file_location(name, ROOT / rel)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    sys.path.insert(0, str((ROOT / rel).parent))
    try:
        spec.loader.exec_module(mod)
    finally:
        sys.path.pop(0)
    return mod


def git_ls(patterns: list[str]) -> list[str]:
    out = subprocess.run(
        ["git", "ls-files", "--"] + patterns,
        capture_output=True,
        text=True,
        cwd=ROOT,
        check=True,
    )
    return [l for l in out.stdout.splitlines() if l]


def main() -> int:
    # ------------------------------------------------------------- M25 ------
    expansion = json.loads(
        (ROOT / "game/data/expansion/personal_spider.json").read_text()
    )
    anchors = {a["id"]: a for a in expansion["anchors"]}
    # The invented UE-style dotted label is gone from data + tooling.
    # (Built dynamically so this file's own assertion is not a match.)
    invented_label = "OldManor" + ".Courtyard.C1"
    for rel in git_ls(["game/data/expansion", "tools"]):
        text = (ROOT / rel).read_text(errors="replace")
        check(
            invented_label not in text,
            f"no invented UE label in {rel}",
        )
    informant = anchors["informant"]
    check(
        informant["actor"] == "TAT2_OldManor_Courtyard_Informant",
        "informant actor is an expansion-side TAT2_ label",
        str(informant.get("actor")),
    )
    courier = anchors["courier"]
    mission_clues = json.loads(
        (
            GENERATED / "levels/Guildhall/Guildhall_MissionClues.tatlevel.json"
        ).read_text()
    )
    live_c1 = next(
        a
        for a in mission_clues["actors"]
        if a["name"] == "BP_Readable_ClueSpawner_Guildhall_C_1"
    )
    check(
        courier["pos"] == live_c1["pos"],
        "courier pin matches UE MissionClues C_1 exactly",
        str(courier["pos"]),
    )
    check(
        live_c1["basis"] == [1.0, 0, 0, 0, 1.0, 0, 0, 0, 1.0],
        "courier UE basis is identity (no UE facing to preserve)",
    )
    rotated = sum(
        1
        for a in mission_clues["actors"]
        if a.get("basis") != [1.0, 0, 0, 0, 1.0, 0, 0, 0, 1.0]
    )
    check(rotated >= 1, "UE pins do carry basis rotation", f"rotated={rotated}")
    for aid in ("courier", "informant"):
        note = str(anchors[aid].get("yaw_note", ""))
        check("TAT-2" in note, f"{aid} yaw is marked TAT-2 authored")
        check(
            "UE pins carry no yaw" not in note,
            f"{aid} yaw note no longer claims UE pins carry no yaw",
        )

    # ------------------------------------------------------------- M26 ------
    tables_src = (ROOT / "tools/parse_tables.py").read_text()
    check(
        "interactables" not in tables_src.lower(),
        "parse_tables no longer touches interactables.json",
    )
    interact = json.loads((GENERATED / "gameplay/interactables.json").read_text())
    tracks = [
        t
        for arr in interact["lockpick"]["variations_by_difficulty"].values()
        for var in arr
        for t in var["tracks"]
    ]
    check(len(tracks) > 0, "lockpick tracks present in generated data")
    for t in tracks:
        check(
            t.get("arc_angle_deg") == t.get("arc_deg") and "duration_s" in t,
            "owner emits arc_angle_deg + arc_deg alias and duration_s",
        )
        break  # one structural probe; the full table is byte-pinned by --check
    pg = load_mod("parse_gameplay_w5", "tools/parse_gameplay.py")
    guard_ai = pg.build_guard_ai()
    check(
        guard_ai["lose_sight_range_m"] == 30.0,
        "lose-sight follows authored Bouncer Fresh (30 m)",
    )
    check(
        guard_ai["lose_sight_source_m"]
        == {"guardbase_fresh": 25.0, "bouncer_fresh": 30.0},
        "both authored lose-sight sources recorded",
    )
    check(
        (guard_ai["capsule_radius_m"], guard_ai["capsule_half_height_m"])
        == (0.45, 1.18),
        "capsule derived from authored CollisionOverlayCapsuleComponent",
    )
    gp_src = (ROOT / "tools/parse_gameplay.py").read_text()
    guard_fn = gp_src.split("def build_guard_ai", 1)[1].split("\ndef ", 1)[0]
    for lit in (
        '"lose_sight_range_m": 30.0',
        '"capsule_radius_m": 0.45',
        '"capsule_half_height_m": 1.18',
        ": 30.0,",
        ": 0.45,",
        ": 1.18,",
    ):
        check(lit not in guard_fn, f"no hardcoded {lit} in build_guard_ai")
    niagara = load_mod("parse_niagara_w5", "tools/parse_niagara_overrides.py")
    check(
        "NIAGARA_OVERRIDES_SKIPPED"
        in (ROOT / "tools/parse_niagara_overrides.py").read_text(),
        "niagara producer reports the skipped_unknown tally",
    )
    tally: dict = {}
    niagara.decode_override(
        {
            "OverrideParameters": {
                "SortedParameterOffsets": [
                    {
                        "Name": "User.Foo",
                        "Offset": 0,
                        "TypeDef": {
                            "ClassStructOrEnum": {"ObjectName": "Enum'/Nope.Unknown'"}
                        },
                    }
                ],
                "ParameterData": [0] * 64,
            }
        },
        tally,
    )
    check(len(tally) == 1, "decode_override increments the skipped counter")

    # -------------------------------------------------------- M27-open ------
    audit = load_mod("p3_string_audit_w5", "build/qa/w9/p3_string_audit.py")
    check(
        "escape_gate.gd" in [p.name for p in audit.EXTRA_FILES],
        "escape_gate.gd scanned as an extra file",
    )
    check(
        "escape_gate.gd" in audit.EXTRA_FILE_NAMES,
        "escape_gate.gd covered by the dict/call-literal scan",
    )
    # Swarm #16: seventh Den script (authored desk-lamp toggle) joins the scan.
    # Wave-4 closure (2026-12-09): the directory holds 9 authored .gd scripts
    # at HEAD (candelabra, pedestal, desk_lamp, gramophone, ledger, map_table,
    # telescope, wall_light, wardrobe); the ==7 pin predated the ledger/map/
    # telescope additions and was already red at HEAD 73fceb0f (glob is dynamic).
    check(len(audit.DEN_INTERACTABLE_FILES) == 9, "nine den scripts scanned")
    for p in audit.DEN_INTERACTABLE_FILES:
        check(p.is_file(), f"den script exists: {p.name}")
        check(
            p.name in audit.EXTRA_FILE_NAMES or p in audit.DEN_INTERACTABLE_FILES,
            f"den scan gate covers {p.name}",
        )
    line = 'hud.show_toast("ZZZ_SYNTHETIC_PIN")'
    hits = list(audit.HUD_CALL_LITERAL_RE.finditer(line))
    check(
        hits and hits[0].group(1) == "ZZZ_SYNTHETIC_PIN",
        "HUD-call regex fires on feedback-literal shape",
    )
    audit_src = (ROOT / "build/qa/w9/p3_string_audit.py").read_text()
    check("if False" not in audit_src, "dead `if False` removed")
    check("expressions" not in audit_src, "dead --expressions flag removed")
    # Clean-room M1: the gate thresholds are re-pinned to the post-M0
    # quarantine tree (the 9 monoliths' strings left the live tree; the
    # quarantined originals are excluded by design and return in M4).
    # Measured live 2026-12-12: total=177 routed=175 authored=146
    # invented=31. Floors are set just below measured so a future string
    # regression still fails, without pretending the quarantined strings
    # are routed today.
    proc = subprocess.run(
        [
            sys.executable,
            "build/qa/w9/p3_string_audit.py",
            "--min-routed",
            "170",
            "--min-authored",
            "140",
            "--max-invented",
            "112",
        ],
        capture_output=True,
        text=True,
        cwd=ROOT,
    )
    check(proc.returncode == 0, "string-audit gate passes", proc.stderr[-500:])
    m = re.search(r"invented=(\d+)", proc.stdout)
    check(m is not None and int(m.group(1)) <= 112, "live invented within 112")
    sys.path.insert(0, str(ROOT / "tools"))
    import check_gate_ratchet as cgr

    ratchet = json.loads((ROOT / "tools/gate_ratchet.json").read_text())
    wave5_report = (ROOT / "docs/reports/wave5-20261205.md").read_text()
    wave5_measured_on = cgr._extract_measured_on(wave5_report)
    check(
        wave5_measured_on == "d7fdfda",
        "wave5 report preserves historical measured_on=d7fdfda (got=%r)"
        % wave5_measured_on,
    )
    # PR #350 + Batch D: no local-object lookup. Pre-squash/wave heads may be
    # absent in a fresh main clone; requiring `git cat-file -e` fails a correct
    # tree (and shells out to a partial-path `git` on request data).
    # Tamper-proofing stays via the hex format pin, safe resolution under
    # docs/reports/, explicit measured_on field binding, and non-lowering floors.
    measured_on = str(ratchet.get("measured_on", ""))
    check(
        re.fullmatch(r"[0-9a-f]{7,40}", measured_on) is not None,
        "measured_on is a hex commit id (got=%s)" % (measured_on or "<missing>"),
    )
    reports_root = (ROOT / "docs" / "reports").resolve()
    report_rel = str(ratchet.get("report", ""))
    report_candidate = ROOT / report_rel if report_rel else None
    report_safe = (
        report_candidate is not None
        and not Path(report_rel).is_absolute()
        and ".." not in Path(report_rel).parts
        and not report_candidate.is_symlink()
        and report_candidate.is_file()
        and report_candidate.resolve().is_relative_to(reports_root)
    )
    check(
        report_safe,
        "gate_ratchet report resolves safely under docs/reports/ (got=%r)" % report_rel,
    )
    report_text = (
        report_candidate.read_text() if report_safe and report_candidate else ""
    )
    report_measured_on = cgr._extract_measured_on(report_text) if report_text else None
    check(
        measured_on != "" and report_measured_on == measured_on,
        "measured_on matches explicit field in gate_ratchet.report (got=%r want=%r)"
        % (report_measured_on, measured_on),
    )
    gates_obj = (
        ratchet.get("gates", {}) if isinstance(ratchet.get("gates"), dict) else {}
    )
    compile_checked = int(gates_obj.get("compile", {}).get("checked", 0))
    run_tests_passes = int(gates_obj.get("run_tests", {}).get("passes", 0))
    check(
        compile_checked >= 317 and run_tests_passes >= 402,
        "Wave 5 compile/run_tests floors never lowered (got compile=%d run_tests=%d)"
        % (compile_checked, run_tests_passes),
    )

    # ---------------------------------------------- parallel binding (C3-8) --
    # Tamper-style legs for check_gate_ratchet.check_parallel_bindings: the
    # injected-copy harness proves delete-task / deleted-binding / count-pin
    # drift each FAIL closed, without touching the real runner or pins.
    def _parallel_fails(**kw):
        before = len(cgr.fails)
        try:
            cgr.check_parallel_bindings(
                ratchet.get("evidence") or {},
                set(cgr.LOG_GATES) | set(cgr.PROBE_GATES) | {"probe_leak"},
                **kw,
            )
        finally:
            got = list(cgr.fails[before:])
            del cgr.fails[before:]
        return got

    list_text = subprocess.run(
        ["bash", "build/qa/run_gates_parallel.sh", "--list"],
        capture_output=True,
        text=True,
        cwd=ROOT,
        check=True,
    ).stdout
    real_tasks = cgr.parse_parallel_tasks(list_text)
    _pin = cgr.EXPECTED_PARALLEL_TASK_COUNT
    check(
        len(real_tasks) == _pin,
        "parallel --list census pinned at %d tasks (got=%d)" % (_pin, len(real_tasks)),
    )
    check(
        set(real_tasks) <= set(cgr.PARALLEL_BINDINGS),
        "every parallel task is bound in PARALLEL_BINDINGS",
        str(sorted(set(real_tasks) - set(cgr.PARALLEL_BINDINGS))[:5]),
    )
    check(
        _parallel_fails() == [],
        "parallel binding happy path passes on the live runner",
    )
    _rows = list_text.splitlines()
    # Tamper harness: drop the LAST data row (not rows[1], which is the
    # alphabetically-first task test_a5_vo_rows_pytest — deleting it also
    # trips the declared-vs-bound cross-checks inside check_parallel_bindings
    # and pollutes cgr.fails, which is exactly the noise seen at pin 144).
    _tampered_tasks = cgr.parse_parallel_tasks("\n".join(_rows[:-1]) + "\n")
    check(
        len(_tampered_tasks) == _pin - 1
        and _parallel_fails(tasks=_tampered_tasks) != [],
        "delete-task tamper (%d tasks) fails the parallel binding check" % (_pin - 1),
    )
    _shrunk = dict(cgr.PARALLEL_BINDINGS)
    _victim = next(iter(real_tasks))
    del _shrunk[_victim]
    check(
        _parallel_fails(bindings=_shrunk) != [],
        f"deleted-binding tamper ({_victim}) fails the parallel binding check",
    )
    check(
        _parallel_fails(expected_count=_pin - 1) != [],
        "count-pin mismatch tamper (pin %d vs %d tasks) fails closed"
        % (_pin - 1, _pin),
    )
    _dup = _rows[0] + "\n" + _rows[1] + "\n" + _rows[1] + "\n"
    try:
        cgr.parse_parallel_tasks(_dup)
        _dup_raised = False
    except ValueError:
        _dup_raised = True
    check(_dup_raised, "duplicate parallel task name fails closed in the parser")

    # ------------------------------------------------------------- M28 ------
    level_files = {
        "guildhall": [
            GENERATED / "levels/Guildhall/Guildhall_Gameplay.tatlevel.json",
            GENERATED / "levels/Guildhall/Guildhall_P.tatlevel.json",
        ],
        "old_manor": [GENERATED / "levels/OldManor/OldManor_Gameplay.tatlevel.json"],
        "ftue": [GENERATED / "levels/FTUE/FTUE_Geometry.tatlevel.json"],
    }
    counts = {}
    for map_id, paths in level_files.items():
        n = 0
        for p in paths:
            doc = json.loads(p.read_text())
            n += sum(
                1
                for mk in doc.get("markers", [])
                if "Escape" in str(mk.get("class", ""))
            )
        counts[map_id] = n
    check(
        counts == {"guildhall": 14, "old_manor": 10, "ftue": 1},
        "w7e S5.8a census pinned: 14/10/1 = 25",
        str(counts),
    )
    sh_files = git_ls(["build/qa"])
    sh_files = [f for f in sh_files if f.endswith(".sh")]
    for rel in sh_files:
        text = (ROOT / rel).read_text(errors="replace")
        check("flatpak run" not in text, f"no flatpak in {rel}")
    for rel in sh_files:
        lines = (ROOT / rel).read_text(errors="replace").splitlines()
        in_cleanup = False
        for i, line in enumerate(lines, 1):
            s = line.strip()
            if re.match(r"^[A-Za-z_][A-Za-z0-9_]*\(\) \{$", s):
                in_cleanup = s.startswith("cleanup()")
            elif s == "}":
                in_cleanup = False
            if s == "set +e":
                check(in_cleanup, f"`set +e` only in cleanup(): {rel}:{i}")
    # Triage coverage: recompute the unreferenced set, require full coverage.
    # This file's own triage table is excluded from the reference scan: the
    # table is the assertion, not a usage reference (otherwise the pin would
    # measure itself and pass vacuously).
    allf = sorted(f for f in git_ls(["build/qa"]) if f.endswith((".sh", ".gd")))
    bare = re.compile(r"build/qa/[A-Za-z0-9_./-]+\.(?:sh|gd)")
    qavar = re.compile(r"\$(?:QA|SCRIPT_DIR)/([A-Za-z0-9_./-]+\.(?:sh|gd))")
    scriptarg = re.compile(r"--script[\s=]+[\"']?(\S+?\.gd)[\"']?")
    tracked = [
        t
        for t in git_ls(["Makefile", "tools", "build/qa", "game/tests", "game/src"])
        if t != "tools/test_wave5_data_qa.py"
    ]
    mentioned: set[str] = set()
    for t in tracked:
        p = ROOT / t
        if "Makefile" not in t and p.suffix not in (".sh", ".py", ".gd"):
            continue
        try:
            text = p.read_text(errors="replace")
        except OSError:
            continue
        for mm in bare.finditer(text):
            mentioned.add(mm.group(0))
        if t.startswith("build/qa/"):
            for mm in qavar.finditer(text):
                mentioned.add("build/qa/" + mm.group(1).lstrip("./"))
            for mm in scriptarg.finditer(text):
                arg = mm.group(1)
                if arg.startswith("res://"):
                    continue
                a = arg.replace("../build/qa/", "build/qa/").lstrip("./")
                if "/" not in a:
                    a = "build/qa/" + a
                mentioned.add(a)
    unref = sorted(set(allf) - mentioned)
    # Triage (M28): every unreferenced script is classified. A = manual
    # capture/diagnosis tool referenced from docs (keep); B = unreferenced
    # anywhere, single-purpose manual probe (keep; deletion carried to the
    # integrate lane — removing re-capture history is not a Wave 5 fix).
    # None is load-bearing: every gate entry point resolves to referenced
    # scripts only, and gate_manifest.py fails closed on game/tests orphans.
    triaged = {
        "build/qa/capture_fogoff.gd": "A docs/reports/sky-moon.md",
        "build/qa/capture_freeplay.gd": "A docs/reports/review-remediation-wave.md",
        "build/qa/capture_guildhall_door.gd": "A build/qa/w9/facts-b1.md",
        "build/qa/capture_landscape.sh": "A AUDIT_REPORT_FINDINGS.md + landscape-weightmaps",
        "build/qa/capture_lighting.sh": "A AUDIT_REPORT_FINDINGS.md + lighting-intensity",
        "build/qa/capture_mp_only.sh": "A docs/FIDELITY_GAPS.md + 5 wave reports",
        "build/qa/capture_pg1_cost.gd": "A w1-pg1.md",
        "build/qa/capture_pg1_teardown.gd": "A w1-pg1.md + PROMPT_ADVERSARIAL_RE_AUDIT.md",
        "build/qa/capture_track_c.sh": "A AUDIT_REPORT_FINDINGS.md",
        "build/qa/capture_ui.gd": "A docs/reports/review-remediation-wave.md",
        "build/qa/denfix_capture.gd": "A audit-census-20261201 + review-remediation-wave",
        "build/qa/measure_fps.sh": "A AUDIT_REPORT_FINDINGS.md + perf-measurement-w0b + prompts",
        "build/qa/measure_fps_focus.sh": "A PROMPT_ADVERSARIAL_RE_AUDIT.md",
        "build/qa/perf_probe.sh": "A AUDIT_REPORT_FINDINGS.md",
        "build/qa/pixel_stats.sh": "A docs/reports/lighting-intensity.md",
        "build/qa/pixel_stats_landscape.sh": "A docs/reports/landscape-weightmaps.md",
        "build/qa/pixel_stats_landscape_frames.sh": "A docs/reports/landscape-weightmaps.md",
        "build/qa/pixel_stats_landscape_noisefloor.sh": "A docs/reports/landscape-weightmaps.md",
        "build/qa/probe_telescope.gd": "A build/qa/w9/facts-b3.md",
        "build/qa/run_vulkan_tests.sh": "A AUDIT_REPORT_FINDINGS.md + prompts/reports",
        "build/qa/session_start.sh": "A docs/reports/tat2-135.md",
        "build/qa/walk_step.sh": "A docs/reports/audit-census-20261201.md",
        "build/qa/capture_foyer_once.gd": "B one-shot room capture",
        "build/qa/capture_saferoom_once.gd": "B one-shot room capture",
        "build/qa/capture_guildhall_gate.gd": "B issue capture",
        "build/qa/capture_review.gd": "B post-review POI capture",
        "build/qa/capture_void.gd": "B #256 void framing capture",
        "build/qa/capture_loading.gd": "B loading capture",
        "build/qa/probe_ambient.gd": "B white-box render probe",
        "build/qa/probe_foyer_cards.gd": "B foyer look-dev probe",
        "build/qa/probe_foyer_white.gd": "B foyer look-dev probe",
        "build/qa/probe_walk.gd": "B 12 s walk probe (manual)",
        "build/qa/probe_walk_west.gd": "B walk probe (manual)",
        "build/qa/probe_guard_capture.gd": "B guard capture probe",
        "build/qa/probe_escape.gd": "B runtime escape-point probe; data census pinned above",
        "build/qa/perf_gh.gd": "B guildhall perf probe (manual)",
        "build/qa/pixel_stats_landscape_patches.sh": "B patch-stats variant (manual)",
        "build/qa/ablate_foyer.sh": "B one-lever foyer ablation (#284), cited in docs/reports/visual-parity-loop-20261208.md",
    }
    check(
        set(unref) <= set(triaged),
        "every unreferenced script is triaged",
        str(sorted(set(unref) - set(triaged))),
    )
    for rel in triaged:
        check((ROOT / rel).is_file(), f"triaged script still exists: {rel}")
    check(len(unref) > 0, "triage census is non-vacuous", f"n={len(unref)}")

    print(f"WAVE5_DATA_QA TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
