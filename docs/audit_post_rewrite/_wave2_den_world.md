# Wave-2 adversarial verification — Den (03) + World (04)

**Verifier:** fresh Depth-1, zero-trust (Wave-1 reports treated as claims only).
**Mode:** read-only — no game edits, no Godot/make/CI runs. Sole write target this file.
**Baseline:** HEAD `18d721b8980323ad43e1b08b1787477c43adef46`, branch `rewrite`.
**Worktree state at compile time:** 50 files staged (incl. `A docs/REWRITE_SUMMARY.md`),
29 files unstaged, untracked probes present. HEAD ≠ staged ≠ unstaged throughout below;
every verdict distinguishes them.
**Depth-2 leaves:** 3 dispatched in parallel (03 Den / 04 World / REWRITE_SUMMARY
#449/#450/#456). **All three RETURNED and incorporated** (§§1-7); leaf-unique cites
spot-checked by lead before adoption (shader WALL/atmosphere/menu/collider lines re-read).
Any Godot-runtime consequence claimed from static preload/wiring evidence is marked
as inference, not observed.

Verdict vocabulary: `CONFIRMED` / `REFUTED` / `PARTIAL` / `UNVERIFIED` / `PENDING-LEAF`.

---

## 1. 03 F-07 (P0) — HEAD preloads deleted `lockable_door.gd` — **CONFIRMED, and Wave-1 understated it**

Wave-1 (`docs/audit_post_rewrite/03_den_hub.md:19`) cited one file. Live `git grep` at HEAD
shows **three shipped-code broken preloads, plus test-suite loads** (leaf-confirmed,
lead spot-checked):

| File:line (HEAD) | HEAD text | Deleted target |
|---|---|---|
| `game/src/missions/mission_controller.gd:24` | `const DoorScript := preload("res://src/interact/lockable_door.gd")` | deleted in HEAD commit |
| `game/src/interact/loot_container.gd:26` | `const LockableDoorScript := preload("res://src/interact/lockable_door.gd")` | deleted in HEAD commit |
| `game/src/interact/swinging_door.gd:25` | `const LockableDoorScript := preload("res://src/interact/lockable_door.gd")` | deleted in HEAD commit |
| tests (runtime loads, not preloads) | `run_tests.gd:207,4044` `load(...)`; `test_t10_gameplay.gd:22` preload; script-path consts in `test_batch2_b1_vault_goo_keys.gd:36`, `test_interact_devices_wave4.gd:17`, `test_jam_damage.gd:30`; e2e helper loads `e2e_tier1_features.gd:1801`, `e2e_tier2_boundaries.gd:935,1282`, `e2e_tier3_pairwise.gd:372` | same deleted file |

Evidence chain (independently run):
- `git show --stat 18d721b8` (HEAD itself): `game/src/interact/lockable_door.gd | 368 ---`,
  `lockpick_table.gd | 103 +++`. The deleting commit is HEAD — the breakage is not an
  ancestor artifact.
- `git ls-tree -r HEAD | grep -i lockable` → empty (exit 1). `git ls-files | grep -i lockable`
  → only `lockpick_table.gd(.uid)`.
- Replacement statics exist: `lockpick_table.gd:1 class_name LockpickTable`,
  `:46 static func table_max_lock_level()` (same function existed in deleted file at
  `HEAD^:lockable_door.gd:50`). The live consumer at `mission_controller.gd:6022`
  (`DoorScript.table_max_lock_level()`) is satisfiable by the replacement.
- **Staged fix (uncommitted):** `git diff --cached` repoints all three shipped preloads to
  `lockpick_table.gd` with comment `# W4: statics extracted; door class deleted`.
  Worktree grep for `lockable_door` in `game/src/**/*.gd` then matches only comments
  (`lockpick_table.gd:4`, `swinging_door.gd:36,498`), no preload. Whether the staged
  tree also repoints the test loads above: **PENDING-LEAF** (leaf verified shipped
  files only).

Verdict split:
- HEAD: **CONFIRMED broken** (static evidence). Runtime parse-failure on these paths is
  engine-semantics inference — **not run** (read-only brief), so the *observed* crash is
  `UNVERIFIED`, the *missing-file preload at HEAD* is `CONFIRMED`.
- Worktree (staged): **CONFIRMED fixed** for all three sites.
- Flag on Wave-1: F-07 scope wrong by understatement (1 of 3 files). Contrast
  `09_rewrite_diffs_tech_debt.md:57` C10, which correctly names all three — the two
  Wave-1 docs disagree with each other; 09 is right, 03 F-07 is incomplete.
- `docs/REWRITE_SUMMARY.md` itself is staged-new (`A`), absent at HEAD: summary Den
  claims describe the staged tree, not committed HEAD. See §4.

## 2. 03 F-01 — gramophone stale prompt — **CONFIRMED (mechanism)**

Whole file read (`den_gramophone_area.gd`, 27 lines):

- `playing` is written in exactly one place: `:26 playing = bool(am.call("toggle_gramophone"))`
  inside `interact()`. `get_interact_prompt()` `:14-16` renders purely from cached `playing`.
- No `_process`, no polling anywhere in the file. `AudioManager.is_gramophone_playing()`
  (`audio_manager.gd:2778`, requires `_gramophone_player.playing`) exists and is truthful —
  the Area never calls it.
- Auto-off path that desyncs it: `audio_manager.gd:1118-1123` ticks `_gramophone_auto_off_s`
  (armed `30.0` in `start_gramophone()`) and calls `stop_gramophone()` `:2751`, which stops,
  nulls and frees the player with **no callback/signal to the Area**.
- Consequence sequence: play → 30 s → silent, prompt still "Turn Off" → next press:
  `toggle_gramophone()` `:2785` sees not-playing, *starts* playback, Area sets
  `playing=true` (unchanged) — first press after auto-off does the opposite of what the
  prompt promised. Header claim `:4-9` ("prompt stays truthful") is true only for the
  no-AudioManager branch it describes; it does not cover auto-off.

Wave-1 line-ref nit: 03 F-01 cites `audio_manager.gd:2735-2747` for the toggle path;
actual `toggle_gramophone` is `:2785`, `start_gramophone` `:2722`, `stop_gramophone` `:2751`
(grep-verified). Substance unaffected. Severity P1 is Wave-1's judgement; mechanism
itself is confirmed. Sub-claim "disc spin / playlist absent": leaf-grepped
`_gramophone_disc_spin` absent at HEAD and summary honestly states unimplemented —
absence **CONFIRMED-by-leaf-grep** (lead did not re-grep); authored playlist order
vs UE: **UNVERIFIED** (no dump read).

## 3. 03 F-04 — candelabra shared-system toggle — **CONFIRMED for flames; spot is per-fixture (Wave-1 framing PARTIAL)**

Whole file read (`den_candelabra_area.gd`, 90 lines):

- Flame swap is by **system name**: constants `:3-4` `NS_Candelabras_Flame` /
  `NS_Candelabras_Flame_Out`; `_apply_lit_state()` `:89-90` calls
  `VfxManager.set_niagara_system_active(<name>, …)` — no fixture/instance argument.
  Header `:17-22` admits this verbatim ("toggling one affects both fixtures' flame nodes").
- But the **spot is per-fixture**: `_bind_authored_spot()` `:60-75` binds nearest
  `SpotLight3D` within 0.6 m of `global_position + 1.313 Y`; `:79-82` flips only that
  spot's `visible`/`light_energy`.
- Systematic-name culler internals — **leaf-verified**: `vfx_manager.gd:550-554`
  `set_niagara_system_active(system, on)` forwards to the level culler;
  `level_niagara_culler.gd:62-79 set_system_active` flips **all** chunks whose
  system name matches (returns changed-count, which the candelabra discards).
  Hub spawns 2 Areas from one script (`thieves_den_hub.gd` C_0/C_1 fixtures).
  So one toggle flips flames map-wide for that system while spots stay
  independent — spot/flame states can diverge. UE per-instance side: **UNVERIFIED**
  by both passes (no dump read); port mechanism confirmed regardless.
- **"Counted" REFUTED** (Wave-1 F-04 wording): "counted" appears only in comments
  (`den_candelabra_area.gd` header); the toggle path discards the culler's
  changed-count return and hub stats count fixtures spawned, never toggles.
  Documented ✓, counted ✗. Wave-1's HEAD line-range `:78-90` matches WT, not HEAD
  (`:72-84`) — cosmetic drift only.
- REWRITE_SUMMARY Den bullet honestly labels this "documented shared-system seam"
  (§4) — no summary falsehood here. Wave-1 F-04 correct on flames; any reading that
  the whole toggle (spot included) is shared is **REFUTED** by `:60-82`.

---

## 4. 04 World claims

### 4a. `VOLUMETRIC_FOG_SKY_AFFECT_FLOOR 0.15` vs "0 everywhere" — **PARTIAL (both sides need the nuance)**

- `weather_profile.gd:102 const VOLUMETRIC_FOG_SKY_AFFECT_FLOOR := 0.15`, applied
  `:1134 env.volumetric_fog_sky_affect = 0.0 if is_indoor_den else VOLUMETRIC_FOG_SKY_AFFECT_FLOOR`
  — i.e. 0.15 on every outdoor preset, 0.0 only for Den. Header `:100-102` admits
  invention ("A small floor keeps the aerial glow…"), no UE dump value cited in the
  vicinity. Sibling `FOG_SKY_AFFECT_FLOOR := 0.0` at `:98`, applied `:1103`.
- `docs/REWRITE_SUMMARY.md:71` says literally ``fog_sky_affect = 0.0` everywhere`.
  As a statement about the named property in the **mission** env this is true
  (`:1103` unconditionally assigns the 0.0 floor). It becomes misleading only when
  read as covering `volumetric_fog_sky_affect`, which the summary never names.
- **Flag on Wave-1:** 04 F1 is right that the volumetric exception exists and is not
  named in the summary; it overstates if read as "summary sentence is false" — the
  sentence is true for its named property. The genuinely false-for-"everywhere"
  instance is the **menu** env's `fog_sky_affect = 0.5` (§4d), which Wave-1 covers
  separately as F6. UE5 volumetric-sky-affect ground truth: **UNVERIFIED** (no dump
  consulted this pass).

### 4b. `_apply_fallback_environment` second owner (`mission_controller ~1083`) — **CONFIRMED as second writer; Wave-1 "bypasses everything" PARTIAL**

- Definition `mission_controller.gd:1083-1096`: `ambient_light_energy = 0.38`
  (`:1090`-area), `fog_density = 0.008`, `glow_intensity = 0.65` `:1094`,
  `glow_bloom = 0.22` `:1095`, hand colors, ACES. Comment: "Previous hand-tuned night
  look. Used as the base under real weather data and as the full fallback when a map
  has no weather preset." No `PORT_DECISION` label in the function.
- Call site `:417` inside `_setup_environment()`, **before**
  `WeatherProfile.apply_environment(e, moon, wpreset)` + `WeatherVisuals.apply_sky(...)`
  (same function, immediately following). So on preset-mapped maps, weather overwrites
  the fields it defines; the fallback survives only for undefined fields — and fully
  survives on any no-preset map, silently, with no counter/log at the call site
  (`fallback_used` grep: no such symbol in mission_controller/weather).
- Identical at HEAD and worktree (worktree diff to this file is only the `:24` repoint).
- **Flag on Wave-1:** F3's "bypasses every W2 single-owner fix" is overstated for
  preset maps given overwrite order; correct for no-preset maps and undefined fields.

### 4c. `collider_budget_ok` "decorative caps" (`level_loader ~6131`) — **PARTIAL: caps enforced at creation (Wave-1 F10 REFUTED there); predicate + mission gate log-only (CONFIRMED)**

- `level_loader.gd:339 MAX_TOTAL_SHAPES = 32_000`, `:355 MAX_BUILDING_SHAPES = 31_400`,
  `:361 MAX_CURB_SHAPES = 600` (FTUE raised caps `:359-360`).
- **Creation-time enforcement exists** (lead re-read `level_loader.gd:5917-5947`):
  `_add_collider` computes `part_cap` (600 curb / `building_cap` from ctx, default
  31,400) and on `total >= total_cap or part_count >= part_cap` increments
  `collision_dropped` + partition counter, `push_warning`s with census, and
  **`return`s before creating any body/shape**. So Wave-1 F10's headline
  ("partition caps unenforced" / "over-partition build passes") is **REFUTED for the
  loader path** — that state is reachable only via a hand-crafted stats dict fed
  directly to the predicate, not via a real build (overflow always increments
  `collision_dropped`, which then fails the predicate).
- `check_collider_budget` `level_loader.gd:6131`: true-condition is exactly
  `if dropped <= 0 and total <= total_cap: return true` — `building_cap`/`curb` appear
  only inside the `push_error` census string. As a *predicate over arbitrary dicts*
  Wave-1's narrow observation holds; as a shipped-build gate it is moot given
  creation enforcement (leaf: true-condition `dropped<=0 && total<=total_cap` `:6136`,
  caps only in error string `:6146,6152`; function logs, never drops).
- Computed `:8248 result["collider_budget_ok"] = check_collider_budget(result)`.
- Shipped consumer `mission_controller.gd:1281`: `push_error(...)` only; its own comment
  `:1277-1280` admits "the run continues (dropping colliders is the loader's fail-soft
  behaviour)". REWRITE_SUMMARY `:80-81` "now gates in `mission_controller`" — **PARTIAL**:
  consumed on the shipped path, but log-loud, not a gate. No collider key found by grep
  in `tools/gate_ratchet.json` / `build/qa/run_final_gates.sh` (absence claim limited to
  those greps). Wave-1 F10+F11 correct in substance.

### 4d. Menu env lift (`main_menu`, brief said 463-503) — **CONFIRMED; brief's line range imprecise**

- Env block spans ~`:458-512` (Wave-1 F6 range is the accurate one; brief's 463-503
  truncates both ends). Grep-confirmed anchors: `main_menu.gd:467 e.glow_intensity = 1.2`,
  `:468 e.glow_bloom = 0.18`.
- Within the block: hand-built `Environment` (BG_COLOR, ambient 0.45, ACES, glow
  1.2/0.18/threshold 1.8/scale 3.0/levels 0-4) **then**, if preset present:
  `WeatherVisuals.apply_sky(...)` followed by stomps — `ambient_light_sky_contribution = 0.35`,
  `background_energy_multiplier = 1.8` (comment cites KF01 0.07-0.15 target "lift once here"),
  `fog_enabled`, magenta `fog_light_color`, `fog_density = 0.0015`, **`fog_sky_affect = 0.5`**,
  `fog_aerial_perspective = 0.4`; desktop block adds volumetric/SSR/SSIL hand values.
  This is the only non-zero `fog_sky_affect` writer found — the literal exception to
  summary §4a. Env is `_menu_cam`-only (menu `:512` assignment; lane E F6), never the
  mission env — mission impact nil, Wave-1 F6 correct as scoped.
- **HEAD vs worktree: identical env block.** Unstaged `main_menu.gd` diff (+22/-4) touches
  only preload-overlay plumbing (`:229`, `:884-901`, `:944`); quoted `git diff` shows no
  env lines. So the lift is a HEAD defect, not a worktree regression.
- Sub-claim "stale '25× night lift' comment; no such term remains in tat_sky": comment
  text exists in block (`main_menu.gd` ~`:478` per Wave-1); shader absence of a 25×
  term was **not** verified this pass (shader read only for the sky branch) —
  **UNVERIFIED**, core F6 verdict unaffected.

### 4e. BLOOM dual-owner — **CONFIRMED multi-written on live env (scale unified); order leaf-verified**

Writers of `glow_*` on the gameplay `Environment` (grep-verified; write order
leaf-traced, lead spot-checked anchor lines):
1. `mission_controller.gd:417` → fallback base glow 0.65/0.22 (`:1094-1095`).
2. `mission_controller.gd:429 WeatherProfile.apply_environment` — authored
   `bloom_intensity × BLOOM_TO_GLOW (0.02)` (`weather_profile.gd:166,907-911`);
   Den ×0.6 cap / bloom 0.10 / levels 0-1, non-Den 0.015 / 3 levels (`:1307-1321`).
   Early-returns untouched on empty preset (`weather_profile.gd:1054-1055`, lead-verified).
3. `mission_controller.gd:431 MobileProfile.apply_environment` — mobile caps only
   (`mobile_profile.gd:270-271` `minf` — a limiter, not an owner).
4. `_apply_level_post_process` (`mission_controller.gd:1623-1651`, called `:1292`) —
   overwrites `glow_intensity = clampf(BloomIntensity * WeatherProfile.BLOOM_TO_GLOW, 0, 0.32 Den / 0.8)`
   (divergent 0.08 scale genuinely fixed — summary claim true here), Den bloom
   0.10 / levels 0-1, plus `adjustment_saturation`.
5. `_setup_thieves_den_env` — **last on Den boots** (callsite `mission_controller.gd:1321`,
   lead-verified; def `:1509-1564`): Den glow 0.45/0.15 (`:1558-1559`), threshold
   0.85/scale 1.25, levels 0-3.
`WeatherVisuals.apply_sky` writes no glow (leaf grep: 0 hits).
Plus non-gameplay preview/stage envs (separate `Environment` objects, not conflicts
on the mission env): `mission_prep_ui.gd:856-857,957-958`,
`tool_preview.gd:55-56`, `wardrobe_ui.gd:966-967`, `main_menu.gd:467-468`.

Wave-1 F5 ("triple-written", summary "single owner" holds only for fog/ambient) is
**CONFIRMED** — counting only mission-env owners it is 4 writes (fallback + profile +
level-PP + Den-env), profile Den tier and level-PP Den tier both dead on Den boots.
REWRITE_SUMMARY's own World bullet (`:57-62`) claims only that level-PP
bloom now uses `BLOOM_TO_GLOW` and atmosphere no longer stomps **fog/ambient** — both
consistent with code seen; the unqualified "single owner" is the issue-map row
(`:277` "#449 … Fixed — single owner"), which is **REFUTED as written** (§5).

---

## 5. REWRITE_SUMMARY cross-check — #449 / #450 / #456 (HEAD vs worktree separately)

Summary text locations: World `#449/#450` at `docs/REWRITE_SUMMARY.md:57-81`, Den `#456`
at `:83-107`, issue-map rows `:277-278` (#449, #450), `:284` (#456).
**The summary file exists only in the staged tree** (`A docs/REWRITE_SUMMARY.md`);
"true at HEAD" below means "the described code state holds at committed HEAD",
not that the document is committed.

| Issue | Summary claim (short) | At committed HEAD | In staged/worktree | Verdict |
|---|---|---|---|---|
| #449 fog/ambient dual writers | "Fixed — single owner" (`:277`); atmosphere provenance-only for fog/ambient, bloom scale unified (`:57-62`) | **CONFIRMED as scoped bullet; REFUTED as issue-map absolute.** Leaf + lead re-read: `_apply_level_atmosphere` (`mission_controller.gd:1572`, provenance prints `:1594,1601` "WeatherProfile owns ambient/fog; single-writer rule", no fog/ambient writes); `BLOOM_TO_GLOW := 0.02` (`weather_profile.gd:166`) used at `:1638-1641`; Guildhall volumetric reduced to pass-on `density = 0.0` (`mission_controller.gd:448`, lead-verified); `FOG_SKY_AFFECT_FLOOR := 0.0` `:98` applied `:1103`; `AMBIENT_ENERGY_MIN/MAX 0.0/1.0` `:120-121`; `MOON_ENERGY_MAX 2.5`; stormy glow-off epsilon. Caveats already in §4: fallback writer (F3), Den-env second ambient writer (F4, not line-verified this pass), bloom multi-write (§4e), volumetric 0.15 (§4a), menu env (§4d) | Identical to HEAD for these files (diff is only the `:24` repoint) | **CONFIRMED-AT-HEAD (bullet) / REFUTED (issue-map "single owner" absolute)** |
| #450 sky 650× lift | "Fixed — authored gradient sampled" (`:278`); deletions listed `:64-70` | **CONFIRMED-AT-HEAD for the deletions, with Wave-1's F8 caveat standing.** Lead re-read: `tat_sky.gdshader:33 sky_radiance_scale = 1.0`; deletion comment `:145-146` (no zenith-floor `max()`, no below-horizon ×0.12 in code); `weather_visuals.gd:370-371` uploads identity 1.0; `:129 SKY_VEIL_AMOUNT := 0.0`, `horizon_haze_strength()` `:318` (leaf: returns 0.0), `haze_amount` uniform default 0.0 (`tat_sky:97`), veil terms guarded >0.001 (inert, F2). **But enabled branch** (`tat_sky:150-161`, lead-verified): `col` from horizon-normalised gradient + zenith `smoothstep(0.55,1.0)` mix — `horizon_falloff` read **only** in disabled fallback (`pow(..., horizon_falloff)`), while `weather_visuals.gd:372-382` uploads falloff *and* sets `sky_gradient_enabled=1.0` whenever channels exist. So "HorizonFalloff consumed" (`REWRITE_SUMMARY:65-66`) is **REFUTED for shipped skies** (Wave-1 F8 correct); curve-as-multiplier semantics remain **UNVERIFIED** vs UE (no M_Sky dump read; F8b stands). Menu 1.8 lift is a separate env (§4d), not this path | Leaf: no diff on `weather_visuals.gd`/`tat_sky.gdshader` claim lines (WT dirties other vfx files); summary itself staged-only | **CONFIRMED deletions at HEAD; "HorizonFalloff consumed" REFUTED; M_Sky curve semantics UNVERIFIED** |
| #456 Den deco/toggles/lamp fill | "Fixed — hub extraction" (`:284`); bullets `:83-107` | **PARTIAL (leaf-verified, lead spot-checked).** Confirmed at HEAD: hub owns pedestals/gramophone/candelabras/wall-light (`thieves_den_hub.gd:46,53-56`; `mission_controller.gd:42` preload, delegate `:3513`); deco anchors exported (`level_loader.gd:4841-4845`, hub spawns at authored roots, EXPANSION 3-cycle labelled `den_decoration_pedestal.gd:13,21,60-69`); desk-lamp dual-path + emissive-shape driven by `lit` (`den_desk_lamp_area.gd:90` captures Shader `hdr_scale`, `:113` emissive `visible = lit` — lead-verified); DenShadeFill/parchment park (`mission_controller.gd:1873,6472-6483`); blue wisp deleted; map-table roster `old_manor|guildhall` only (`:2362`). **Two seams incomplete:** (1) wall-light ShaderMaterial branch never captures source `hdr_scale` (`den_wall_light_area.gd:81-84`, lead-verified) then restores default → "(dual-material lantern pattern)" overclaims parity with desk lamp; (2) gramophone prompt desync (§2). Plus whole-file F-07 caveat: HEAD preloads broken, so "fixed" cannot hold for committed HEAD as a runnable whole | Staged repoints repair F-07 loadability (static); formatting-only candelabra/hub diffs; unstaged pedestal AABB lift is beyond-summary W5 work | **PARTIAL at HEAD (F-07 + wall-light gain + F-01); PARTIAL in WT (wall-light + F-01 remain)** |

Provenance facts (leaf-reported, lead-verified where noted): no commit message references
#449/#450/#456; the seams landed together in `eb4d2b0f` ("Add interactive light fixtures
and pickpocket fairy mechanics", lead-confirmed via `git log`). Summary header
(`REWRITE_SUMMARY.md:3`, lead-verified) claims branch `feat/sprint-wave-3`; actual branch
is `rewrite` — header misstatement. Leaf-flagged tension (outside the three verdicts):
summary `:287` calls #415 foyer beams "untouched" while its World bullet claims foyer
binding fixes — unresolved in summary itself.
**Flag on Wave-1 (04)**: F8 is correct and was understated in my interim §5 — lead
re-read confirms `horizon_falloff` is dead in the enabled branch. Conversely the
summary's deletion list for #450 checks out line-by-line at HEAD; any Wave-1 F8-adjacent
claim that 650× survives in the mission path would be **REFUTED**.

---

## 6. Wave-1 calls flagged wrong / imprecise

1. **03 F-07 understated**: 1 file cited; live HEAD has 3 shipped preloads + test loads (§1). (09 C10 had the shipped three right.)
2. **03 F-01 line refs drifted**: cites `audio_manager.gd:2735-2747`; actual toggle `:2785`, start `:2722`, stop `:2751`. Substance unaffected.
3. **03 F-04 "counted" REFUTED**: seam documented in comments only; changed-count return discarded, nothing counted (§3). Spot-shared reading also refuted.
4. **04 F1 framing**: summary's "`fog_sky_affect = 0.0` everywhere" is literally true
   for the mission env; the defect is the un-named volumetric exception (0.15) and,
   separately, the menu's 0.5 — F1 alone overstates a falsehood (§4a).
5. **04 F3 overstated**: fallback env does not "bypass every W2 fix" on preset maps
   (applied before weather, `:417`; empty-preset early-return `weather_profile.gd:1054-1055`); correct for no-preset/undefined-field survival (§4b).
6. **04 F10 headline REFUTED**: "partition caps unenforced" is false for the loader path — `_add_collider` enforces per-partition caps at creation (`level_loader.gd:5917-5947`, lead-verified). Only the narrow predicate observation and F11's log-only gate survive (§4c).
7. **Line-ref drift**: 03 F-01 audio refs (`:2735-2747` vs actual toggle `:2785`);
   brief's menu range 463-503 vs actual ~458-512 (§4d). Neither changes substance.
8. **03 F-04 scope**: flames shared — confirmed; spot shared — refuted (§3).
9. **REWRITE_SUMMARY itself**: header branch `feat/sprint-wave-3` ≠ actual `rewrite` (`:3`); #415 "untouched" (`:287`) tensions its own foyer bullet. Not Wave-1 errors, but summary defects found by this pass.

## 7. Open / pending (explicit, not implied pass)

- All three Depth-2 leaves returned and incorporated; former `PENDING-LEAF` items
  resolved in §§3-5 (culler keying, sky enabled-branch/F8, atmosphere provenance +
  Den-last order, desk-lamp emissive/dual-path; gramophone disc-spin: leaf-grepped
  absent at HEAD, summary honestly states unimplemented).
- Still open (only item): whether the staged tree repoints the **test-suite**
  `lockable_door.gd` loads listed in §1 (leaf verified shipped files only).
- No Godot/make executed (read-only brief): all runtime consequences are static
  inference; gate numbers in REWRITE_SUMMARY `:10-35` **not verified** by this pass.
- UE5 ground truth (volumetric sky-affect dump value, M_Sky curve semantics):
  **UNVERIFIED** — no dump consulted.

*End of Wave-2 Den/World verification (all leaves incorporated). No game files edited
from this lane; sole write is this file.*
