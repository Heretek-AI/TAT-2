# TAT-2 setup (BYOF): bring your own game

This guide gets a fresh clone running against **your own** copy of *Thick As
Thieves*.

## Premise: BYOF license

- You need a legitimate Steam copy of *Thick As Thieves* (the shipped UE5.5
  build). The extractor reads that install on your machine; nothing is
  downloaded from anywhere except the pinned toolchain pieces listed below.
- **This repository redistributes no game files.** Extracted content is
  private, machine-local BYOF data. The gitignore rules keep it out of git:
  `extracted/` (`.gitignore:2`), `game/assets/` (`.gitignore:5`),
  `game/data/generated/` (`.gitignore:6`), `*.usmap` (`.gitignore:19`) and
  `tools/ue4ss/output` (`.gitignore:22`) are all ignored. The `map`-derived
  trees under `game/assets/ue/` therefore also stay local.
- Private use only. Do not commit, upload or redistribute anything under
  `extracted/`, `game/assets/` or `game/data/generated/`.

The one-command entry point is `tools/setup_byof.sh`:

```bash
./tools/setup_byof.sh --check      # verify game, usmap, SDK pin, python3, Blender, Godot
./tools/setup_byof.sh --extract    # build extractor + full dump into extracted/
./tools/setup_byof.sh --normalize  # make normalize (generated JSON for the game)
make run                           # launch via tools/godot
```

Modes compose and always run in the order **check → extract → normalize**:

```bash
./tools/setup_byof.sh --check --extract --normalize
./tools/setup_byof.sh --extract --stage tables,json
./tools/setup_byof.sh --extract --stage anims --stage census
./tools/setup_byof.sh --check --game "<path-to-Thick-As-Thieves>"
```

`--stage` accepts `list`, `raw`, `census`, `tables`, `anims`, `json`
(repeatable and/or comma-separated). Without `--stage`, `--extract` runs the
full `make extract`. Exit codes: `0` success (for `--check`, no FAIL lines),
`1` on failure (game missing, python3 missing, decoding stage without a
usmap, unexpected `errors.log` lines, normalize without `extracted/`), `2`
on usage errors. `./tools/setup_byof.sh --help` prints the full text.

## Prerequisites

| Requirement | Notes |
|---|---|
| Game | Your own Steam install of *Thick As Thieves* (UE5.5). Discovered automatically; see "Game discovery" below. |
| .NET SDK | **Exactly 10.0.404.** `tools/tat-extract/global.json` pins it with `rollForward: disable`, so a newer SDK alone fails. Install into `$HOME/.dotnet10` (the Makefile default `DOTNET_ROOT`) or set `DOTNET_ROOT` to wherever the exact SDK lives. |
| python3 | Required by `--normalize` (all producers) and `tools/check_census.py`. `--check` FAILs without it. |
| make | Drives `build-extractor`, `extract`, `normalize`, `anims`, `run`, … |
| Godot 4.7.2 | Via the `tools/godot` wrapper, which pins `4.7.2.stable.official.ed1daf0bf`: prefers the native binary at `$HOME/.local/opt/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64`, falls back to a Flatpak `org.godotengine.Godot`. Used by `make run`. |
| Blender | Only for the animation USD→GLTF step (`make anims` / `--stage anims`). `--check` warns if absent; the script skips conversion with the exact command to run later. |
| Network (once) | First extractor build restores NuGet packages; first extraction fetches the pinned Oodle library (see below). Offline hosts must pre-seed both. |

## Quickstart

```bash
git clone <your-fork-or-remote> "$HOME/Projects/TAT-2"
cd "$HOME/Projects/TAT-2"
./tools/setup_byof.sh --check
./tools/setup_byof.sh --extract
./tools/setup_byof.sh --normalize
make run
```

Post-extract steps (from the README quickstart; optional/heavy, run after a
clean extraction):

```bash
make anims                # animation USD->GLTF via Blender (~30 min; heavy)
tools/reimport_assets.sh  # Godot asset import
make desktop-texture-cap  # 1024 px texture cap + mipmaps (rerun after any clean extract)
```

Note: a full `./tools/setup_byof.sh --extract` already decodes the anims
stage (the Makefile `extract` sequence includes it), but the Blender
USD→GLTF conversion is the separate `make anims` step — or use
`./tools/setup_byof.sh --extract --stage anims`, which runs the decode and
then the same Blender command `make anims` runs:

```bash
/usr/bin/blender --background --python tools/usd_to_gltf.py -- extracted/anims/usd game/assets/ue/Anims --manifest game/data/generated/anims_manifest.json
```

## Game discovery

Resolution order: `--game` > `$TAT_GAME` > auto-discovered candidates, in
this exact order:

1. `$HOME/.local/share/Steam/steamapps/common/Thick As Thieves`
2. `$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/common/Thick As Thieves` (Flatpak Steam)
3. `C:/Program Files (x86)/Steam/steamapps/common/Thick As Thieves`
4. `C:/Program Files/Steam/steamapps/common/Thick As Thieves`
5. `/c/Program Files (x86)/Steam/steamapps/common/Thick As Thieves` (Git Bash form of 3)
6. `/c/Program Files/Steam/steamapps/common/Thick As Thieves` (Git Bash form of 4)

A candidate **qualifies** only if it contains
`TAT/Binaries/Win64/TAT-Win64-Shipping.exe` **and** at least one
`TAT/Content/Paks/*.pak`. The script counts `*.pak` files and also reports
`.utoc`/`.ucas` companions — current builds ship IoStore companions beside
the `.pak` files, which is expected, not an error. (The extractor mounts
only `TAT/Content/Paks` top-directory and warns about any sibling pak
entries it does not mount.)

An explicit `--game`/`$TAT_GAME` that does not qualify **fails closed**
(exit 1) with the precise missing piece — it never silently falls through to
another candidate. If no candidate qualifies, `--check`/`--extract` list
every candidate tried with what is missing at each.

### Windows / Git Bash notes

- Steam libraries on non-`C:` drives: add the library via Steam
  (Settings > Storage > add drive/folder), then either let the script find
  it via `--game "<drive>/SteamLibrary/steamapps/common/Thick As Thieves"`
  or set `TAT_GAME="<that path>"` before running the script. Steam's
  `<SteamLibrary>/steamapps/libraryfolders.v` records every library
  location if you need to look one up.
- Always quote paths containing spaces (the install folder is literally
  `Thick As Thieves`): `--game "$TAT_GAME"`, `USMAP="<path with spaces>.usmap"`.
- **Extraction must run on Linux.** The extractor's Oodle pins cover
  `liboodle-data-shared.so` only; `EnsureOodle` in
  `tools/tat-extract/Program.cs` refuses to fetch an unpinned library on
  any other OS ("Oodle pins cover Linux only"). Run extraction on Linux or
  under WSL2 for a Windows-owned install (WSL paths look like
  `/mnt/<drive>/...`); Windows remains fine for owning and playing the game.

## The .usmap file (provenance and resolution)

Unversioned packages cannot decode without a UE4SS-style mappings file. The
`.usmap` is produced by a UE4SS CXX header dump against the game; the dump
emits a `TAT-*.usmap` file (name pattern like
`TAT-5.5.4-<build-id>.usmap`). Place it in `tools/ue4ss/output/` (gitignored)
in your checkout, or point at it explicitly:

```bash
USMAP="<path-to-TAT-usmap>" ./tools/setup_byof.sh --extract
./tools/setup_byof.sh --extract --usmap "<path-to-TAT-usmap>"
```

Resolution order (script and Makefile agree on the first three):
`--usmap`/`USMAP` > `TAT_USMAP` > `tools/ue4ss/output/*.usmap` (first match).
The script then adds one clearly-labelled extra fallback the Makefile's own
wildcard does **not** use: the main checkout's `tools/ue4ss/output/*.usmap`,
derived via `git rev-parse --path-format=absolute --git-common-dir` (the same
derivation as the Makefile's `MAIN_CHECKOUT`, Makefile lines 27–28). When
that fallback resolves, `--extract` passes `USMAP=` explicitly so the
Makefile receives the file its local-only wildcard would miss.

Worktree caveat: `tools/ue4ss/output/` is gitignored, so a linked worktree
usually does not have it. Symlink it read-only from the main checkout before
running decode stages there:

```bash
ln -s <main-checkout>/tools/ue4ss/output tools/ue4ss/output
```

Distinct from the fallback above: `make audit` passes `--require-usmap`,
which pins `tools/ue4ss/output/*.usmap` **inside this checkout** and refuses
the main-checkout fallback — a worktree must symlink the directory (above)
before the audit family will pass.

The usmap is only required by decoding stages (`tables`, `json`, `anims`,
and full extract). `list`/`raw`/`census` only enumerate paths and run
without it; `--check` therefore warns (never fails) on a missing usmap.

## SDK pin and Oodle first run

**SDK pin.** `tools/tat-extract/global.json`:

```json
{
  "sdk": {
    "version": "10.0.404",
    "rollForward": "disable",
    "allowPrerelease": false
  }
}
```

Only SDK 10.0.404 builds the extractor. `make build-extractor` cds into
`tools/tat-extract` so this file is honoured, with `DOTNET_ROOT` defaulting
to `$HOME/.dotnet10` (Makefile line 3). `--check` probes
`$DOTNET_ROOT/dotnet` when present (else a `dotnet` on PATH) — a WARN-only
check — and asks the SDK its version from inside `tools/tat-extract`.

**Oodle first run.** On the first pak mount the extractor fetches the pinned
OodleUE release zip once (network required), verifies SHA-256 **before**
unpacking, verifies the extracted library, then atomic-renames it into
`tools/tat-extract/bin/Release/net10.0/` — `liboodle-data-shared.so` from
release `2026-06-04-1357` (Oodle 2.9.16), per `tools/tat-extract/oodle_pins.json`:

- zip SHA-256: `458c66945ea6124d4f6fcf64cec5601ab230f61f6677a6ecab6cca621a9d0e11`
- library SHA-256: `f21d70299bbe873f63e8aef778b30f4dee6dec1fc09140c185caf1f8d153f771`
- library size: `1134304` bytes

A pre-seeded wrong-byte file fails closed before load; delete it and re-run
to fetch the pinned build. For offline hosts, pre-seed the verified
`liboodle-data-shared.so` into `tools/tat-extract/bin/Release/net10.0/`.
Every run records the resolved library name/bytes/SHA-256 and the host
runtime in `extracted/extract_report.json`.

## Blender step

Only used for animation conversion. `make anims` (and `--stage anims` in this
script) runs the extractor's `anims` decode, then:

```bash
/usr/bin/blender --background --python tools/usd_to_gltf.py -- extracted/anims/usd game/assets/ue/Anims --manifest game/data/generated/anims_manifest.json
```

If Blender is absent the script warns, prints this exact command for later,
and continues — the decode itself has already succeeded.

## Verification checklist

After `--extract`/`--normalize`, confirm:

- [ ] `extracted/census.json`: `total_packages` is **12560** on the current
      build, and `dumped_packages` is **12465** on the current build
      (`tools/check_census.py` floors: total ≥ 12560, dumped ≥ 12451 —
      raise, never lower). A different total usually means the game was
      updated; re-extract (see troubleshooting).
- [ ] `extracted/errors.log`: marker `# run ... errors N` plus **0 unexpected**
      lines. On the current build a clean run shows **14 known BlendSpace
      lines** (`... is not supported for conversion` for
      `UBlendSpace`/`UAimOffsetBlendSpace` assets — CUE4Parse has no
      BlendSpace support; the exact asset list is `KNOWN_UNSUPPORTED_ANIM`
      in `tools/manifest_audit.py`). Do not expect a bare `errors 0` until
      BlendSpace support lands. Any other line is unexpected and the script
      fails with the last 20 lines printed.
- [ ] AssetRegistry stability across re-extracts:
      `md5sum extracted/raw/TAT/AssetRegistry.bin`, then
      `./tools/setup_byof.sh --extract --stage raw` and compare — the hash
      should be stable on the same game build (stability across your own
      re-runs is the check; there is no universal constant to match).
- [ ] `make normalize` exits 0 (all producers; it fails closed if any is
      missing or errors).
- [ ] `python3 tools/check_census.py` passes.
- [ ] `make run` launches the game.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Game not found (`--check` lists every candidate) | Install the game via Steam, add the correct Steam library (Settings > Storage), or pass `--game "<path>"` / set `TAT_GAME="<path>"`. An explicit override that misses the exe or any `.pak` fails closed on purpose — fix the path. Check `<SteamLibrary>/steamapps/libraryfolders.v` for library locations. |
| usmap missing / decoding stage refuses to run | Dump with UE4SS (CXX header dump → `TAT-*.usmap`) into `tools/ue4ss/output/`, or set `USMAP="<path-to-TAT-usmap>"`. In a linked worktree, symlink `tools/ue4ss/output` from the main checkout (gitignored dir). `list`/`raw`/`census` do not need it. |
| SDK mismatch (build refuses, `rollForward=disable`) | Install exactly .NET SDK **10.0.404** into `$HOME/.dotnet10` or set `DOTNET_ROOT`. A newer 10.0.x alone does not satisfy the pin; bumping the pin means editing `global.json` + lockfile deliberately. |
| Oodle offline / hash mismatch | First run needs network (pinned zip fetched + verified once). Offline: pre-seed the verified `liboodle-data-shared.so` (SHA-256 `f21d70299bbe873f63e8aef778b30f4dee6dec1fc09140c185caf1f8d153f771`, 1134304 bytes) into `tools/tat-extract/bin/Release/net10.0/`. On mismatch, delete the file in the extractor bin dir and re-run to fetch the pinned build. |
| `errors.log` unexpected lines | Run `tail -n 20 extracted/errors.log`. Lines matching the BlendSpace allowlist in `tools/manifest_audit.py` (`KNOWN_UNSUPPORTED_ANIM`, marker `is not supported for conversion`) are known (14 on the current build); anything else is a real decode failure — re-extract that stage and inspect. |
| Census drift (total ≠ 12560) | The game was updated. Re-run `./tools/setup_byof.sh --extract` against the new install and expect the total to move; `tools/check_census.py` floors are the gate, not the exact current-build numbers. |
| `make normalize` refuses (symlinked `game/data/generated`) | In a linked worktree where `game/data/generated` is a symlink, producers would mutate the main checkout's data, so the Makefile refuses. Regenerate at merged HEAD, or recreate the worktree with `tools/setup_worktree.sh --private-data`. |
| Blender missing | Only the anims USD→GLTF step needs it. Install Blender, or run the printed command later: `/usr/bin/blender --background --python tools/usd_to_gltf.py -- extracted/anims/usd game/assets/ue/Anims --manifest game/data/generated/anims_manifest.json`. |
| Paths with spaces (`Thick As Thieves`) | Quote every path argument: `--game "$TAT_GAME"`, `USMAP="<path with spaces>.usmap"`, and pass quoted values to `make ... USMAP="..."`. |
