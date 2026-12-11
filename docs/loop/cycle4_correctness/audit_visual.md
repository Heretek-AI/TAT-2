# Cycle-4 Correctness Audit — Visual / Materials (fleet lead A7)

Read-only audit. No code edits, no Godot/GPU runs. Dump2 preserved.
**HEAD mismatch (BLOCKER B0):** brief said `aee166a0`; live HEAD is `4acab3c2`
(`git rev-parse --short HEAD` this session), dirty tree (16+ modified files
incl. `game_state.gd`, devices/interact, probes — loader/producer clean on
those paths). All cites below are live at `4acab3c2`. Source audits
(`loader_material_audit.md`, `materials_binding_diagnosis.md`) are anchored
at pre-TEXVAL0 `08415d5b`; `aee166a0` landed TEXVAL0+F1 code but **not**
`make normalize` — live `game/data/generated/materials.json` is still the
pre-TEXVAL0 census (A7-02). Line drift ~+10 in landscape cites (A7-23).

Severity roll-up (de-duplicated; F3/F4/F6 appear in two leaves, counted once):
**P0: 0 · P1: 14 · P2: 19 · NEEDS-*: 9.** No crash/hole/wrong-substitution
found; defects are provenance accounting, guessed art shipping, lighting
allocation vs authored load, tonemap fragmentation, and unratcheted/mixed-age
visual scores.

## Top-5

1. **A7-01/A7-12 [P1] 241 fallback-ranked guessed albedos ship today; 0/57
   family match; TEXVAL0 does not heal them** and regen is still pending
   (A7-02) — the −65% warning projection is code-ready, data-stale.
2. **A7-11 (F3) [P1] storefront-decal is the last silent albedo bind**
   (`level_loader.gd:2006-2024`, no provenance gate) + **A7-13 (F4) [P1]
   `sprite_tokens._decide` binds with zero `albedo_source` reads**
   (`sprite_tokens.gd:125-183`).
3. **A7-32/A7-38/A7-40 [P1] lighting ≠ authored:** 193-light port cap evicts
   ~79% of 914 deduped Guildhall lights; hero shadows by rank ignoring
   authored `cast_shadows`; gate lights radius-forced, shadowless,
   truncatable at mobile budgets.
4. **A7-34/A7-35 [P1]** wall-aware spill query capped at 40 m vs 200 m light
   range, and the T07 probe cited as live coverage proof is wall-blind —
   live wall-aware coverage on HEAD is unproven (`NEEDS-HEADLESS-PROBE`).
   Suite-171 (A7-41) proves wiring only.
5. **A7-51 [P1] "weather has one owner" refuted at the letter:** Den env
   (`mission_controller.gd:1541-1596`, exposure 1.9) and level post-process
   (`:1655-1688`) are last writers after `WeatherProfile`; tonemap has five
   hardcoded exposures 0.95/1.0/1.12/1.15/1.9 (A7-45). Plus visual boards:
   safe-room −0.106, street −0.078 vs v1 — all `NEEDS-CAPTURE` at HEAD
   (A7-61/62), foyer luma sign-flip +22%→−26% (A7-63).

---

## 1. Material binding — fallback-ranked core (L1)

| ID | Sev | Verdict | Evidence (claim vs code) |
|---|---|---|---|
| A7-01 | P1 | CONFIRMED | 241 `fallback-ranked` of 1629 live DB (authored 779, stream-ranked 289, none 252, stem-direct 27, stream-single 26…); **0/57 family match** via producer `_texture_family` `tools/parse_materials.py:1077-1106` (184/241 no normal/orm; e.g. `M_GooPipe` albedo `T_Pipes_D.png` vs normal `T_GooBubble01_nm.png`). Producer Tier-2 ranked `_stem_fallback_albedo:1175-1185`, stamped `:1750-1751`; consumer binds identically, gate warns only (`level_loader.gd:2030,2038-2040`, bind `:2053-2054`). Claims: `loader_material_audit.md:14,56`, `materials_binding_diagnosis.md:47-50,100-112`. Only 18/241 ever bind in e2e. DATA-ABSENT correct — do not promote by tokens (would resurrect deleted substring chain `level_loader.gd:2206-2212`). |
| A7-02 | P1 | CONFIRMED | TEXVAL0 code landed (`parse_materials.py:1693-1747`, F1 `level_loader.gd:8604-8609`) but DB stale (779 authored). Receipt replay matches diagnosis exactly: e2e 3720→1297 (−65.1%), run_tests 876→291 (−66.8%) (`materials_binding_diagnosis.md:220-223`, vs `:225-232` admission). Regen breaks two pins: `tools/test_parse_materials.py:101-107` old census (acknowledged) **and unacknowledged `game/tests/t08_material_checks.gd:269-303`** (`MI_Newspaper` stream-ranked→authored, gate at `:2039` stops counting it). No `non_authored_albedo` entry in `tools/gate_ratchet.json` — F1 gate never landed. |
| A7-03 | P2 | CONFIRMED (doc) | Diagnosis §3 arithmetic wrong vs its own receipt: claims 218/229 promotions, 11 rebind (`materials_binding_diagnosis.md:185-189`), companion 1/5 (`:121-123`); receipt diff = **227 promotions (207+10+10), 11 albedo changes, 0 companion** (779→1006 = +227). −65% core unaffected; don't quote §1f/§3 counts. |
| A7-04 | P2 | = A7-11 | See A7-11 (F3). |
| A7-05 | P2 | = A7-13 | See A7-13 (F4). |
| A7-06 | P2 | CONFIRMED | `_note_non_authored_albedo` `level_loader.gd:2632-2644`: `push_warning` (`:2636`) outside dedupe branch → 3720 lines/312 distinct in e2e log (recounted). Distinct list capped at 128 (`:2634`) so F1 export under-reports (312 > 128; spec pin 157 exceeds cap by construction). F2 not landed. |
| A7-07 | P2 | = A7-15 | F5 below. |
| A7-08 | P2 | CONFIRMED (doc) | Audit's stream-ranked corroboration (`loader_material_audit.md:51`): claimed 215/275 same-family, 175/315 token; recount **240/275**, token 167/289, instance-diffuse 10/10 not 9/10. "~125/157 corroborated" (`:69`) unsupported; menu log rotated (`:12`). Fallback verdicts reproduce exactly. |

Verified-correct: resolution chain order (`level_loader.gd:1956,1962-1974,
1986-1995,2038-2040,2206-2212,2221-2244`), F1 export tested
(`t08:296-303`, modulo A7-02), TEXVAL0 guard logic (`parse_materials.py:
1724-1740`). Not verified: runtime/`make normalize` at HEAD, menu 157 census.

## 2. Remaining classes, F3/F4/F6 (L2)

| ID | Sev | Verdict | Evidence |
|---|---|---|---|
| A7-11 | P1 | F3 CONFIRMED | `level_loader.gd:2006-2024` storefront-decal binds `texs.albedo` at `:2009`, returns `:2024`, **no** `_note_non_authored_albedo` (cf glass `:1993-1995`, main `:2038-2040`). Live DB `MI_Storefront_Decal` = `stream-single`, `T_Storefront_GlassDecalsA.png`, so branch fires silently; F1 counter/export (`:2632-2644`, `:8604-8609`) undercounts. Claim `loader_material_audit.md:27,96`. Fix spec: insert `:1993-1995`-style check before `:2009`; pin `run_tests.gd:4717-4748`. |
| A7-12 | P1 | DATA-ABSENT upheld; closer defective | Producer `_stem_fallback_albedo:1137-1193`, `_best_albedo_candidate:489-521`, caps `:2022-2031` pin 241/27 **at census maxima** (ceilings, not closers — regen may re-guess 268 fresh). Dump check: 0/230 ranked, 0/27 stem-direct, 0/236 none have TEXVAL0 layer-0 Diffuse; 0/57, 0/5 family match. Guess art binds (`level_loader.gd:2031-2040` warn-only); `none` 252 honest flat PBR (`:2218-2244`). Claims `materials_binding_diagnosis.md:100-139`. DB pre-TEXVAL0 (see A7-02) — ~229 mislabelled until regen. |
| A7-13 | P1 | F4 CONFIRMED | `game/src/core/vfx/sprite_tokens.gd:125-183`: reads only `texs`/`params`, zero `albedo_source` hits; decision dicts `:142,155,170,181` no source field; consumer `niagara_library.gd:202-224` records no source/counter (`_stats:298-306` fixed/kept/none only). Claim `loader_material_audit.md:39,98`. Probes (`probe_niagara.gd:553ff`, `probe_candle_subuv.gd:44`) assert no provenance. |
| A7-14 | P2 | F6 NOT landed | `level_loader.gd:10892-10904` prints `LANDSCAPE_MASK … mask=absent` per component unconditionally (`:10904`); env gate `:10897` only appends stats. Spec `loader_material_audit.md:102`. (= A7-21.) |
| A7-15 | P2 | F5 still open | Gate `:2038-2040` proves provenance only; authored-but-unloaded (`_load_tex` null `:2030`) degrades to flat (`:2221-2244`) with no `_note_material_db_failure` (helper `:901-966` covers DB-file failures only). Claim `loader_material_audit.md:100`. |
| A7-16 | P2 | F1 ✓ / F2 ✗ | F1 live `:8600-8609`; F2 dedupe not landed (`:2636` warns outside dedupe). See A7-06. |

DATA-ABSENT classes `fallback-*`/`none`: **confirmed, not refuted** —
0 TEXVAL0/TPV/family signal over 493 dumps; honest closer is counted
guesses + caps tightened below census on regen + F3/F4 provenance gates.

## 3. Landscape visibility mask (L3) — DATA-ABSENT CONFIRMED independently

Claim origin: `materials_binding_diagnosis.md:141-171` (210 total, 189
absent — not in Wave-3 audit). Exact-key Python recount (avoids
`MobileWeightmapLayerAllocations` substring double-count), dump
`extracted/json/Maps/…` vs generated `game/data/generated/levels/…`:

| Map | comps | present | absent |
|---|---|---|---|
| BeautifulCorner_Startscreen_P | 64 | 0 | **64/64** (dump allocations `…BeautifulCorner_Startscreen_P.json:34981`; sole `LandscapeVisibilityLayerInfo:34859` is actor decl, never allocated) |
| OldManor_P | 128 | 11 | **117/128** (`…OldManor_P.json:192309`) |
| Guildhall_Landscape (control) | 18 | 10 | 8/18 (`…Guildhall_Landscape.json:24076,24087-88`) |
| **Global (3 files with landscapes)** | **210** | **21** | **189 — exact match** |

Filename trap: OldManor landscapes live in `OldManor_P` (not
`OldManor_Landscape`, 0 comps); Guildhall's in `Guildhall_Landscape`.

Chain agrees, no drop: producer `tools/parse_tables.py:3745-3776` emits
every allocation verbatim; consumer `level_loader.gd:10807-08,10836-44`
sets `vis_idx` only on `*visibility*`; collision mirror `:10953-10960`,
holes empty when absent `:10971-72`; shader `tat_landscape.gdshader:94-97,
127-129` fail-safe visible. Absent comps weight 0 → no authored holes;
fabricating a mask would be wrong.

| ID | Sev | Finding |
|---|---|---|
| A7-21 | P2 | DATA-ABSENT stands; only defect = unconditional per-comp print `level_loader.gd:10904` (~320 lines/e2e load, `loader_material_audit.md:102`). F6 spec check: **not landed** (A7-14). |
| A7-22 | P2 | 21 present comps bind correctly both sides; no producer/consumer/shader fix warranted. |
| A7-23 | P2 | Doc rot: audit cites `level_loader.gd:10826-34/:10882-86/:10943-50` vs live `:10836-44/:10892-904/:10953-60`. E2E census 751 absent/136 present (`materials_binding_diagnosis.md:164-165`) **not verified** (needs Godot, out of scope). |

## 4. Lighting allocation / exposure (L4)

| ID | Sev | Verdict | Evidence |
|---|---|---|---|
| A7-31 | P1→REFUTED | H-H05 fixed on HEAD | Claim `docs/reports/audit-20261204…:106` (160 vs 982, wall-blind `_spill`, POI w/o `map_hint`). Live: layer-1 ray query `level_loader.gd:7767-7789`, spill consults `:8033`, POI gated `map_hint=="guildhall"` `:8060-67`, post-collision both paths `:9881-94/:10088-10101`, `wall_aware` stamp `:7807-10`. Residuals A7-34/35/37. |
| A7-32 | P1 | CONFIRMED | Budget is port invention: `mobile_profile.gd:18-27` `DESKTOP_MAX_LIGHTS=193` (187 bubbles −3 +8 forced +1 rect). Authored: `level_loader.gd:499-500` 976 records → 914 deduped (`FIDELITY_GAPS.md:44-49` agrees). No UE cap in dumps searched (`NEEDS-UE-DUMP` for absence proof). ~79% evicted by design; 187/189 coverage rests on wall-blind probe (A7-35). Live coverage `NEEDS-HEADLESS-PROBE`. |
| A7-33 | P2 | CONFIRMED doc rot | `FIDELITY_GAPS.md:410` "stays 160" vs code 193; `mobile_profile.gd:158-160` "asks for 160" vs `mission_controller.gd:1227`; `level_loader.gd:493-510` mixes 193 with old 153-slot rationale; authored counts 682/914/976/982 across docs. True census `NEEDS-CENSUS`. |
| A7-34 | P1 | CONFIRMED | `WALL_QUERY_MAX_M=40.0` (`level_loader.gd:557`, ray `:7783`) vs `LIGHT_RANGE_CEIL=200.0` (`:490`); spill test `distance<=radius` (`:8030`). Occluders >40 m missed → false spill-coverage. Affected count `NEEDS-PROBE`. |
| A7-35 | P1 | CONFIRMED | T07 probe `game/tests/probe_render_t07.gd:207-210` uses 3-arg `plan_light_selection` → invalid Callable default (`level_loader.gd:7925`) → blind spill (`:8033`); live path passes real query (`:10094-10100`). `FIDELITY_GAPS.md:50-54` cites probe's 187/189 as live proof — refuted for live loads (suite-171 fixture itself shows blind≠live, `test_loader_wave2.gd:341-43` vs `:375-380`). |
| A7-36 | P2 | CONFIRMED (stamped) | Collisionless loads wall-blind, `wall_aware=false` (`:7804-10`); callers `mission_prep_ui.gd:912` (64), `main_menu.gd:279` (32). No gating consumer of `light_wall_aware` found (`NEEDS-AUDIT`). |
| A7-37 | P2 | CONFIRMED limits | Layer-1 only (`:548`), bodies not areas (`:7786-87`), ends +0.35 m (`:556,:7777-78`). Authored area-volume census `NEEDS-DUMP`. |
| A7-38 | P1 | CONFIRMED | Hero shadows by rank: `shadow: i<hero_shadows` (`:8084-86`), desktop 6 (`mobile_profile.gd:28,188-195`; mobile 1/2/4 `:196-202`), order spawn-25 m then energy (`:7749,7756-58`); `_build_light` plan-flag only (`:10576`), authored `cast_shadows` ignored for generic (rects honour it `:8935-37`). Field existence in tatlevel `NEEDS-DUMP`. |
| A7-39 | P2 | CONFIRMED | Den bypass: `_add_one_light` overrides plan (`:7714-15`), `_den_shadow = intensity>1.0` (`:4953`, rationale `:4946-49`) — invented threshold, bypasses mobile hero cap 1–2. Provenance `NEEDS-DUMP`. |
| A7-40 | P1 | CONFIRMED | Gate lights radius-forced not identity: points/radii `:534-541` (KF16 r=10 m etc.), `_is_gate_hero_light:7861-76`, appended shadowless `:8087-90`, truncated if `forced>budget` (`:8088-90`). Doc stale: `FIDELITY_GAPS.md:1876` "six…160" vs live 8 forced at 193; at mobile 12/24 (`mobile_profile.gd:180-85`) 8 forced = 67%/33% of budget. Mobile impact `NEEDS-CAPTURE`. |
| A7-41 | P2 | CONFIRMED narrow | Suite-171 (`run_tests.gd:11813-18`, `test_loader_wave2.gd:286-298,359-407,429-453`; audit `08_tests_gates_build.md:260,407`): proves wiring on synthetic plane + one `TATBlockingVolume`. Not covered: >40 m pairs (fake callable uncapped, radius 300 m), rects, forced-cell exemptions (`:7993,8041`), mobile/preview budgets, multi-wall, Den path. Refuted as general proof. |
| A7-42 | P2 | NEEDS-PROBE | Spill redistribution ≤`keep_target` swaps (`level_loader.gd:8037`), each rescanning cells/donors/kept with raycasts (`:8039-79`) — worst-case O(budget×cells×kept) rays. Load-time cost unmeasured. `NEEDS-PERF-PROBE`. |
| A7-43 | P1 | CONFIRMED | Shipped exposure = fixed constant: `TAT2_AEM` unset → `fixed` (`auto_exposure.gd:91-103`), constant block `weather_profile.gd:1459-66`, `NIGHT_EXPOSURE=1.15` (`:165`). Report `p4-exposure-ibl-lane.md:50-55,241-42` agrees (model/meter opt-in, unmeasured). Authored AEM drives nothing by default. |
| A7-44 | P2 | NEEDS-DUMP | AEM constants internally consistent: `auto_exposure.gd:4-12,48-54,68-72`, producer `tools/parse_weather.py:556-567`, report tabulation `:16-24`. Vs dump unverifiable: `docs/reference/` grep `AutoExposure`=0, `clean/` = KF JPGs only. `NEEDS-EXTRACTED-DUMP` + `NEEDS-UE-CAPTURE` (speed semantics `:146-151`). |
| A7-45 | P1 | CONFIRMED | Tonemap fragmented, no single owner: world AGX+1.15 (`weather_profile.gd:781-82,1448-49`, KF16 calibration `:155-164`); Den AGX+1.9 (`mission_controller.gd:1567-68`, comment `:1560-62` claims authored preset — `NEEDS-DUMP`); UI ACES hardcodes `main_menu.gd:482-83` (0.95), `wardrobe_ui.gd:960-64` (1.12), `tool_preview.gd:55`, `mission_prep_ui.gd:876` yet `:968-69` defaults AGX; default env ACES (`weather_profile.gd:377`). Five values 0.95/1.0/1.12/1.15/1.9. |
| A7-46 | P2 | CONFIRMED | `tonemap_exposure()=pow(2,bias)` clamp [0.05,16] (`weather_profile.gd:1044-54`) then night floor `maxf(…,1.15)` overrides (`:1449`, log `:1452` admits "recorded, not applied"); preset-grade path ignores bias (`:781-82`). Gloomy bias 0→1.0 silently replaced by 1.15. |
| A7-47 | P2 | CONFIRMED | Circular calibration `AEM_CALIBRATION=1.15×2^-7` pinned to reproduce 1.15 (`auto_exposure.gd:32-40,56`; report `:195-198,229-230`); anchor `EV=-3.0` asserted `weather_profile.gd:171-173` no dump cite (`NEEDS-DUMP`); header promises fallback "with one warning" (`auto_exposure.gd:14-15`) but `configure():109-131` warns never (curve only `:216-218`). Model mode no-op at night by construction. |
| A7-48 | P2 | CONFIRMED | Rect shadows outside hero contract: rects claim slots first, honour authored `cast_shadows` (`level_loader.gd:8935-37`, sync `:9868-91`, async `:10004-08`), budget accounting correct but "hero = global cap" refuted. Live rect count `NEEDS-CENSUS`. |

## 5. Sky/weather ownership (L5, renumbered)

Claim: `AGENTS.md:33-34` one owner (`weather_profile.gd`), authored
`C_Sky_Gradient`+`HorizonFalloff`, no 650× lift/veil.
**Verdict: honoured for fog/ambient/sky-dome on authored-preset path;
refuted as absolute.** `core/` has exactly 4 env/sky-writing files
(exhaustive grep, 98 hits): owner `weather_profile.gd:1216-1550`
(fog `fog_sky_affect=0.0` `:110,1272`, ambient/IBL, glow, SSR/SSIL/SDFGI
`:521-552`, moon `:1535-49`), sky-dome `weather_visuals.gd:479-711`
(`tat_sky.gdshader` radiance 1.0 `:33`, `:500-501` — 650× gone; old stomps
deleted `:724-730`), subordinated `MobileProfile` glow caps
(`mobile_profile.gd:273-284`, called last from `:1533-34`), opt-in
`AutoExposureController` (`auto_exposure_controller.gd:47-48,64,85`).

| ID | Sev | Writer | Evidence |
|---|---|---|---|
| A7-51 | P1 | S1 Den env stomps | `mission_controller.gd:1541-1596` (called `:1348` after `:1319`): ambient 0.12, AGX exposure **1.9**, glow 0.45/bloom 0.15 vs profile Den cap ×0.6 (`weather_profile.gd:1507`). Labelled `PORT_DECISION` (`:1550-56,1560-66`) but overrides unauthored. This is the Den look's actual owner. |
| A7-52 | P1 | S2 level post-process | `mission_controller.gd:1655-1688`: bloom/saturation last-writer. Comment `:1613-1620` claims preset doesn't author them — false: profile authors glow from `BloomIntensity` (`weather_profile.gd:1065,1497-1520`) and saturation (`:1422-29`). Scale unified (`BLOOM_TO_GLOW :1670-73`), writer still second. |
| A7-53 | P2 | S3/S4 + U1–U4 stages | S3 Guildhall volumetric enable `mission_controller.gd:481-82`; S4 fallback moon base `:1123-27` (env half delegates `:1119-20`). U1 menu own-env re-stamps SSIL/SSR after profile (`main_menu.gd:476-519`, SSIL 4.0/1.1 vs profile 4.5/0.8 `weather_profile.gd:527-28`). U2 prep stage sole writer of `background_energy_multiplier` (`mission_prep_ui.gd:865-985`, grep-unique) + moon disc override (`:1122-34`). U3/U4 wardrobe/tool-preview hand constants never call profile (`wardrobe_ui.gd:956-970`, `tool_preview.gd:50-65`), isolated SubViewports. |

## 6. Visual scores vs v1 baselines (L5, renumbered)

Baselines v1 (2026-12-08, `docs/reports/visual-parity-loop-20261208.md`):
menu .641 `:52`, loading .504 `:51`, map-table .611 `:83-85`, foyer .534 /
street .574 / safe-room .607 `:125-129`. Scorer `build/qa/parity_score.py:
121-126`. Current board `visual_proof_boards.md:45-61` warns its own PNGs
are mixed-age (12-09/12-11), not HEAD-verified (`:31-35`). **No ratcheted
baseline exists** — `visual-parity-summary.md` absent (`boards:140-141`),
so the −0.02 rule (`visual_parity_plan.md:401-402`) cannot fire. Every
attribution below is therefore provisional pending HEAD recapture.

| ID | Sev | Screen (v1 → board) | Attribution |
|---|---|---|---|
| A7-61 | P1 | Safe room .607 → **.501 (−.106)**, luma 17.2→12.0/18.2, corr −.099 | NEEDS-CAPTURE (largest drop; darker + corr~0 = composition). Candidates: night exposure path `weather_profile.gd:1447-49`; HUD unmasked `boards:61`. Recapture at pose/FOV 54.54° first. |
| A7-62 | P1 | Street .574 → **.496 (−.078)**, luma 23.7→15.6/28.7, corr const | NEEDS-CAPTURE, leaning sky/fog code: veil removed (`weather_visuals.gd:76-82,685-694`), `fog_sky_affect` .8→0 (`weather_profile.gd:110,1272`), radiance 650×→1 (`weather_visuals.gd:492-501`) — correct per audit, but board file may predate them. Confirm only on HEAD recapture. |
| A7-63 | P1 | Foyer .534 → **.498 (−.036)**, luma +22% → −26% (sign flip), corr ~.09 const | CODE CAUSE: exposure lever proven (`visual-parity-loop:153-171` fixed +28% → meter +12.4%); foyer fills added (`mission_controller.gd:518,531+`) + W2 sky/fog = over-correction. Needs one-lever ablation on S10b pose. |
| A7-64 | P2 | Menu .641 → .686 (+.045), corr .283→.585, luma 39.3→59.5/41.6 (+43%) | Improved, not regressed; brightness now binding. Menu env stamps (`main_menu.gd:480-488,517-518`) likely over-bright. Same-file re-score drift flagged `boards:47`. |
| A7-65 | P1 | Loading .504 → .506 (+.002), luma 21.0/41.8 const (~50% dark) | CODE CAUSE KNOWN, not regression: art is bright `T_loadingScreen_2` (`loading_screen.gd:15`, KF032 `:12`) but capture still dark — predates swap or overlay dims; spinner unmasked `boards:48`. Cheapest win (`visual_parity_plan.md:438`); masked recapture to confirm. |
| A7-66 | P2 | Den wide — → .341, luma 28.5/11.7 | NEEDS-CAPTURE: FOV 68° ≠ 54.54° (`capture_e2e_parity.gd:325`, `boards:49`) — harness pose defect, invalid for scoring. |
| A7-67 | P2 | Prep (manor/guild) — → .514/.533, .519/.535 | NEEDS-CAPTURE: no SHOT_MAP entry, pairing unconfirmed (`boards:51-52`). Code surface = stage grade U2/A7-53. |
| A7-68 | P1 | Wardrobe — → **.453**, corr **−.049**, luma 24.2/56.5 | CODE CAUSE PLAUSIBLE: negative corr = pose/composition; own hand grade U3 (`wardrobe_ui.gd:958-967` ACES 1.12) vs dim backdrop. P5/W7V turntable recapture at pinned save (`capture_w7v_ui.gd:28`, `boards:55`) to disprove. |
| A7-69 | P1 | Settings — → diag .666/.601/.550; Controls NOREF | NEEDS-CAPTURE + gate-blocking NOREF=FAIL (`visual_parity_plan.md:393`, `boards:57`). No harness; numbers unverified pairing. |
| A7-70 | P2 | Briefing .713 (corr .828) · Ledger .436/.518 · Pause .431 | NEEDS-CAPTURE (masking/pose/save-pin): briefing typewriter unmasked (`boards:53`); ledger save unpinned corr≈0 (`:55-56`); pause wrong backdrop route-vs-Den (`:58`). Not regressions — no v1 baseline. |

All board rows sit below .85 starter / .55–.60 pilot floors (`boards:63-66`)
but the board itself forbids ratcheting from mixed-age, FOV-invalid,
unmasked numbers (`boards:138-141`). FIDELITY_GAPS carries no numeric
parity scores (grep) — history is only v1 report vs boards doc.

## BLOCKERs / open NEEDS-*

- **B0** HEAD `4acab3c2` ≠ brief `aee166a0`, tree dirty — parent to confirm
  intended baseline before acting on cites.
- **B1** `make normalize` (TEXVAL0 regen) still pending: live DB pre-heal;
  regen will break `t08_material_checks.gd:269-303` (A7-02) — fix pin in
  same change or regen lands red. Caps 241/27 must be tightened, not kept
  as ceilings (A7-12).
- **B2** No ratcheted visual baseline (`visual-parity-summary.md` absent):
  regressions A7-61..63 cannot gate until HEAD recapture at FOV 54.54°,
  masked, pinned saves (A7-66..70).
- NEEDS-UE-DUMP (A7-32 light cap absence, A7-38/39 cast-shadow fields,
  A7-44/45/47 AEM/Den tonemap vs extracted preset JSON), NEEDS-HEADLESS-PROBE
  (A7-32/34/35 live wall-aware coverage + >40 m impact), NEEDS-CENSUS
  (A7-33/48), NEEDS-PERF-PROBE (A7-42), NEEDS-CAPTURE (A7-40 mobile, §6).
- Not verified anywhere in this audit: any Godot runtime behaviour,
  `make normalize` output at HEAD, e2e/menu warning censuses beyond the
  two source docs (log replay only, A7-01).
