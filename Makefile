# Overridable install root for hosts where the pinned SDK lives elsewhere
# (the exact 10.0.404 SDK + locked restore are still enforced by global.json).
DOTNET_ROOT ?= $(HOME)/.dotnet10
DOTNET := $(DOTNET_ROOT)/dotnet
# Prefer the native 4.7.2 binary; tools/godot falls back to Flatpak.
GODOT  ?= tools/godot
EX     := tools/tat-extract/bin/Release/net10.0/tat-extract

TEXTURE_CAP ?= 1024
MOBILE_ABI  ?= arm64
QA_CONTRACT ?= 0
KEYSTORE_PROPS := $(HOME)/.config/tat2/keystore.properties

# Mapping file for unversioned packages. `tools/ue4ss/output` is gitignored and
# a git worktree usually does not have it, so fall back to the main checkout
# derived from the shared git dir. An explicit `USMAP=` / `TAT_USMAP=` wins.
#
# Worktree note (SEC-08): `make audit`, `audit-bootstrap` and
# `audit-refresh-stamps` pass `--require-usmap`, which pins
# `tools/ue4ss/output/*.usmap` *inside this checkout*. That fallback is not used
# by the audit gate, so a linked worktree must symlink the gitignored trees
# read-only from the main checkout before running the audit family:
#   ln -s <main>/tools/ue4ss/output tools/ue4ss/output
#   ln -s <main>/tools/bin          tools/bin
# `make audit` also version-checks tools/bin/vgmstream and fails closed on a
# missing bin tree; do not copy private data into git.
GIT_COMMON := $(shell git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
MAIN_CHECKOUT := $(if $(GIT_COMMON),$(abspath $(GIT_COMMON)/..),)
USMAP ?= $(TAT_USMAP)
ifeq ($(USMAP),)
USMAP := $(firstword $(wildcard tools/ue4ss/output/*.usmap))
endif

# The `cubemaps` stage's post-condition (tools/check_cubemap_export.py) reads
# the tree the pass wrote; overridable so the recipe test can point it at a
# fixture instead of the real extraction.
CUBEMAP_ROOT ?= extracted/assets/TAT/Content/Cubemaps

.PHONY: build-extractor extract json extract-json cubemaps anims normalize audit audit-bootstrap audit-refresh-stamps audit-imports content-overrides check-logic check-consumers string-audit check-greps gate-ratchet test test-producers check-fast gates-parallel run editor review review-capture bake-review bake-review-core desktop-texture-cap texture-cap-check audio-tools linux-build linux-stamp-verify linux-run android-prepare android-debug android-debug-gl android-release

# Run from the extractor directory so tools/tat-extract/global.json is honoured:
# dotnet resolves global.json from the current working directory upward, and the
# file pins the exact .NET 10 SDK (10.0.404) with rollForward=disable, so
# only that SDK builds the extractor. NuGet.Config restricts restore to
# nuget.org and packages.lock.json hash-locks the full transitive closure
# (issue #72 BETA-05). A host SDK update needs a deliberate global.json +
# lock-file bump; the extractor report records the
# runtime that actually built/ran it (extracted/extract_report.json).
build-extractor:
	cd tools/tat-extract && DOTNET_ROOT=$(DOTNET_ROOT) PATH=$(DOTNET_ROOT):$(PATH) $(DOTNET) build -c Release
	cp tools/tat-extract/native/linux-x64/CUE4Parse-Natives.so tools/tat-extract/bin/Release/net10.0/

# P3-3B.4 / round-2 F3: standalone filtered package dump for Destructibles.
# This is NOT part of `extract`: the new `TAT/Content/Destructibles/` tables
# root already dumps GC_ChestTrunkALid and friends in the `tables` stage.
# `--usmap` is resolved above (env USMAP/TAT_USMAP, the worktree's
# tools/ue4ss/output, or the main checkout's copy) and `--fail-on-error` makes
# a package that fails to map exit non-zero instead of a silent ok=0/fail=N.
json: build-extractor
	@if [ ! -f "$(USMAP)" ]; then \
		echo "ERROR: no .usmap found at '$(USMAP)'; set USMAP=/path/to/TAT-*.usmap (worktrees lack tools/ue4ss/output)" >&2; \
		exit 2; \
	fi
	$(EX) json --overwrite --usmap '$(USMAP)' --fail-on-error --filter 'Destructibles/'

extract-json: json

# First run needs network: the extractor fetches the pinned OodleUE release
# zip, verifies its SHA-256 before unpacking, and atomic-renames the verified
# liboodle-data-shared.so into the extractor build directory the first time
# `extract` mounts a pak. The library is not vendored (it is Epic's
# redistributable), so an offline or fresh CI host must pre-seed the pinned
# file (see tools/tat-extract/oodle_pins.json); a wrong-byte file fails closed
# before any NativeLibrary.Load. The resolved library name/bytes/sha256 and
# the host runtime are written to extracted/extract_report.json on every run,
# and `make audit` requires that report to carry the pinned hash.
extract: build-extractor cubemaps
	$(EX) list
	$(EX) raw
	# CR457 USMAP pass-through: every decoding stage receives the resolved
	# --usmap explicitly. Program.cs fail-closes (exit 2) when a decoding
	# command has no mapping, and Opts.Parse does not read Make's USMAP --
	# so `make extract USMAP=/custom` previously handed the mapping only
	# to cubemaps/audio and stopped at `tables`.
	$(EX) tables --usmap '$(USMAP)' --fail-on-error
	$(EX) levels --usmap '$(USMAP)' --fail-on-error
	# N-P0: decoded ARecastNavMesh tiles for the three navmesh maps only. The
	# generated runtime asset is produced by tools/parse_nav.py in `normalize`.
	# `$$` before the closing quote keeps that quote out of make's variable
	# expansion (a single dollar plus quote is a one-character variable
	# reference and leaves the shell with an unmatched quote).
	$(EX) nav --overwrite --usmap '$(USMAP)' --filter 'Maps/(Guildhall|OldManor|FTUE)/.*\.umap$$' --fail-on-error
	# meshes writes *.materials.json sidecars; materials consumes them to queue
	# authored materials whose names don't start MI_/M_ (CobwebFogy, T_*).
	# --overwrite keeps a changed material filter effective on an existing tree.
	$(EX) meshes --usmap '$(USMAP)' --fail-on-error
	$(EX) materials --overwrite --usmap '$(USMAP)' --fail-on-error
	@if [ ! -f "$(USMAP)" ]; then \
		echo "ERROR: no .usmap found at '$(USMAP)'; the audio pass cannot decode unversioned WwiseAudio packages. Set USMAP=/path/to/TAT-*.usmap (worktrees lack tools/ue4ss/output)" >&2; \
		exit 2; \
	fi
	$(EX) audio --overwrite --usmap '$(USMAP)' --fail-on-error
	$(EX) textures --usmap '$(USMAP)' --fail-on-error
	$(EX) anims --usmap '$(USMAP)' --fail-on-error
	# A1-L6-03: census stage in extract (was absent — stale census.json
	# passed floors while fresh drops went unseen; --fail-on-error makes a
	# missing AssetRegistry / reflection failure exit non-zero).
	$(EX) census --fail-on-error

# 3A.4/IBL: the three authored sky cubes are PF_FloatRGBA (~1.5e-3 linear
# radiance). `--usmap` is REQUIRED and must be resolved here, not inherited from
# the extractor's cwd guess (`Opts.FindUsmap` looks in `tools/ue4ss/output`,
# which a worktree does not have): Cubemap_GroundFloor_01 is an unversioned
# package, so without the mapping all three cubes fail to load, `--overwrite`
# never reaches its delete step and the previous 8-bit `face_*.png` files stay
# on disk. Measured before this guard: `cubemaps ok=0 fail=3` and exit 0, i.e.
# `make extract` "succeeded" with the quantized cube. `--fail-on-error` makes a
# failed face encode non-zero; the post-check refuses any tree that is not six
# complete linear HDR faces (tools/check_cubemap_export.py).
cubemaps: build-extractor
	@if [ ! -f "$(USMAP)" ]; then \
		echo "ERROR: no .usmap found at '$(USMAP)'; the cubemaps pass cannot map Cubemap_GroundFloor_01 and would leave the old 8-bit faces. Set USMAP=/path/to/TAT-*.usmap (worktrees lack tools/ue4ss/output)" >&2; \
		exit 2; \
	fi
	$(EX) cubemaps --overwrite --usmap '$(USMAP)' --fail-on-error
	python3 tools/check_cubemap_export.py --root '$(CUBEMAP_ROOT)'

anims: build-extractor
	$(EX) anims --usmap '$(USMAP)'
	/usr/bin/blender --background --python tools/usd_to_gltf.py -- extracted/anims/usd game/assets/ue/Anims --manifest game/data/generated/anims_manifest.json

# Every NORMALIZERS-listed generated-data producer. `normalize` fails if any is missing or errors,
# so a silently dropped parser cannot pass the gate. parse_anim_meta consumes
# the raw AnimSequence/AnimMontage dumps written by `make extract`/`make anims`;
# it runs last so a failed earlier producer cannot leave stale metadata.
# A1-L1-03: parse_materials runs FIRST — parse_tables reads its
# mesh_materials.json/materials.json (GLB slot remaps + content overrides,
# parse_tables.py build_ue_to_glb_slot_map / extract_levels). Running tables
# first shipped levels built against the PREVIOUS run's slot maps on a fresh
# tree. parse_curves stays after parse_tables (shared tables/ tree ownership,
# manifest_audit coupling note).
NORMALIZERS := parse_materials parse_tables parse_curves parse_gameplay \
               parse_locres parse_quests parse_contracts parse_settings parse_clues \
               parse_devices parse_containers parse_interactables parse_loot \
               parse_spawners parse_vfx parse_niagara_overrides parse_niagara_events parse_cloth_simulation parse_unlocks parse_hearing \
               parse_state_tree parse_weather parse_cubemap parse_project_ini parse_input \
               parse_umg parse_ping_system parse_ui_colors parse_post_match_tips \
               parse_nav parse_collision parse_wwise extract_audio convert_wwise \
               parse_audio_control convert_videos parse_anim_meta \
               parse_stealthball_array parse_ai_graphs parse_gas parse_guard_combat \
               parse_class_assets

normalize:
	@if [ -L game/data/generated ]; then \
		echo "ERROR: refusing 'make normalize' in a worktree where game/data/generated is a symlink (-> $$(readlink game/data/generated))" >&2; \
		echo "  Producers would mutate the MAIN checkout's generated data. Regenerate only at merged HEAD," >&2; \
		echo "  or recreate this worktree with tools/setup_worktree.sh --private-data (copies game/data/generated)." >&2; \
		exit 1; \
	fi
	@for t in $(NORMALIZERS); do \
		if [ ! -f tools/$$t.py ]; then echo "ERROR: missing tools/$$t.py" >&2; exit 1; fi; \
		echo "== $$t"; \
		python3 tools/$$t.py || exit 1; \
	done

audio-tools:
	bash tools/fetch_vgmstream.sh

# The texture cap is derived from the extracted `.import` sidecars, so a stale
# cap must fail the content gate (see the check target below).
# check-logic validates the W5E payloads (unlocks/hearing/perception/StateTrees)
# with expectations kept outside the producers; check-consumers fails when a
# generated file has no game/src reader and no allowlisted reason; string-audit
# and check-greps are the W10-A fail-closed UI-string and literal-formula gates.
# Fail-closed provenance: `--require-usmap` makes the audit refuse a checkout
# with no `.usmap` under tools/ue4ss/output (a worktree must symlink it; see the
# worktree note at the top of this file) instead of silently unpinning the
# property-name mapping. CI must keep this flag on every audit invocation (#45);
# dropping it turns an unpinned mapping into a green gate.
# BETA-03: generated-data schema drift must fail closed. `check-schemas` runs
# the four dedicated verifiers plus the central schema manifest; a wrong schema
# fails even when the baseline hash was coordinately refreshed.
audit: content-overrides texture-cap-check check-logic check-consumers check-schemas string-audit check-greps check-census check-parser-coverage
	python3 tools/manifest_audit.py --min-coverage 0.99 --min-exact-coverage 0.99 --require-usmap

# #445: the PORT COPY table must stay in sync with the inline literals, so a new
# untranslated string cannot slip in unnoticed.
port-copy-check:
	python3 tools/test_build_port_copy_table.py
	python3 tools/build_port_copy_table.py --check

# Fail-closed validator for the logic-data payloads (was wired to no target).
check-logic:
	python3 tools/check_logic_data.py

# Every normalised output needs a reader or an allowlisted reason.
check-consumers:
	python3 tools/check_consumers.py

# BETA-03: schema verifiers are wired into the audit gate. Each dedicated
# checker fails closed on a wrong schema, and the central manifest rejects
# missing/unknown schemas, so a coordinated output+baseline refresh cannot bless
# bad data.
check-schemas:
	python3 tools/parse_audio_control.py --check
	python3 tools/parse_wwise.py --check
	python3 tools/check_devices_runtime.py
	python3 tools/check_anim_meta.py
	python3 tools/check_generated_schemas.py

# W10-A: the UI string audit becomes a gate. Floors are the measured W10-A
# baseline (306 visible rows routed, 195 with an authored counterpart, 111
# invented); raise them, never lower them. P5-UI raises only the invented
# ceiling to 112: the contract list's standalone hub map label "Thieves' Den"
# has no authored map-name row (authored rows only carry "Quit to Thieves Den" /
# "Return to Thief's Den" / "Learn About the Thieves' Den"), and it is the
# correct reference copy. Documented at contract_table_ui.gd:362.
string-audit:
	python3 build/qa/w9/p3_string_audit.py --min-routed 306 --min-authored 195 --max-invented 112

# W10-A: no live port-invented formula in code and no invented post-match
# rating label in a UI string literal (comments documenting the removals are
# legal; a live occurrence is not).
check-greps:
	python3 tools/check_literal_greps.py

# Boot a real free-play mission headless and fail on any SCRIPT/SHADER ERROR.
# The unit suites and E2E cannot see this class: the 2026-11-25 footstep
# occlusion bug threw on every step while E2E still reported 278/278.
runtime-smoke:
	build/qa/runtime_smoke.sh 90

# W6T graybox P0/3rd-floor gate: validates the tracked override table against
# the applied .tatlevel.json output (counts, overlap, coverage regions,
# graybox-only, authored materials). `--table-only` needs no private data.
content-overrides:
	python3 tools/check_content_overrides.py

# Non-Sonar GDScript ratchet: the hosted part validates the tracked baseline,
# the content table and Python sources. The Godot gates themselves need the
# private extract and run locally (see docs/reports/w6t-graybox-sonar.md).
# Fail-closed AssetRegistry package coverage check (RE-W2-A). Disk-backed;
# census.json is validated when present.
check-census:
	python3 tools/check_census.py

check-parser-coverage:
	python3 tools/check_parser_coverage.py

gate-ratchet:
	python3 -m py_compile tools/*.py
	python3 tools/check_content_overrides.py --table-only
	python3 tools/check_gate_ratchet.py --require-logs

# Explicit first run: writes tools/audit_baseline.json after every gate passes.
# BETA-09: a bootstrap names its independent approver and appends a genesis
# attestation entry; the commit itself still needs independent review.
# BETA-SEC: APPROVED_BY is interpolated into shell double quotes after Make
# expansion, so `"`, backtick, `$` and `\` would break out and execute.
# Reject them here at Make level (no shell involved); manifest_audit.py
# re-validates the value against its allowlist before recording it. $(value
# ...) is required: a plain $(APPROVED_BY) reference would recursively expand
# a hostile $(shell ...) payload while the guard itself is evaluated.
ifneq (,$(findstring ",$(value APPROVED_BY)))
$(error APPROVED_BY must not contain '"')
endif
ifneq (,$(findstring `,$(value APPROVED_BY)))
$(error APPROVED_BY must not contain backtick)
endif
ifneq (,$(findstring $$,$(value APPROVED_BY)))
$(error APPROVED_BY must not contain '$')
endif
ifneq (,$(findstring \,$(value APPROVED_BY)))
$(error APPROVED_BY must not contain backslash)
endif
# REASON reaches the same shell double quotes ($(REASON) is only checked for
# emptiness below), so it gets the identical metacharacter guard. Free-text
# reasons keep working: spaces, parens, commas and slashes are unaffected.
ifneq (,$(findstring ",$(value REASON)))
$(error REASON must not contain '"')
endif
ifneq (,$(findstring `,$(value REASON)))
$(error REASON must not contain backtick)
endif
ifneq (,$(findstring $$,$(value REASON)))
$(error REASON must not contain '$')
endif
ifneq (,$(findstring \,$(value REASON)))
$(error REASON must not contain backslash)
endif
audit-bootstrap:
	@if [ -z "$(APPROVED_BY)" ]; then \
		echo "ERROR: audit-bootstrap needs APPROVED_BY='reviewer:name'" >&2; \
		exit 1; \
	fi
	$(MAKE) check-schemas
	python3 tools/manifest_audit.py --min-coverage 0.99 --min-exact-coverage 0.99 --bootstrap-stamps --approved-by "$(APPROVED_BY)" --require-usmap

# Escape hatch after intentionally changing a producer and regenerating its
# outputs (make normalize / make anims). Missing/decreased outputs still fail,
# and REASON is mandatory: the baseline records why the drift was accepted.
# BETA-03: schema verifiers run before any refresh can bless new output.
# BETA-09: APPROVED_BY is mandatory and the refresh appends an attestation
# entry; the commit itself still needs independent review (branch ruleset).
audit-refresh-stamps:
	@if [ -L game/data/generated ]; then \
		echo "ERROR: refusing 'make audit-refresh-stamps' where game/data/generated is a symlink (-> $$(readlink game/data/generated))" >&2; \
		echo "  Stamps must be refreshed against real (non-symlinked) generated data at merged HEAD." >&2; \
		exit 1; \
	fi
	@if [ -z "$(REASON)" ]; then \
		echo "ERROR: audit-refresh-stamps needs REASON='why this drift is accepted'" >&2; \
		echo "  e.g. make audit-refresh-stamps REASON='parse_curves added; regenerated after make normalize'" >&2; \
		exit 1; \
	fi
	@if [ -z "$(APPROVED_BY)" ]; then \
		echo "ERROR: audit-refresh-stamps needs APPROVED_BY='reviewer:name'" >&2; \
		echo "  the attestation log must name the independent reviewer (BETA-09)" >&2; \
		exit 1; \
	fi
	$(MAKE) check-schemas
	python3 tools/manifest_audit.py --min-coverage 0.99 --min-exact-coverage 0.99 --refresh-stamps --refresh-reason "$(REASON)" --approved-by "$(APPROVED_BY)" --require-usmap

# Producer + audit unit tests (stdlib only, no Godot, no GPU). Every tools/test_*.py
# is run so a new suite is picked up automatically.
test-producers:
	@for t in tools/test_*.py; do echo "== $$t"; python3 "$$t" || exit 1; done

# Separate Godot import gate; extraction-only trees do not need it.
audit-imports:
	python3 tools/manifest_audit.py --min-coverage 0.99 --min-exact-coverage 0.99 --require-imports

# #443: gate/test runs use an isolated Godot user directory so no suite can read
# or write the developer's real save (~/.local/share/godot/app_userdata/...).
# `make run` deliberately keeps the real profile.
GODOT_TEST_PROFILE ?= $(CURDIR)/build/gate-profile

test:
	mkdir -p "$(GODOT_TEST_PROFILE)"
	XDG_DATA_HOME="$(GODOT_TEST_PROFILE)" $(GODOT) --headless --path game --script res://tests/run_tests.gd

# Lead-08 parallel gate harness: shard-parallel replacement for the serial
# `build/qa/run_final_gates.sh` wall-clock (python + headless Godot fanned
# across cores, GPU captures serialized under the flock, runtime smoke with
# TAT2_TELEMETRY_LOG). Legacy `check-fast`/`gate-ratchet`/`run_final_gates.sh`
# stay canonical for the milestone; this is the fast iteration loop.
#   make gates-parallel                       # full set
#   make gates-parallel JOBS=8 ONLY=m2,compile
gates-parallel:
	build/qa/run_gates_parallel.sh $(if $(JOBS),--jobs=$(JOBS),) $(if $(ONLY),--only=$(ONLY),)

check-fast:
	$(GODOT) --headless --path game --script "$(CURDIR)/tools/check_scripts_compile.gd"
	$(GODOT) --headless --path game --script "$(CURDIR)/build/qa/check_export_presets.gd"
	$(GODOT) --headless --path game --script "$(CURDIR)/build/qa/check_export_presets.gd" -- --selftest
	$(MAKE) test
	$(MAKE) audit
	$(MAKE) port-copy-check

run:
	$(GODOT) --path game

# --- World review (editor-openable baked scenes + in-game free camera) ------
MAP ?= guildhall
OUT ?= res://scenes/review/$(MAP)

# Bake one binary scene per sublevel through the real LevelLoader and write
# world.scn + review.tscn + review_manifest.json. Output is gitignored.
bake-review:
	$(GODOT) --headless --path game --script $(CURDIR)/tools/bake_review_map.gd -- --map=$(MAP) --out=$(OUT)

# Core-min single-call bake: POI + 3rd floor + Gameplay + Lighting in one
# load_sublevels_async() call with a 160-light budget. Writes <map>_core.scn +
# review_core.tscn + review_manifest.json under res://scenes/review/<map>_core.
# This is the scene a low-memory desktop can open; the full assembly is not.
bake-review-core:
	$(GODOT) --headless --path game --script $(CURDIR)/tools/bake_review_map.gd -- --map=$(MAP) --mode=single --sublevels=core --out=res://scenes/review/$(MAP)_core

# In-game free-camera review of the same static world (no mission/player).
review:
	$(GODOT) --path game res://scenes/review_mode.tscn -- --map=$(MAP)

# Offscreen six-bookmark capture sweep (writes build/qa/review/<map>/*.png).
review-capture:
	$(GODOT) --path game --resolution 1280x720 res://scenes/review_mode.tscn -- --map=$(MAP) --capture-dir=$(CURDIR)/build/qa/review/$(MAP) --capture-quit

# Editor with the TAT-2 Review dock (Project > Plugins if it is not visible).
editor:
	$(GODOT) --editor --path game

# Desktop texture pre-bake: writes the 1024 px long-edge cap + mipmaps into the
# loader-managed PNG .import sidecars, deletes their .ctex/.md5 dest files, then
# reimports. Preview with `python3 tools/prebake_texture_cap.py --dry-run`.
# Required again after any clean extraction (which wipes extracted/).
desktop-texture-cap:
	python3 tools/prebake_texture_cap.py --cap 1024
	tools/reimport_assets.sh

# Read-only cap gate (part of `make audit`): fails when an over-cap loader
# texture lacks process/size_limit<=1024 + mipmaps, with the fix command.
# The alpha-critical storefront decal is exempt by design.
texture-cap-check:
	python3 tools/prebake_texture_cap.py --check --cap 1024

# --- Linux x86_64 export (Tier-1 gate) ----------------------------------------
# Requires the 4.7.2 Linux export templates (linux_debug.x86_64 /
# linux_release.x86_64) in the flatpak template dir; see game/export_presets.cfg.
# Output lands under gitignored build/.
#
# W7G provenance: after a successful export, write build/tat2-linux-x86_64
# .stamp.json with HEAD (short + full), the UTC build time, the Godot version,
# a tracked-tree dirty flag and the SHA-256 + size of the binary and PCK. The
# perf wrapper refuses to measure an export whose stamp is missing, stale or
# does not match the artifacts, and marks a dirty build non-publishable.
LINUX_OUT ?= $(CURDIR)/build/tat2-linux-x86_64
linux-build:
	@mkdir -p $(CURDIR)/build
	@test -f $(CURDIR)/game/data/generated/vfx/niagara_overrides.json || (echo "ERROR: game/data/generated/vfx/niagara_overrides.json missing; run make normalize first (clean checkouts have no generated data)" >&2; exit 1)
	$(GODOT) --headless --path game --export-release "Linux" $(LINUX_OUT)
	bash $(CURDIR)/build/qa/export_stamp.sh write --root $(CURDIR) --binary $(LINUX_OUT) --preset Linux

# Re-check the stamp without exporting (exit 0 ok, 3 stale, 4 mismatch, 5 missing).
linux-stamp-verify:
	bash $(CURDIR)/build/qa/export_stamp.sh verify --root $(CURDIR) --binary $(LINUX_OUT)

linux-run:
	$(LINUX_OUT)

# --- Android (internal sideload build) --------------------------------------
# Generates build/mobile_game/ (gitignored) with ETC2 textures, Mobile renderer
# and landscape orientation, then exports a signed APK.
android-prepare:
	python3 tools/prepare_mobile_project.py --texture-cap $(TEXTURE_CAP) --abi $(MOBILE_ABI) --autostart-contract $(QA_CONTRACT) --renderer mobile

android-debug:
	$(MAKE) android-prepare MOBILE_ABI=both
	$(GODOT) --headless --path build/mobile_game --export-debug "Android" $(CURDIR)/build/tat2-mobile-debug.apk

# Emulator-only build: the Android emulator cannot present Vulkan surfaces, so
# QA builds for it use the Compatibility (GLES) renderer.
android-debug-gl:
	python3 tools/prepare_mobile_project.py --texture-cap $(TEXTURE_CAP) --abi both --autostart-contract $(QA_CONTRACT) --renderer gl_compatibility
	$(GODOT) --headless --path build/mobile_game --export-debug "Android" $(CURDIR)/build/tat2-mobile-gl-debug.apk

android-release:
	$(MAKE) android-prepare
	. $(KEYSTORE_PROPS) && \
	GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$$storeFile" \
	GODOT_ANDROID_KEYSTORE_RELEASE_USER="$$keyAlias" \
	GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$$storePassword" \
	$(GODOT) --headless --path build/mobile_game --export-release "Android" $(CURDIR)/build/tat2-mobile-release.apk
