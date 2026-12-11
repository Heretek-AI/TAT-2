# Fresh Wave-2 RE Verification — _fresh_01_parsers + _fresh_02_ui_hud

- **Role:** Fresh Wave-2 RE verifier (Depth-1), zero-trust, read-only (no edits/make/Godot/Ghidra; grep/read/read-only JSON recounts only). Sole write target: this file.
- **HEAD:** `32fd0e15` (lead `git rev-parse --short HEAD` = `32fd0e15`).
- **Inputs:** `docs/re_validation/_fresh_01_parsers.md` (86 tickets), `docs/re_validation/_fresh_02_ui_hud.md` (60 tickets).
- **Leaves:** Depth-2 Leaf A (01 VE+UNVER exhaustive + 6 MISMATCH samples) and Leaf B (02 VE+UNVER+02-01 exhaustive + 6 MISMATCH samples) both RETURNED and reconciled below against independent lead recounts. No REFUTED ticket found in the assigned VE/UNVER sets.
- **Verdict key:** CONFIRMED = ticket verdict + evidence hold live; PARTIAL = core holds, a named leg/count/path is wrong or stale; REFUTED = fabricated/contradicted.

## Domain 01 — parsers (VE 14 + UNVER 3 + 4 sub-claims)

| Ticket | Verifier verdict | Live evidence | Discrepancy |
|---|---|---|---|
| 01-02 (VE) | CONFIRMED | `tools/tat-extract/Program.cs:90` needsUsmap incl. `"audio"`; `:94-98` return 2 before `OodleHelper.Initialize:101`, `Initialize()/Mount():106-107`; sole usmap on disk (glob count 1) | — |
| 01-15 (VE) | CONFIRMED | `tools/tat-extract/Exporter.cs:51` `TAT/` blanket subsumes `:52-54` plugin disjuncts; comment `:40-48`; Tables roots `:212-214`; UDS queue `:460` | — |
| 01-24 (VE) | CONFIRMED | `tools/parse_tables.py:1938-1940`; `_set_roots:5320-5337` rebinds only `OUT_DATA`/`OUT_FONTS`/`CONTENT_OVERRIDES_REPORT`; design `:5328-5331` (`MESH_MATERIALS_FILE`/`MATERIALS_FILE` stay live) | — |
| 01-33 (VE) | CONFIRMED | `verify_wav` sole hit = definition `tools/extract_audio.py:296`; prune `:335-344`; `game/data/generated/audio_events.json` `tags_fallback=0`, `tags_verified=9`, 9/9 tags `status:verified` (lead recount identical) | — |
| 01-38 (VE) | CONFIRMED | `tools/parse_tables.py:3616-3626`; recount 108 `*.tatlevel.json`, `ambient_sod` substring = 0 (lead identical) | — |
| 01-40 (VE) | CONFIRMED | Mesh scan reads `BlueprintGeneratedClass.Name` (`tools/parse_tables.py:358-362`) vs timelines `jf.stem+"_C"` (`:5002`); producer-scope recount 66/66 equal, 0 mismatches | Denominator is producer-scope 66 (whole-tree rglob incl. Maps files gives 67/0 — immaterial) |
| 01-46 (VE) | CONFIRMED | `tools/parse_weather.py:177-217,441`; 16/16 presets identical gradient (lead recount 16/16 vs base); `game/src/core/weather_visuals.gd:485-495` + `tat_sky.gdshader:57` default 3.0; UE `C_Sky_Gradient.json`, `BP_WeatherPreset_Base_Skybox.json` `"Horizon Falloff"=3.0`; generated 12 non-null / 4 null | — |
| 01-47 (VE) | CONFIRMED | `second_fog` gloomy `{0.12,0.5,-3000}`, wind `{Pitch:-30,Yaw:-30.912264}/35/true`, `camera_wetness=1.0` match Gloomy+Base dumps (lead identical) | — |
| 01-48 (VE) | CONFIRMED | `tools/parse_vfx.py:68` opacity-first tuple, first-loop `:202-204`; runtime `game/src/core/vfx/sprite_tokens.gd:29` | — |
| 01-51 (VE) | CONFIRMED | `game/src/core/weather_profile.gd:1324-1327` both fallbacks labelled `PORT_DECISION`, gated on `volumetric_enabled`; UE Gloomy `0.05`/`10000` consumed 1:1 when present | Ticket shorthand omits indoor `60.0` branch + clamp; substance exact |
| 01-62 (VE) | CONFIRMED | `tools/parse_devices.py:211-247` 14 keys each, totals `2095`/`2376`, `EXPECTED_BY_MAP={903/1164/26/2}`; generated recount `903/1164/26/2 = 2095` (lead identical; top-level `magnetic_lock`=0) | — |
| 01-64 (VE) | CONFIRMED | Dual-emit `tools/parse_gameplay.py:315-336`; UE `BP_Player_Base.json` `125/125/0.1` → generated `1.25/1.25/0.1`; `DA_AIStatesToSpeed_Guard.json` `150/170` → `1.5/1.7` (lead identical) | Ticket `{125,125,0.1}` is cm form of m/s anchor |
| 01-79 (VE) | CONFIRMED | `tools/generated_key_contracts.json` = 36 files / 15 `gameplay/*`; pins `tools/test_key_contracts.py:74,92` (lead identical) | — |
| 01-81 (VE) | CONFIRMED | `tools/parse_materials.py:1968-1973` cap `SystemExit` before `write_text:1975`; recount 1629 entries at caps `241/27/289/26/10/5`, category `0` (lead identical) | — |
| 01-27 (UNVER) | CONFIRMED (honestly unverified) | Counted GLB validation `tools/parse_tables.py:74-105`; thresholds `:114/:118/:4383/:4431` + BIN header `:83` have no dump provenance; GLB POSITION `1917+394`, both `5126/VEC3` (lead identical); `wick_lift_y` = 210 (150/40/20) | Label stands |
| 01-49 (UNVER) | **PARTIAL — now resolvable** | Code leg exact (`tools/parse_vfx.py:202-208`). New lead+leaf recount: 0 materials with texs-but-no-preference slot (1413 with texs, outside keys = ∅); `vfx/systems.json` `texture_slot` = albedo 273/opacity 23/normal 6/None 117, 0 outside preference | “Not determinable” is **stale**: alphabetical fallback is dead today (0 hits). Corrected disposition below |
| 01-61 (UNVER) | CONFIRMED (honestly unverified) | `tools/parse_devices.py:259-264` None+counted; consumer `game/src/devices/security_turret.gd:283-296` fail-closed OFF+warning; base CDO `Default__BP_SecurityTurret_C` has no `State` (lead identical); variants `true`/`false` authored | Label stands |
| 01-18 (sub-UNVER) | CONFIRMED | `tools/tat-extract/Exporter.cs:658-671` `"/"+…` + `File.Move`; callers `:653/:702`; `DiskFilePaths` form unprovable from repo | Label stands |
| 01-25 (sub-UNVER) | CONFIRMED | GS always rewrites (`tools/parse_tables.py:213-290`); recount `basis_repaired:true` = 35 (10/10/10/4/1, lead identical); no UE `basis_repaired` | Label stands |
| 01-80 (sub-UNVER) | CONFIRMED | `"density" in pname` (`tools/parse_materials.py:1415-1424`) + cached branch (`:1480-1483`); DensityMap exact in dumps; generated masters carry density opacity + spurious fallback albedo | Semantics label stands; minor: pirate albedo also on `MI_FlameCandleOrangeB` |
| 01-83 (sub-UNVER) | CONFIRMED | `CATEGORY_FALLBACK_STEMS` (`tools/parse_materials.py:557`) dead (def+comment only); Tier-3 `return "",""` (`:1193`); recount `fallback-category`=0 | Label stands |

### Domain 01 sampled MISMATCH legs (6)

| Ticket | Verdict | Note |
|---|---|---|
| 01-01 | CONFIRMED | `Program.cs:160` conditional exit; `--fail-on-error` only `Makefile:64,97,116` |
| 01-08 | **PARTIAL** | Code leg + `cache_decompress_fail=0` correct, but proof paths omit map subdir: live = `extracted/nav/Maps/FTUE/FTUE_P.json`, `.../Guildhall/Guildhall_P.json`, `.../OldManor/OldManor_P.json` (ticket wrote `extracted/nav/Maps/FTUE_P.json` etc.) |
| 01-29 | CONFIRMED | `range(2,5)` i−1…i−3; corpus 54 files/1555 values/1687 entries; steal/drop sites live |
| 01-30 | CONFIRMED | Whole-text vs per-line: `LOC_RE` 131 vs 128, `ST_RE` 281 vs 192; 3 named multiline sites live |
| 01-43 | CONFIRMED | `_num(dict)`→None; 16/16 authored ambient null (lead identical); `Engine.hpp:14627` sole hit |
| 01-65 | CONFIRMED | 3544 events, 1964 null / 1580 non-null, 23 attenuations (lead identical); 46 dangling verbatim |

## Domain 02 — UI/HUD (VE 7 + UNVER 3 + prep-row68/02-01)

| Ticket | Verifier verdict | Live evidence | Discrepancy |
|---|---|---|---|
| 02-06 (VE) | **PARTIAL** | Godot leg exact: deletion note `ledger_ui.gd:28-35`, else=`pass` `:644-649`, PORT COPY notice `:694-700`, `get_contract_display` sorted. UE tab names `BPUI_Ledger.json:589-595,620-627` exact | UE “0 hits” overstated for substring `Beholder`: authored `ST_Contract3_ElwayPapers.json:11` “In the Eye of the Beholder” (real Contract-3 title). Correct leg: 0 hits for the invented full strings/descriptions (`Jaspering Hall`/`Kilcairn Rooftops` = 0, lead identical) |
| 02-07 (VE) | CONFIRMED | Host/Join row removed, comment `contract_table_ui.gd:255-261` verbatim; bottom row `:263-307` free-play/cleanout/deploy/close only; `net_manager.gd:110/122` gated transport | — |
| 02-12 (VE) | CONFIRMED | Recount 62+26+16+2 = **106** code entries (lead identical); DT **132 rows/106 sprites**; set-diff empty; 104 UV sprites 0 mismatches; `icon_texture` null-on-miss `input_glyphs.gd:521-534` | Minor: 1 textual “badge” hit remains — comment `:518` stating deletion (0 code hits) |
| 02-35 (VE) | CONFIRMED | Builder-census replication (imported, not run): authored 1555, port 100, whole-tree unrouted = **0**; UI 91/105, whole 109/128 (Leaf B; lead crude `loc()`-only grep 82/94 is a different ruler and does not refute the ticket’s full-family ruler); prior-9 all in port, 0 in ST-54 exact | Anchor `:4037` is 3 lines early (literal at `hud.gd:4040`); census conclusion exact |
| 02-49 (VE) | CONFIRMED | Balthazar/37px/`99D8E5`/shadow (2,3)/spinner 160-from-240 `loading_screen.gd:205,228,259-263`; UE `BPUI_LoadingScreen.json:352-353,410,415,419,422-425`; KF032 exists; poll-race honestly code-present-only | — |
| 02-50 (VE) | CONFIRMED | No modal title (`settings_ui.gd:537-542` `make_modal(...,"","")`); UE `BPUI_SettingsMenu.json` 2001 lines, `TextBlock` count 0 (lead identical); KF026/KF027 exist | — |
| 02-57 (VE) | **PARTIAL** (core CONFIRMED) | Decline split seat 3/seat 0 `wardrobe_ui.gd:1219-1222,1241-1244`; `ST_ThievesDen.json:35-36` verbatim; vistara `LoadoutSlotIdx=3` + primary picker present-collapsed — in-ticket sub-leg mismatch correctly flagged | UE proof path wrong directory: ticket cites `extracted/json/UI/Progression/BPUI_CharacterCustomization.json` (does not exist); live file = `extracted/json/UI/CharacterCustomization/BPUI_CharacterCustomization.json` (`LoadoutSlotIdx=3` `:388`, picker `:479`). Content/lines correct in real file |
| 02-14 (UNVER) | CONFIRMED (honestly unverified) | First-wins `input_glyphs.gd:91`; DT dup `Enter` NewRow_34→Enter vs 89/90→Confirm; only conflicting dup; no UE tie-break body in `BPUI_InputActionIcon.json:390-415` | Label stands |
| 02-16 (UNVER) | CONFIRMED (honestly unverified) | `S_Controller_PC_Plus`: 0 code refs, 0/132 DT rows (lead identical); brush use `BP_UI_Controller_MKB.json:3653-3654` | Label stands (“not globally dead” sustained) |
| 02-42 (UNVER) | CONFIRMED (code+DT legs) | `show_stash_value_changed` reuses `STASH_ICON` (`ui_toast.gd:227-239`); DT 23 rows, no `StashValueChanged` (lead grep = 0); text in `ST_Toasts` | KF083 pixel leg (“deposit prompt only”) **not independently viewed** this pass — frame exists on disk; pixel claim taken as ticketed |
| 02-01 = prep row 68 | CONFIRMED as code-evident; runtime honestly unverified | `PRESET_TOP_LEFT` `mission_prep_ui.gd:595` at (28,34); `:773` `lc.offset_bottom = -maxf(size.y-46,0)` → height 0 (lead identical arithmetic −708 @720p); cards `:604/:640/:675`; UE `BPUI_MissionLobby.json` BriefingPanel `WidthOverride 1250` (`:6292`); all 7 text blocks at ticketed lines; KF030 viewed live by Leaf B (full left stack visible), KF031 exists | Collapse code-evident; no runtime execution (by brief) — ticket states exactly this. T05-vacuity sub-claim not re-checked |

### Domain 02 sampled MISMATCH legs (6, incl. required 02-22/02-28)

| Ticket | Verdict | Note |
|---|---|---|
| 02-22 | CONFIRMED | Pause `_loc_upper` bypass `hud.gd:3388-3431` → `Loc.t` `:5499-5501`; `ST_GeneralUI.json:33-38` `Escape.*` exact; KF107 exists |
| 02-28 | CONFIRMED | st_port byte-diff cause reproduced in-memory (builder not run): exactly 3 site lines +5 (`mission_controller.gd` 3376→3381, 3466→3471, 3851→3856, lead-verified live); counts unchanged |
| 02-13 | CONFIRMED | Den icon hidden on pad miss `hud.gd:4408-4410`; UE `Text_FallbackKey` `BPUI_InputActionIcon.hpp:8` |
| 02-19 | CONFIRMED | KBM hardcodes `[F]`/`[ESC]` `hud.gd:1630,1641`; pad branch structured `:1629` |
| 02-38 | CONFIRMED | `show_dropped_loot` MAJOR_LOOT glyph `ui_toast.gd:248`; DT NewRow_13 chalice icon |
| 02-51 | CONFIRMED | Builder `text is String` gate `umg_layout_builder.gd:99-102`; recount 225 layouts: text dict 296/string 0, brush 298 (lead identical) |

## Fabricated-evidence sweep

- **Paths:** explicit-path existence sweep over both files: 02 = 0 missing; 01 = 3 apparent misses, of which 2 are `extracted/json/.../<file>` ellipsis shorthand (basenames exist) and 1 is the real 01-08 nav-dir omission (PARTIAL above). Plus 02-57 wrong-directory citation (PARTIAL above). No wholly invented files.
- **Lines:** every VE/UNVER ticket’s cited `path:start-end` range is within file bounds (lead sweep, 0 overflows). One anchor imprecision: 02-35 `:4037` vs literal `:4040`.
- **Counts/properties recount-matched:** wick 210, basis 35, gradient 16/16 + 12/4 horizon split, devices 2095 (903/1164/26/2), materials caps at-limit, contracts 36/15, glyphs 106/132, UMG 296/298, audio_wise 3544/1964/23, NORMALIZERS 33 bypass 13 (lead recount), st_port 3-line diff. No fabricated count found.
- **Overstatements (not fabrications):** 02-06 `Beholder` substring “0 hits”; 02-12 badge comment hit; 01-49 stale “not determinable”.

## Corrected counts

Stated (ticket headers, machine-verified by lead: 01-01…01-86 contiguous, 02-01…02-60 contiguous):

- **01 stated:** VE 14, MISMATCH_CONFIRMED 57, INVENTED_IN_PORT 7, MISSING_IN_PORT 5, STILL_UNVERIFIED 3 = 86.
- **01 corrected:** VE 14 all CONFIRMED (01-40/01-51/01-64 shorthands immaterial). UNVER: 01-27 + 01-61 CONFIRMED-unverified; **01-49 PARTIAL→resolved** (fallback dead, 0 hits) ⇒ top-level STILL_UNVERIFIED **3 → 2** (VE-equivalent 14 → 15 if the resolved code leg is counted as verified). Sub-claim UNVERs (01-18/01-25/01-80/01-83) all stand. Samples: 5 CONFIRMED + 1 PARTIAL (01-08 paths). Effective: **86 tickets; 0 REFUTED**.
- **02 stated:** VE 7, MISMATCH_CONFIRMED 38, MISSING_IN_PORT 6, INVENTED_IN_PORT 6, STILL_UNVERIFIED 3 = 60.
- **02 corrected:** VE strict = **5 CONFIRMED** (02-07/02-12/02-35/02-49/02-50) + **2 PARTIAL** (02-06 Beholder wording; 02-57 wrong UE dir, core confirmed). UNVER 3 CONFIRMED-honest (02-42 pixel leg caveat). 02-01 (prep row 68) CONFIRMED code-evident. Samples 6/6 CONFIRMED. Effective: **60 tickets; 0 REFUTED**.

## Not verified

- No producer/gate/Godot execution (read-only brief): “--check exit 1” (02-28), poll-race runtime (02-49), prep-scroll pixel collapse at runtime (02-01), and KF083 pixel content (02-42) are **not verified** by execution — code/recount evidence only, as ticketed.
- Unsampled MISMATCH/INVENTED/MISSING tickets (01: 51 of 57 MISMATCH + all INVENTED/MISSING unsampled; 02: 32 of 38 MISMATCH + all INVENTED/MISSING unsampled) were **not** re-derived this pass.
