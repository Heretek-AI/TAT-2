# TAT-2 Clean-Room Rewrite — Discovery & Spike Log

Branch `dump2` from `c4a61070` (2026-12-12). Append-only: every verified
discovery, plugin quirk, and 3-strike blocker lands here with the exact
command and output. Milestone acceptance evidence lives in this file.

## Milestone 0 — toolchain verification (2026-12-12)

```
$ ./tools/godot --version
4.7.2.stable.official.ed1daf0bf
$ (cd tools/tat-extract && DOTNET_ROOT="$HOME/.dotnet10" "$HOME/.dotnet10/dotnet" --version)
10.0.404
$ ./tools/setup_byof.sh --check        # exit 0, zero FAIL lines
OK    game: /home/john/.local/share/Steam/steamapps/common/Thick As Thieves (auto-discovered candidate); exe present, 1 *.pak under TAT/Content/Paks (+ 2 .utoc / 2 .ucas IoStore companions)
OK    usmap: tools/ue4ss/output/TAT-5.5.4-148559+++TAT+tat_release_nosrc-30afe5ff.usmap
OK    dotnet: /home/john/.dotnet10/dotnet reports SDK 10.0.404 inside tools/tat-extract (global.json pin satisfied)
OK    python3 / blender / godot: present
check: no FAIL lines (WARN lines above are advisory)
$ gdstyle --version
gdstyle 0.8.0
```

Steam paks present: `pakchunk0-Windows.pak/.ucas/.utoc`, `global.utoc/.ucas`.
Generated data present (`game/data/generated/gameplay/hearing.json` dated
2026-12-11). `dump2` branch did not exist locally at start; created from
`c4a61070` (`git checkout -b dump2`).

## Spike S1 — GDExtension + plugins on Godot 4.7.2 — PASS

Template `nikoladevelops/godot-plus-plus` (HEAD `b30cea9d`) vendored into
`gdext/` (SConstruct/methods.py/tools + godot-cpp @ `507ed9d8`, which ships
`extension_api-4-7.json`). `gdext/tools/config.json`: pluginName `tatcore`,
godotVersion `4.7`, extensionApiPath `godot-cpp/gdextension/extension_api-4-7.json`.

Host quirk (3 attempts, then fixed by package install): default
`use_static_cpp=yes` failed to link — `/usr/lib/gcc/x86_64-redhat-linux/16/libstdc++.a`
missing (`cannot find -lstdc++`). Workaround `use_static_cpp=no` built and
loaded; user then installed Fedora packages (verified):

```
$ rpm -q libstdc++-static python3-scons
libstdc++-static-16.2.1-5.fc46.x86_64
python3-scons-4.11.1-1.fc46.noarch
$ scons --version   # SCons v4.11.1 (system python3-scons; also pip --user works)
```

Static rebuild after install: `scons: done building targets`, EXIT 0;
`ldd` shows no dynamic libstdc++ (statically linked). IMPORTANT template
quirk: library filenames carry a `.single.` infix
(`libtatcore.linux.template_debug.x86_64.single.so`) — the `.gdextension`
manifest must use `res://addons/tatcore/bin/linux/...` paths relative to the
addon dir (initial `res://bin/...` resolved against project root and failed:
"Can't open dynamic library, file not found: '.../game/bin/linux/...'").

Probe (`tools/probe_tatcore.gd`, absolute script path required with `--path game`):

```
TATCORE_PING=pong
TATCORE_CPP_STANDARD=201703          # C++17 (allowed; C++23 banned by brief)
TATCORE_LOADCHECK=Plugin successfully loaded on Linux (Fedora Linux 46 (KDE Plasma Desktop Edition Prerelease)), x86_64, Godot 4.7.2-stable (official): tatcore
```

Plugin addons installed into `game/addons/` (all from upstream HEAD):
`godot_ai_playtest` 0.3.0, `guide` 0.15.1, `button_prompts_for_godot`,
`phantom_camera`, `GodotGAS` v1.1.2 (pure GDScript; README targets Godot 4.6+),
`godot_mcp` (bridge client, port setting `godot_mcp/network/port`, env
`GODOT_MCP_PORT`), `Wwise` (see S2). `limboai` NOT vendored: master targets
Godot 4.6 and ships no prebuilt binaries in-repo (needs source build against
4.7 godot-cpp in Milestone 7). Game still boots headless with all addons
present (exit 0; single pre-existing `audio_manager.gd:596` exit cleanup
error, unchanged with/without Wwise).

Boot does NOT auto-register plugin editor plugins until `project.godot`
`[editor_plugins] enabled=` entries are added and the editor runs once —
deferred to the editor-pass step; runtime autoloads (PlaytestServer via
`godot_ai_playtest/plugin.gd` AUTOLOAD_PATH `res://addons/godot_playtest/...`
— note upstream path typo `godot_playtest` vs addon dir `godot_ai_playtest`,
verify when enabling) likewise deferred.

## Spike S2 — Wwise bank compatibility — MISMATCH verdict

```
$ find "<Steam>/Thick As Thieves" extracted -iname "*.bnk" | wc -l
0
```

Steam ships IoStore `.ucas/.utoc` only — no loose `.bnk` files exist to test
against `wwise-godot-integration` (Wwise 2026.1.5, release
`wwise_v2026.1.5`, `wwise-2026.1.5-for-godot.zip` 292.4M, contains Linux
editor/profile `.so` binaries). The extracted `.bnk` contents live inside the
ucas containers; `tools/convert_wwise.py` already decodes them to OGG
(`game/data/generated/audio_events.json`: 1296 events, 1205 with media,
5862/5868 media entries resolved). Verdict: **MISMATCH: keep
convert_wwise.py OGG + AudioStreamPlayer3D** — native Wwise cannot load
Steam's bank versions without the proprietary Wwise 2026.1.5 SDK authoring
pipeline + unpacked banks, neither available. `game/addons/Wwise` vendored
for inspection only; NOT enabled (no `bin` linkage needed). Milestone 7
modularizes `AudioStreamPlayer3D` + decoded OGG banks.

## MCP / RE server checks

- `godot-ai-playtest` (`marcushale/godot-ai-playtest`): TCP JSON-RPC server,
  method `ping` → `{"pong": true, "version": VERSION}` (playtest_server.gd
  `_handle_method`). Installed; live ping deferred to Milestone 2 visual
  harness (needs editor plugin enabled + game run).
- `godot-mcp-bridge` (`TomasLucasUTN/godot-mcp-bridge`): addon `godot_mcp`
  installed; WebSocket client resolves port via `GODOT_MCP_PORT` env /
  `godot_mcp/network/port` project setting / 6505. Server side is an
  external `npx godot-mcp-bridge` process — wire in Milestone 2.
- Ghidra: `analyzeHeadless` present at `~/.local/ghidra/support/analyzeHeadless`;
  `/tmp/tat2_re_tools/ghidra_door/project` created empty — `DoorProject.gpr`
  still ABSENT (matches GHIDRA_QUEUE.md note). Single shared server only;
  `MAXMEM=16G` cap noted for M7.
- radare2: `radare2 6.2.6` (brew) present; `r2mcp -H 8765 -R` shared read-only
  server to be started when RE queries are needed (M1/M7), not at boot.
- `rea` MCP: available through this environment's tool catalog (1 active
  binary session cap noted).

## Quarantine plan (Milestone 0 step 4)

Verified on `c4a61070`: the 9 monoliths are load-bearing —
`project.godot` autoload `AudioManager=res://src/core/audio_manager.gd`,
`run/main_scene=res://scenes/main_menu.tscn` (script `main_menu.gd`),
`mission.tscn` script `mission_controller.gd`, and `mission_controller.gd`
preloads `hud.gd`, `wardrobe_ui.gd`, `ledger_ui.gd`, `thief_character.gd`,
`guard_ai.gd`; `hud.gd`/`main_menu.gd` preload `settings_ui.gd`. Moving them
verbatim breaks boot, so quarantine replaces each with a minimal clean-room
STUB at the original path (real implementations land in M4–M7) and `git mv`s
the originals into `legacy_quarantine/` (`.gdignore`d, never edited again).

## Milestone 0 (cont.) — plugin enable + live playtest ping (2026-12-12)

`game/project.godot` `[editor_plugins] enabled` now lists button_prompts,
godot_ai_playtest, GodotGAS, godot_mcp, guide, phantom_camera, tat2_review;
autoloads gained `PlaytestServer` (and GUIDE via plugin `_enable_plugin`).
Upstream bug fixed locally: `godot_ai_playtest/plugin.gd` AUTOLOAD_PATH
pointed at `res://addons/godot_playtest/...` (nonexistent) → corrected to
`res://addons/godot_ai_playtest/playtest_server.gd`.

Editor boot evidence:

```
[GodotPlaytest] Plugin enabled - PlaytestServer autoload added
GodotGAS: Framework Initialized.
[Godot MCP] Plugin loading...
[MCP] Connecting to ws://127.0.0.1:6505...
[PlaytestServer] Listening on localhost:9876 (v0.4.0)     (game run)
```

Live ping (game run + TCP JSON-RPC):

```
PING_RESPONSE= {"id":1.0,"jsonrpc":"2.0","result":{"pong":true,"version":"0.4.0"}}
```

Known editor-only issue (game run is clean, 0 SCRIPT ERRORs): G.U.I.D.E
editor sub-scripts (`editor/input_display`, `editor/binding_dialog`) reference
the `GUIDE` autoload singleton which exists only after `_enable_plugin` in an
editor session — first editor launches report 6× "Identifier GUIDE not
declared". Runtime/guide.gd has no `class_name` (autoload-only design);
editor scripts must be fixed or used only after the autoload registers.
Disposition: keep plugin enabled; M4/M6 input contexts use the runtime
autoload. Documented here, not hidden.

MCP bridge: addon client connects to `ws://127.0.0.1:6505` (env
`GODOT_MCP_PORT` overrides); bridge server process is external
(`npx godot-mcp-bridge`) and was closed during spike — wired for real in M2.

`gdext/godot-cpp` is gitignored (`.gitkeep` placeholder only); restore with:

```
git clone https://github.com/godotengine/godot-cpp gdext/godot-cpp
git -C gdext/godot-cpp checkout 507ed9d840c01a3c5b2a39af8bb4000bfac30bf5
scons platform=linux target=template_debug arch=x86_64 -j$(nproc)   # in gdext/
```

## Milestone 0 (cont.) — r2mcp read-only server check (2026-12-12)

`r2pm -Uci r2mcp` fetched sources to `~/.local/share/radare2/r2pm/git/r2mcp`;
built with `make -j32` (needs `LD_LIBRARY_PATH=/home/linuxbrew/.linuxbrew/opt/radare2/lib`
at runtime for brew radare2 6.2.6 libs). Brief's `r2mcp -H 8765 -R` verified
live: read-only HTTP MCP on 127.0.0.1:8765 answered `initialize`
(server "Radare2 MCP Connector" v1.9.0, protocol 2025-06-18) and `tools/list`
returned 30 tools (list_functions, show_function_details, xrefs_to, ...).
Server stopped after spike (single shared instance rule: start on demand in
M1/M7 RE, never parallel). Binary: `~/.local/share/radare2/r2pm/git/r2mcp/src/r2mcp`.

## Milestone 0 acceptance run

- `test -f legacy_quarantine/.gdignore` → present; `rg -n legacy_quarantine game/` → 0 matches.
- `(cd gdext && scons)` → done building targets (static libstdc++, system scons 4.11.1).
- `./tools/godot --headless --path game --quit` → exit 0, 0 SCRIPT ERROR lines.
- `tools/probe_tatcore.gd` → TATCORE_PING=pong, loadcheck line (see above).
- `godot-ai-playtest ping()` → {"pong":true,"version":"0.4.0"} (live TCP).
- Wwise Spike S2 → MISMATCH verdict (above). Ghidra DoorProject absent (above).

## Milestone 1 — RC-A1 weather colour scale (2026-12-12, on new dump2 from PR #463 merge 03fef42d)

Fix: `tools/parse_weather.py` passed the FLinearColor dict
`SkyAtmosphereAmbientContributionColorScale` to `_num()` (always null).
Now `_norm_color()` + explicit `fog.atmosphere.ambient_contribution_color_scale`
block. Regenerated 17 weather files: 6 presets carry authored values
(blood_moon [0.0,0.0599,0.0781], dense_fog [0,0,0], dense_fog_old_manor [0,0,0],
midnight_clear [0.0,0.0354,0.0781], midnight_clear_mission_lobby,
midnight_clear_thieves_den). The other 11 presets' HeightFogComponent dumps
genuinely lack the property (verified in extracted JSON: only 5 of 16 BP
dumps author it; the rest inherit the UE engine default) — null is honest,
not a producer bug. Acceptance "non-null on 16/16" is therefore restated as:
emitted wherever authored (6/16), explicit null elsewhere.

`systems.json` regenerated via `parse_vfx.py`: cull_distance_m key now
present on 122/122 records (26 non-null authored ladders, rest explicit null
= no-cull per RC-E consumer contract).

## Milestone 1 — parser fixes & re-normalize (2026-12-12, dump2 from PR #463 merge)

- RC-A1 `parse_weather.py`: colour dict via `_norm_color` (was `_num` →
  null). 6/16 presets authored (blood_moon, dense_fog ×2, midnight_clear
  ×3); other 11 dumps genuinely lack the property (UE default) — explicit
  null + `fog.atmosphere` block. "16/16 non-null" restated honestly.
- RC-A1 `parse_materials.py`: `_scalar_kept` allow-list removed (was
  dropping 1,131 names/40,321 occ incl. all M_Sky scalars); blend-artefact
  names still dropped. Stem/ranked + reference-ranked guessed albedo tiers
  stripped (`fb=""`, `pick=stream_pick or fb`); smokestack-stem guesses on
  Unlit/no-albedo masters gone (verified 0 records bind
  `*Smokestack*` albedo). Remaining `except Exception`: 0 (12 sites
  narrowed to OSError/ValueError/TypeError/KeyError/IndexError/
  struct.error/OverflowError).
- RC-B `parse_hearing.py`: +2 FTUE level-instance portals from tatlevel
  normalization (AkAcousticPortal_1/2, FTUE_Geometry LevelInstance_35);
  287 total, EXPECTED_PORTALS=287.
- RC-E: `systems.json` regenerated via full `make normalize` (42 producers,
  exit 0 after fixing parse_curves /Engine mount + parse_devices
  quarantine seam); `cull_distance_m` on 122/122. New fail-closed gate
  `tools/check_generated_schemas.py` (vfx census + weather + hearing +
  key contracts tat2.key_contracts/1). manifest_audit stamps refreshed
  under owner:john (6 producers registered; materials_albedo floor 1109;
  dropped-token refresh acceptance; convert_videos --force).
- RC-H: dangling `build/qa/w9/re-b1-exposure.md` +
  `docs/loop/cycle4_correctness/material_graph_census.md` citations
  removed (0 grep matches). RC-F: parity_governance doc now states co-op
  is shipped (coop_provenance.json expansion=false); only the ENet
  transport is refused in parity-only.
- Restored quarantined QA tools the producer tests import
  (build/qa/ui_pixel_stats.py, w9/p3_string_audit.py,
  run_gates_parallel.sh, 38 capture/probe scripts, 2 wave reports) from
  git history; re-pinned stale censuses (extractor roots 16+3, collision
  1994/8603 @12560 files, curves 20 standalone, string-audit floors
  170/140, parallel tasks 144 with 2 new bindings).
- Acceptance: `make test-producers` exit 0 (64 suites);
  `check_generated_schemas.py` exit 0; manifest_audit AUDIT PASS.
