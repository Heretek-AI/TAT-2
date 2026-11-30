#!/usr/bin/env python3
"""Supply-chain pin tests for the Wave-1 T4 toolchain lane (issue #72).

Run with: ``python3 tools/test_toolchain_pins.py``

Stdlib only, no Godot, no GPU. Live checks (Godot wrapper fail-closed,
dotnet extractor fixtures) run only when the tool is present and skip
otherwise; every skip is counted, never silent.

Covers:
  * BETA-01: Oodle pins file <-> Program.cs constants agree; the extractor
    never calls the unverified CUE4Parse download path; verification happens
    before load with atomic rename; a wrong-byte lib fails before
    NativeLibrary.Load (live dotnet fixture when dotnet is present).
  * BETA-05: tools/godot allowlists the exact engine version+hash and fails
    closed on GODOT_BIN=/bin/true (live); global.json pins the exact SDK
    with rollForward=disable; NuGet restore is locked (NuGet.Config +
    packages.lock.json, CUE4Parse versions exact).
  * BETA-07/10: CVE upgrade-watch anchors -- Godot 4.7.2 / FFmpeg 9.1
    versions are recorded, and the repo conversion commands invoke no
    zmq/azmq code paths (config-dependent exposure only).
  * BETA-11: sonar.yml has no ubuntu-latest float, pins exact Python
    3.11.18, and carries the re-verified action SHAs.
  * Audit wiring: _check_oodle_report fails closed on missing/mismatched
    reports and passes on the pinned one (fixtures, no private data).
"""

from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROGRAM = ROOT / "tools" / "tat-extract" / "Program.cs"
EXPORTER = ROOT / "tools" / "tat-extract" / "Exporter.cs"
PINS = ROOT / "tools" / "tat-extract" / "oodle_pins.json"
CSPROJ = ROOT / "tools" / "tat-extract" / "tat-extract.csproj"
LOCK = ROOT / "tools" / "tat-extract" / "packages.lock.json"
NUGET_CONFIG = ROOT / "tools" / "tat-extract" / "NuGet.Config"
GLOBAL_JSON = ROOT / "tools" / "tat-extract" / "global.json"
GODOT_WRAPPER = ROOT / "tools" / "godot"
SONAR = ROOT / ".github" / "workflows" / "sonar.yml"
MAKEFILE = ROOT / "Makefile"

PASSED = 0
SKIPPED = 0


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


def skip(name: str, reason: str) -> None:
    global SKIPPED
    SKIPPED += 1
    print(f"SKIP: {name} ({reason})")


def main() -> None:
    pins = json.loads(PINS.read_text(encoding="utf-8"))

    # ---- BETA-01: pins file shape --------------------------------------
    for key in (
        "release",
        "zip_url",
        "zip_sha256",
        "zip_entry",
        "lib_name",
        "lib_sha256",
        "lib_bytes",
    ):
        check(key in pins, f"oodle pins carry {key}")
    check(
        re.fullmatch(r"[0-9a-f]{64}", pins["zip_sha256"]) is not None,
        "oodle zip sha is 64-hex",
    )
    check(
        re.fullmatch(r"[0-9a-f]{64}", pins["lib_sha256"]) is not None,
        "oodle lib sha is 64-hex",
    )
    check(
        isinstance(pins["lib_bytes"], int) and pins["lib_bytes"] > 0,
        "oodle lib bytes is a positive int",
    )
    check(
        pins["zip_url"].startswith("https://github.com/WorkingRobot/OodleUE/"),
        "oodle zip comes from the OodleUE release host over https",
    )
    check(
        pins["zip_entry"] == f"lib/{pins['lib_name']}",
        "oodle zip entry matches the lib name",
    )

    # ---- BETA-01: Program.cs mirrors the pins ---------------------------
    program = PROGRAM.read_text(encoding="utf-8")
    check(
        f'const string OodleRelease = "{pins["release"]}";' in program,
        "Program.cs mirrors the Oodle release",
    )
    check(pins["zip_url"] in program, "Program.cs mirrors the Oodle zip URL")
    check(pins["zip_sha256"] in program, "Program.cs mirrors the zip sha256")
    check(
        f'"{pins["zip_entry"]}"' in program or pins["zip_entry"] in program,
        "Program.cs mirrors the zip entry",
    )
    check(pins["lib_sha256"] in program, "Program.cs mirrors the lib sha256")
    check(str(pins["lib_bytes"]) in program, "Program.cs mirrors the lib byte size")
    # The unverified CUE4Parse download path must be gone.
    check(
        "DownloadOodleDll" not in program,
        "Program.cs never calls the unverified OodleHelper.DownloadOodleDll",
    )
    # Verification happens before load, with atomic rename + re-hash.
    ensure = program[program.index("static string EnsureOodle()") :]
    check("VerifyOodleFileOrThrow" in ensure, "EnsureOodle verifies before load")
    check(
        "OodleHelper.Initialize(EnsureOodle())" in program,
        "Initialize still runs on the verified path only",
    )
    check(
        ensure.index("VerifyOodleFileOrThrow") < ensure.index("return path;"),
        "verification precedes the returned (loaded) path",
    )
    check("File.Move(tmpLib, path)" in program, "fetched lib is atomic-renamed")
    check(
        "VerifyOodleFileOrThrow(path, preSeeded: false);" in program,
        "final path is re-hashed after the rename",
    )
    check("could not fetch oodle" not in program, "old unpinned fetch error is gone")
    # Exporter report provenance names the pin source.
    exporter = EXPORTER.read_text(encoding="utf-8")
    check("oodle_pins.json" in exporter, "Exporter report names the pins file")

    # ---- BETA-05: Godot wrapper ------------------------------------------
    wrapper = GODOT_WRAPPER.read_text(encoding="utf-8")
    check(
        'GODOT_EXPECTED_VERSION="4.7.2.stable.official.ed1daf0bf"' in wrapper,
        "wrapper pins the exact engine version",
    )
    check(
        "8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e" in wrapper,
        "wrapper pins the native engine sha256",
    )
    check(
        'exec "${GODOT_BIN}" "$@"' in wrapper,
        "wrapper still execs a verified GODOT_BIN",
    )
    check(wrapper.count("check_version") >= 4, "every launch path is version-gated")
    check("check_native_hash || exit 3" in wrapper, "native path is hash-gated")
    native = Path(
        os.path.expanduser("~/.local/opt/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64")
    )
    if native.is_file():
        import hashlib

        got = hashlib.sha256(native.read_bytes()).hexdigest()
        check(
            got == "8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e",
            "pinned native hash matches the installed engine",
        )
    else:
        skip("pinned native hash matches the installed engine", "no native Godot here")
    # Live fail-closed: a stub GODOT_BIN must not launch.
    r = subprocess.run(
        [str(GODOT_WRAPPER), "--version"],
        env={**os.environ, "GODOT_BIN": "/bin/true"},
        capture_output=True,
        text=True,
    )
    check(
        r.returncode == 3 and "refusing" in r.stderr,
        "GODOT_BIN=/bin/true fails closed",
        f"exit={r.returncode}",
    )
    r = subprocess.run(
        ["bash", "-n", str(GODOT_WRAPPER)], capture_output=True, text=True
    )
    check(r.returncode == 0, "tools/godot passes bash -n")

    # ---- BETA-05: SDK + NuGet --------------------------------------------
    global_json = json.loads(GLOBAL_JSON.read_text(encoding="utf-8"))
    check(
        global_json.get("sdk", {}).get("version") == "10.0.404",
        "global.json pins the exact SDK",
    )
    check(
        global_json.get("sdk", {}).get("rollForward") == "disable",
        "global.json rollForward is disable (no floating band)",
    )
    csproj = CSPROJ.read_text(encoding="utf-8")
    check(
        "<RestorePackagesWithLockFile>true</RestorePackagesWithLockFile>" in csproj,
        "csproj enables locked restore",
    )
    check(
        "<RestoreLockedMode>true</RestoreLockedMode>" in csproj,
        "csproj enforces the lockfile (drift fails instead of updating it)",
    )
    check(LOCK.is_file(), "packages.lock.json is committed")
    lock = json.loads(LOCK.read_text(encoding="utf-8"))
    deps = lock["dependencies"]["net10.0"]
    for name, version in (
        ("CUE4Parse", "1.2.2.202611"),
        ("CUE4Parse-Conversion", "1.2.2.202611"),
        ("SkiaSharp.NativeAssets.Linux.NoDependencies", "2.88.9"),
    ):
        check(
            deps.get(name, {}).get("resolved") == version,
            f"lock file resolves {name} to {version}",
        )
    # NuGet records even an exact Version="x" request as the range
    # "[x, )" (see CUE4Parse "requested" above); the lock is what makes it
    # exact. Every entry must therefore carry a contentHash pin.
    check(
        all(v.get("contentHash") for v in deps.values()),
        f"all {len(deps)} locked deps carry contentHash pins",
    )
    nuget = NUGET_CONFIG.read_text(encoding="utf-8")
    check("<clear />" in nuget, "NuGet.Config clears inherited feeds")
    check(
        "https://api.nuget.org/v3/index.json" in nuget,
        "NuGet.Config restores only from nuget.org",
    )
    check(nuget.count("<add key=") == 1, "NuGet.Config has exactly one feed")

    # ---- BETA-07/10: CVE watch anchors ------------------------------------
    check(
        "4.7.2.stable.official.ed1daf0bf" in wrapper,
        "BETA-07 anchor: pinned Godot version recorded in the wrapper",
    )
    audit = (ROOT / "tools" / "manifest_audit.py").read_text(encoding="utf-8")
    check(
        '"ffmpeg", ("ffmpeg", "-version")' in audit,
        "audit still version-gates ffmpeg (drift fails)",
    )
    check(
        '"blender", ("blender", "--version")' in audit,
        "audit still version-gates blender (drift fails)",
    )
    for conv in (
        "tools/convert_videos.py",
        "tools/convert_wwise.py",
        "tools/extract_audio.py",
    ):
        src = (ROOT / conv).read_text(encoding="utf-8")
        check("zmq" not in src.lower(), f"{conv} invokes no zmq/azmq path")
    videos = (ROOT / "tools" / "convert_videos.py").read_text(encoding="utf-8")
    check(
        '"libtheora"' in videos and '"libvorbis"' in videos,
        "video transcode uses fixed codecs (no config-dependent modules)",
    )

    # ---- BETA-11: CI pins ---------------------------------------------------
    sonar = SONAR.read_text(encoding="utf-8")
    runners = [
        ln.strip() for ln in sonar.splitlines() if ln.strip().startswith("runs-on:")
    ]
    check(
        runners == ["runs-on: ubuntu-24.04", "runs-on: ubuntu-24.04"],
        "both sonar jobs pin runs-on ubuntu-24.04",
    )
    check('python-version: "3.11.18"' in sonar, "sonar.yml pins exact Python")
    pyvers = [ln.strip() for ln in sonar.splitlines() if "python-version:" in ln]
    check(
        pyvers == ['python-version: "3.11.18"'],
        "no bare 3.11 float remains",
        "; ".join(pyvers),
    )
    check(
        sonar.count("actions/checkout@11d5960a326750d5838078e36cf38b85af677262") == 2,
        "checkout SHA is the verified v4.4.0 commit in both jobs",
    )
    check(
        "actions/setup-python@a26af69be951a213d495a4c3e4e4022e16d87065" in sonar,
        "setup-python SHA is the verified v5.6.0 commit",
    )
    check(
        "SonarSource/sonarqube-scan-action@70bad232163b09d998ea0707ee80c0ec80798c16"
        in sonar,
        "sonarqube-scan SHA is the verified v8.5.1 commit",
    )

    # ---- Audit wiring: oodle-report gate fixtures ---------------------------
    sys.path.insert(0, str(ROOT / "tools"))
    from manifest_audit import _check_oodle_report, Paths

    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)
        paths = Paths(
            extracted=base / "extracted",
            generated=base / "generated",
            assets=base / "assets",
            steam=base / "steam",
            manifest=base / "manifest.txt",
            baseline=base / "baseline.json",
            allowlists=base / "allowlists.json",
            attestation=base / "attestation.jsonl",
        )
        paths.extracted.mkdir(parents=True)
        # Absent report fails closed.
        failures, _ = _check_oodle_report(paths)
        check(
            len(failures) == 1 and "MISSING" in failures[0],
            "absent extract_report.json fails closed",
        )
        # Unparseable report fails closed.
        (paths.extracted / "extract_report.json").write_text(
            "not json{", encoding="utf-8"
        )
        failures, _ = _check_oodle_report(paths)
        check(bool(failures), "corrupt extract_report.json fails closed")
        # Wrong hash fails closed.
        (paths.extracted / "extract_report.json").write_text(
            json.dumps(
                {
                    "oodle": {
                        "name": pins["lib_name"],
                        "sha256": "0" * 64,
                        "bytes": pins["lib_bytes"],
                    }
                }
            ),
            encoding="utf-8",
        )
        failures, _ = _check_oodle_report(paths)
        check(
            any("sha256" in f for f in failures), "unpinned oodle sha256 fails closed"
        )
        # Wrong name fails closed.
        (paths.extracted / "extract_report.json").write_text(
            json.dumps(
                {
                    "oodle": {
                        "name": "liboodle-evil.so",
                        "sha256": pins["lib_sha256"],
                        "bytes": pins["lib_bytes"],
                    }
                }
            ),
            encoding="utf-8",
        )
        failures, _ = _check_oodle_report(paths)
        check(
            any("name" in f for f in failures), "unpinned oodle lib name fails closed"
        )
        # Pinned report passes.
        (paths.extracted / "extract_report.json").write_text(
            json.dumps(
                {
                    "oodle": {
                        "name": pins["lib_name"],
                        "sha256": pins["lib_sha256"],
                        "bytes": pins["lib_bytes"],
                    }
                }
            ),
            encoding="utf-8",
        )
        failures, summary = _check_oodle_report(paths)
        check(not failures, "pinned oodle report passes")
        check(
            summary.get("sha256") == pins["lib_sha256"], "gate echoes the verified hash"
        )

    # ---- Live extractor fixtures (needs dotnet) ------------------------------
    dotnet = Path.home() / ".dotnet10" / "dotnet"
    if not (dotnet.exists() and shutil.which("git")):
        skip("extractor oodle fixtures", "no host dotnet")
    else:
        _live_extractor_fixtures(pins["lib_sha256"])

    print(f"TOOLCHAIN_PINS_TEST: PASS checks={PASSED} skipped={SKIPPED}")


def _live_extractor_fixtures(expected_sha: str) -> None:
    """Build the extractor and prove the Oodle gate both ways.

    Negative: a wrong-byte lib pre-seeded next to the binary fails with the
    pin error BEFORE any NativeLibrary.Load. Positive: the pinned lib passes
    the gate (proven by getting PAST EnsureOodle to the game-mount stage).
    The fixture runs in /tmp; the shared data tree is never touched.
    """
    build_dir = ROOT / "tools" / "tat-extract"
    env = {
        **os.environ,
        "DOTNET_ROOT": str(Path.home() / ".dotnet10"),
        "PATH": f"{Path.home() / '.dotnet10'}:{os.environ.get('PATH', '')}",
    }
    r = subprocess.run(
        [
            str(Path.home() / ".dotnet10" / "dotnet"),
            "build",
            "-c",
            "Release",
            "--nologo",
            "-v",
            "q",
        ],
        cwd=str(build_dir),
        capture_output=True,
        text=True,
        env=env,
        timeout=600,
    )
    check(
        r.returncode == 0,
        "extractor builds with locked restore",
        r.stderr.strip().splitlines()[-1] if r.stderr.strip() else "",
    )
    src_bin = build_dir / "bin" / "Release" / "net10.0"
    check((src_bin / "tat-extract.dll").is_file(), "built extractor exists")
    with tempfile.TemporaryDirectory(prefix="oodle-fixture-") as tmp:
        # Symlink farm (not a copy): /tmp has a tight quota and the build
        # tree is ~100 MB. Only the entry assembly (+ its two JSON sidecars)
        # and the Oodle lib itself are real files: the .NET host resolves
        # AppContext.BaseDirectory through a symlinked entry dll, which
        # would point the gate at the build dir instead of the fixture.
        stage = Path(tmp) / "ex"
        stage.mkdir()
        entry_files = {
            "tat-extract.dll",
            "tat-extract.deps.json",
            "tat-extract.runtimeconfig.json",
            "liboodle-data-shared.so",
        }
        for child in src_bin.iterdir():
            if child.name in entry_files:
                continue
            (stage / child.name).symlink_to(child)
        for name in (
            "tat-extract.dll",
            "tat-extract.deps.json",
            "tat-extract.runtimeconfig.json",
        ):
            shutil.copyfile(src_bin / name, stage / name)
        lib = stage / "liboodle-data-shared.so"
        # Negative control: wrong bytes, correct name.
        lib.write_bytes(b"not-the-pinned-oodle-library" * 64)
        out = Path(tmp) / "out"
        r = subprocess.run(
            [
                str(Path.home() / ".dotnet10" / "dotnet"),
                str(stage / "tat-extract.dll"),
                "list",
                "--game",
                str(Path(tmp) / "no-game"),
                "--out",
                str(out),
            ],
            capture_output=True,
            text=True,
            timeout=300,
            env=env,
        )
        check(r.returncode != 0, "wrong-byte Oodle fails (non-zero exit)")
        check(
            "sha256 mismatch" in (r.stderr + r.stdout).lower()
            or "size mismatch" in (r.stderr + r.stdout).lower(),
            "wrong-byte Oodle fails on the pin",
            (r.stderr + r.stdout).strip()[:300],
        )
        check(
            "mounted" not in (r.stderr + r.stdout).lower(),
            "wrong-byte Oodle fails before any pak mount",
        )
        # Positive control: the pinned lib passes the gate. Source it from
        # the main checkout's build tree (derived from git, never a
        # hardcoded path) only if it hashes to the pin; point the run at a
        # missing game dir so it must fail LATER (mount), proving
        # EnsureOodle passed.
        donor = _pinned_lib_donor(expected_sha)
        if donor is None:
            skip("pinned-lib positive control", "no pinned lib available")
            return
        # Real copy, not a symlink: .NET FileInfo.Length stats the link
        # itself, so a symlinked lib correctly fails the size gate.
        lib.unlink()
        shutil.copyfile(donor, lib)
        r = subprocess.run(
            [
                str(Path.home() / ".dotnet10" / "dotnet"),
                str(stage / "tat-extract.dll"),
                "list",
                "--game",
                str(Path(tmp) / "no-game"),
                "--out",
                str(out),
            ],
            capture_output=True,
            text=True,
            timeout=300,
            env=env,
        )
        combined = (r.stderr + r.stdout).lower()
        check(
            "sha256 mismatch" not in combined and "size mismatch" not in combined,
            "pinned Oodle passes the pin gate",
        )
        # Failure must happen AT the mount (proving EnsureOodle passed), not
        # at the pin gate or an unrelated startup step: CUE4Parse throws from
        # DefaultFileProvider.Initialize for the missing game dir (failure
        # text is third-party, so assert the stable frame rather than the
        # message; CUE4Parse is hash-locked, so a bump means re-reviewing).
        check(
            r.returncode != 0
            and "mounted" not in combined
            and "defaultfileprovider.initialize" in combined,
            "pinned Oodle reaches the (failing) mount stage, not the pin gate",
            (r.stderr + r.stdout).strip()[:300],
        )


def _pinned_lib_donor(expected_sha: str) -> Path | None:
    """Find a lib file hashing to the pin (current checkout build tree first).

    Derived from git like the Makefile's MAIN_CHECKOUT fallback; the
    candidate is hashed in-test and used only on an exact match. The current
    checkout's Release and Debug candidates are searched before the main
    checkout's, which is consulted only when it differs from the current
    checkout.
    """
    import hashlib

    try:
        common = subprocess.run(
            ["git", "rev-parse", "--path-format=absolute", "--git-common-dir"],
            cwd=str(ROOT),
            capture_output=True,
            text=True,
            timeout=30,
        )
    except (OSError, subprocess.TimeoutExpired):
        return None
    if common.returncode != 0:
        return None
    main_checkout = Path(common.stdout.strip()).parent
    roots = [ROOT.resolve()]
    if main_checkout != ROOT.resolve():
        roots.append(main_checkout)
    for root in roots:
        for cfg in ("Release", "Debug"):
            cand = (
                root
                / "tools"
                / "tat-extract"
                / "bin"
                / cfg
                / "net10.0"
                / "liboodle-data-shared.so"
            )
            if (
                cand.is_file()
                and hashlib.sha256(cand.read_bytes()).hexdigest() == expected_sha
            ):
                return cand
    return None


if __name__ == "__main__":
    main()
