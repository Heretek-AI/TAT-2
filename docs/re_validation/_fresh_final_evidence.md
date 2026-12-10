# _fresh_final_evidence — Depth-1 Final-Evidence Lead (M_Sky payload · StateTree anchors · KF pixel views)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence.md`.
No `make`, no Godot, no gates, no game-data regeneration. Scratch writes confined to
`/tmp/msky_extract/` (M_Sky blobs + manifest) and `/tmp/tat2_re_tools/ghidra_door/{scripts,logs}`
(`FinalEvidenceST.java`, `finalevidence_inv1.txt` + stdout/shell/time logs). Exactly **ONE**
Ghidra headless invocation (Task 2 only; heap 8G, `-noanalysis -readOnly`, 6/12 decompilations).
No home-absolute paths in repo prose (`/tmp` RE-tool paths allowed).
**Budget note on Task 1 format work:** the `.ushaderbytecode` container layout was cracked from the
local CUE4Parse source (`FSerializedShaderArchive.cs`), not guessed. 13k-shader archive parsed
offline in python (bounded reads; archive never dumped into context).

---

## TASK 1 — M_Sky cooked shader payload (04-50): RESOLVED (payload facts) / TERMINAL (param names + graph semantics)

**Verdict: RESOLVED-<payload> with TERMINAL legs.** The M_Sky shader-map payload is located,
extracted, and stage-resolved. Bound-resource/parameter *names* and expression-graph semantics
remain TERMINAL (no plaintext names exist in the payload — proof below). This closes 04-50's
"locate payload" leg; the graph-semantics leg (`M_Sky` expression graph,
`docs/re_validation/_fresh_04_world_lighting.md` Residuals: "TERMINAL dual-route") stays TERMINAL
with the payload now byte-extracted for any future DXIL pass.

### Archive + index facts (live)

- Archive: `ShaderArchive-TAT_Chunk0-PCD3D_SM6-PCD3D_SM6.ushaderbytecode`, **128,269,275 bytes**,
  version `2` (u32@0), `NumShaderMapHashes = 833` (u32@4 = 0x341 — matches index entry count).
- Index: `ShaderAssetInfo-TAT_Chunk0-PCD3D_SM6-PCD3D_SM6.assetinfo.json` (184,161 B), 833 entries.
  Entry **423**: `ShaderMapHash = 81842fd7f3adc9203071c2716ff5e0b470a6e479`,
  `Assets = ['/Game/Art/Environment/Weather/Skybox/Material/M_Sky']` — sole asset, hash occurs
  exactly once in the index. `MI_Sky_Base` / `MI_Sky_HeavyRain` do **not** appear in the index at
  all (they share the parent map; per prior dumps they override nothing material).
- Archive hash table: 833 × 20 B at file offset 8. M_Sky hash at file offset **3468**
  (= 8 + 173×20) → archive slot **k=173** (archive order ≠ JSON order; JSON idx 423 ↦ slot 173).
  All 833 hashes verified present raw (833/833 found; gaps uniform 20 B).

### Format (CUE4Parse `FSerializedShaderArchive`, version-2 path)

`FShaderCodeArchive` v2: hashes(833×20 @8) → `ShaderHashes` count(12922 @16668) + 12922×20 B →
`ShaderMapEntries` count(833 @275112) + 833×16 B records `(ShaderIndicesOffset, NumShaders,
FirstPreloadIndex, NumPreloadEntries)` → `ShaderEntries` count(12922 @288444) + 12922×17 B records
`(Offset u64, Size u32, UncompressedSize u32, Frequency u8)` → `PreloadEntries` count(9782 @508122,
16 B each) → `ShaderIndices` count(32760, u32 each) → code bytes at **795682**.
Checks: sequential size-walk over all 12922 entries ends exactly at EOF (128269275 ✓).
`FShaderMapEntry[173]` (M_Sky) = `(4560, 8, 2075, 4)`: 8 shaders, indices
`[3296, 3147, 934, 3297, 3298, 3150, 3299, 3300]` (offsets are relative to code-start 795682;
verified: every M_Sky blob head at `795682+Offset` starts with the same per-blob header pattern).

### Stages present (a) — VS×3 · PS×3 · CS×2, no HS/DS/GS

`Frequency` byte (UE `EShaderFrequency`: 0=VS, 1=HS, 2=DS, 3=PS, 4=GS, 5=CS) + signature strings:

| Entry | Freq | File offset | Size | Uncomp | DXBC@+ | DXIL@+ | Stage proof |
|---|---|---|---|---|---|---|---|
| 3147 | 0 VS | 5,898,387 | 5,997 | 7,940 | 58 | 311 | `TEXCOORD10_centroid`, `PRIMITIVE_ID`, `ViewSceneLocalVFCulling` |
| 3150 | 0 VS | 5,904,384 | 5,627 | 7,340 | 58 | 297 | same VS signature set; `Main` |
| 934 | 0 VS | 2,287,583 | 8,016 | 11,348 | 72 | — (no literal `DXIL` tag) | `MainVS`, `$Globals`, `LooseParmeters` (UE spelling), `VELOCITY_PREV_POS` |
| 3297 | 3 PS | 35,922,189 | 5,825 | 7,539 | 65 | 315 | ISG `SV_Position`/`IsFrontFace`, OSG `SV_Target`, `ViewMaterialScene` |
| 3299 | 3 PS | 35,946,214 | 5,961 | 7,663 | 65 | 355 | `SV_Target`, `MainPS`, `VELOCTY_PREV_POS` |
| 3300 | 3 PS | 35,952,175 | 6,233 | 8,211 | 65 | 336 | `SV_Target`, `MainPS` |
| 3296 | 5 CS | 35,908,739 | 13,450 | 16,742 | 101 | 224 | `MainCS`, `UERootConstants`, `SceneNaniteRasterMaterial` |
| 3298 | 5 CS | 35,928,014 | 18,200 | 24,167 | 111 | 232 | `Main`+`HASH`, `UERootConstants`, `SceneNaniteRasterMaterialShading` |

Shader hashes (from `ShaderHashes[entry]`): 3296 `25cd4a42…3483c`, 3147 `350cc693…97d04`,
934 `4637df27…7be5`, 3297 `8d75f41c…c55898`, 3298 `b5c7d4fd…fafbe2`, 3150 `c7d6c5a1…58a73`,
3299 `c94ac446…652fa8ac9`, 3300 `e07da7b4…53453`.

**The 2 CS entries are Nanite material-raster CS** (`SceneNaniteRasterMaterial*` strings), i.e.
engine material-CS companions included in every material map — not sky-graph compute. The sky
graph itself lives in the 3 PS variants.

Extraction (only M_Sky bytes): `/tmp/msky_extract/msky_entry<idx>.bin` (8 files) +
`/tmp/msky_extract/MANIFEST.txt` (offsets/sizes/SHA-256 prefixes recorded live).

### Bound resources / parameter names (b) — TERMINAL (names absent by construction)

- Archive-wide ASCII scan: `HorizonFalloff` = 0, `Horizon Falloff` = 0, `NoisePower` = 0,
  `Cloud speed` = 0, `Sun Radius` = 0, `M_Sky` = 0, `Zenith` = 0, `Overall` = 0, `Stars` = 0
  (128 MB archive). UTF-16LE scan of all 8 extracted blobs for
  `Horizon`/`HorizonFalloff`/`Falloff`/`Zenith`: **absent** (no hits).
- DXIL metadata strings present are cbuffer **group** names only: `$Globals`, `View`,
  `Material`, `Scene`, `ViewMaterialScene`, `UERootConstants`, `LooseParmeters` [sic],
  `dx.shaderModel`, `dx.controlflow.hints`. Per-parameter names are hashed into the
  `$Globals` cbuffer layout — UE SM6 material params carry no plaintext names in cooked code.
- Per-blob pre-DXBC headers (49–111 B before `DXBC` magic) are binary binding tables
  (identical tails across the 3 PS variants; count/small-enum fields, e.g. PS headers end
  `…00 01 00 02 02 03 04 04 06`) — no plaintext strings ≥3 chars in any M_Sky header.
- **`HorizonFalloff` uniform usage: UNDECIDABLE from payload.** Whether the cooked PS reads the
  authored `Horizon Falloff` scalar (default 3.0 per `M_Sky.json` CachedExpressionData,
  VERIFIED_EXACT in `_fresh_04`) via `$Globals` cannot be shown without DXIL disassembly.
  Prior conclusion stands: pow-shape / Overall multiplies inside the material undecidable.

### DXIL inspection (c) — strings/structure only; no decompiler invoked

Tools used: python3 structural scans + `strings`-equivalent regex over extracted blobs.
**No DXIL decompiler assumed or run** (`spirv-dis` present on host is SPIR-V, inapplicable;
`dxil-dis` absent; DXIL bitcode disassembly would need `dxc`/HLSL tooling — NOT invoked per brief).
Confirmed structurally: each blob = [UE per-shader header 49–111 B][DXBC container: `SFI0`
(ISG1/OSG1 signature chunks), `PSV0`, `HASH`, `DXIL` chunk with LLVM bitcode payload].
Entry 934 (VS) contains no literal `DXIL` tag in its 8,016 B (variant container) — recorded as-is.
`Size < UncompressedSize` for all 8 (compression accounting is entry-level; DXBC/SFI0/DXIL
plaintext + metadata strings are directly readable in the extracted bytes).

**Task 1 verdict:** payload RESOLVED (offline facts above); graph semantics + `HorizonFalloff`
usage TERMINAL — next step requires a DXIL disassembler pass over
`/tmp/msky_extract/msky_entry3297/3299/3300.bin` (PS trio), not more extractor runs.

---

## TASK 2 — StateTree function anchors (08-25 residue / F08-18): RESOLVED (class anchored) with TERMINAL tick-semantics leg

**Verdict: RESOLVED-anchor.** `UTATStateTreeAIComponent` is now address-anchored (registration
stub decompiled, class size `0x180`, ctor slot + base getter named). The 08-25 tick/trace
*semantics* leg stays TERMINAL (anchored class is the component registration, not the tick body;
see below). This upgrades F08-18's "no body anchored" status for the component class only.

### Anchor search table (offline, this pass, `TAT-Win64-Shipping.exe` 164,156,928 B; SHA-256 per `_fresh_closure_08.md` recorded value `a774ee8f…a65164`, not re-hashed this pass)

| Search | Result |
|---|---|
| UTF16LE `ATATStateTreeAIComponent` | 0 hits (class is `U…`, a component) |
| UTF16LE `StateTreeComponent` | 2 hits @file `0x7fb567a`, `0x7fb593a` → `UStateTreeComponent` name VA `0x147fb6278`, schema `UStateTreeComponentSchema` name VA `0x147fb6538` |
| UTF16LE `UTATStateTreeAIComponent` | 2 hits @file `0x80dc898` (VA `0x1480dd498`, referenced from descriptor `0x1480dd900`) + `0x80ed312` |
| UTF16LE `&UTATStateTreeAIComponent::_OnPawnChanged` | string VA `0x1480edf10`; RIP-relative LEA xref in `.text` @ `0x144f60e57` (offline scan) |
| ASCII `TATStateTree` | 170 hits (task/condition class-name table; no tick body) |
| ASCII `TickStateTree` | 1 hit = enum name `EStateTreeUpdatePhase::TickStateTree` (string only) |
| Descriptor `0x1480dd900` shape | `[+0]=namePtr 0x1480dd498, [+8]=0x14967fdf8, [+16]=0, [+24]=0, [+32]=0x144f4a150`; TEXT neighbours before it `0x1448c9710, 0x144ee9930, 0x144f4e600, 0x144f51e40` |
| Engine descriptors `0x147fb6520` / `0x147fb6730` | namePtr + `.data` global pattern matches; zero LEA xrefs offline |

### Single Ghidra invocation (verbatim record)

- Command (run from `/tmp/tat2_re_tools/ghidra_door`):
  `/usr/bin/time -v -o logs/finalevidence_time.log env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/finalevidence_inv1_stdout.log -postScript FinalEvidenceST.java > logs/finalevidence_inv1_shell.log 2>&1; echo "EXIT_STATUS:$?"`
- **Exit status: 0.** Wall clock **0:05.03**, maximum resident **714,640 kbytes** (≪ 8G cap).
  Script stdout: `FinalEvidenceST done -> …/logs/finalevidence_inv1.txt ok=6 fail=0`.
  Log summary: `decompOk=6 decompFail=0 distinct=6 budget=12`.
- Decompiled (6/12 budget; 6 slots intentionally unspent — no further anchor candidate exists
  without chasing ctor slots, which per v3 precedent store no values):
  1. **`FUN_144f60df0`** (399 B, contains LEA site `0x144f60e57`): `_OnPawnChanged` handler —
     resolves method name via `wcsstr(L"&UTATStateTreeAIComponent::_OnPawnChanged",L"::")`,
     inserts `(this, name)` pair into a map at `param+0x2f0/0x2d8` (TMap insert via
     `FUN_14130c900`). Proves `UTATStateTreeAIComponent` method-binding machinery; not a tick body.
  2. `FUN_1448c9710` (47 B lazy-init stub), 3. `FUN_144f4e600` (47 B lazy-init stub,
     `&PTR_FUN_1480dd6e0` adjacent to descriptor), 4. `FUN_144ee9930` (47 B, `/Script/TAT`
     package getter — re-confirm of known stub).
  5. **`FUN_144f51e40`** (174 B) — **registration stub**:
     `FUN_1412243b0(L"/Script/TAT", L"TATStateTreeAIComponent", &DAT_14967fdf8, FUN_144f6cc60, 0x180, 8, 0x10000004, 0, L"Engine", FUN_144f5b6e0, …)`
     → class size **`0x180`**, ctor slot **`FUN_144f6cc60`**, base getter **`FUN_144f5b6e0`**
     (offline byte check: `FUN_144f6cc60` starts `48 83 ec 28 e8 d751feff…` = lazy-init/registration
     shape; v3 precedent says such slots store no field defaults — body NOT decompiled, budget held).
  6. `FUN_144f4a150` (174 B) — unrelated sibling registration
     (`ConsiderationInput_StimInstigatorTeamAttitudeComparison`, size `0x30`) — descriptor-neighbour
     control proving the neighbour table interleaves classes.
- Xrefs (record-only): name `0x1480dd498` ← DATA `0x1480dd900` only; descriptor `0x1480dd900`
  ← none; `_OnPawnChanged` string ← `0x144f60e57` (code); engine names ← DATA descriptors only.
- No new full analysis: `-noanalysis -readOnly` against shared `DoorProject`; nothing saved.

### Residual (TERMINAL)

Tick/trace *semantics* (interpreter decisions, `EStateTreeUpdatePhase::TickStateTree` body,
task `EnterState` bodies e.g. `FTATStateTreeTaskApplyGameplayEffect::EnterState` strings) remain
unanchored — they live in engine `StateTreeModule` bodies / BP bytecode, not in the TAT component
registration. StateTree stays shadow-only (PORT_DECISION #442). Do not re-run this anchor search;
future named pass target would be the `FUN_144f6cc60` ctor slot / engine tick bodies only.

---

## TASK 3 — Remaining KF views: 16/16 frames viewed this pass; 0 tickets closed by pixels

**Explicit list first** (frames cited by still-open 02/03 tickets in
`docs/re_validation/_fresh_02_ui_hud.md` + `docs/re_validation/_fresh_03_den.md` that closure files
mark pixel-unviewed). Prior closure accounting (`_fresh_closure_08.md` §KF: KF001/KF002/KF010/KF083/
KF105 viewed; `_fresh_closure_08_v2.md` §KF: KF004/KF005/KF007/KF010/KF016/KF017/KF029 viewed + KF083/
KF001/KF002/KF105/KF024 doc-accounted) is preserved; the 22 doc-accounted frames were NOT re-listed
as unviewed. Machine-derived cited set this pass: 02-cited 16 frames, 03-cited 6 frames; minus
closure-named-viewed (KF001, KF002-via-02-48-leg, KF004, KF005, KF007, KF010, KF016, KF017, KF029,
KF083, KF105) leaves **16 frames** (all exist on disk, sizes 32–132 KB). All 16 viewed this pass via
the read tool (full paths). Per-frame pixel verdicts:

| Frame (full path: `docs/reference/clip_20261203_steam_full/clean/<name>`) | Pixel verdict (this pass) | Ticket(s) |
|---|---|---|
| `KF003_00m04s_loading1.jpg` | Main menu (THICK AS THIEVES + PLAY/SETTINGS/CREDITS/QUIT), PLAY focused teal with pad Ⓐ glyph; magenta neon street. NOT a loading screen (filename mismatch). | 02-47 pad-glyph leg CONFIRMED (focused PLAY carries Ⓐ + teal); 02-48 menu-direct corroborated |
| `KF006_00m20s_den_trunk_chalice.jpg` | Den trunk corner: green hippo figurine + faceted glowing crystal on stacked trunks simultaneously; prompt `X CHANGE DECORATION`; player card top-right. No chalice. | 03 pedestal/03-33 leg CONFIRMED (hippo+crystal / CHANGE DECORATION; filename `chalice` wrong) |
| `KF008_00m30s_map_table_find_coop.jpg` | Map table wide: lit gooseneck desk lamp, parchment map, two tokens, bust right; prompt `X TURN OFF`. NOT a find-coop screen. | 03-35/03-15 CONFIRMED (desk-lamp TURN OFF; co-op screen is KF009); 02-18 leg CONFIRMED (no IP/host row in frame) |
| `KF024_02m45s_wardrobe_calling_card.jpg` | WARDROBE screen: Spider/Chameleon portraits (`LB`/`RB`, `BACK B`), loadout tiles (3rd empty outline), Magic Calling Card LOCKED detail. No centre interact prompt. | 02-57 CONFIRMED (no prompt pixels; proves nothing about prompts); 02-60 empty-slot-3 corroborated |
| `KF026_03m00s_settings_video.jpg` | Settings VIDEO tab (Display Monitor/Windowed/1920×1440/V-Sync/FPS Limit/Motion Blur/FoV 85; Graphics Quality Custom/Res Scale 42/Low/Low/Medium). Tabs + section heads only, NO modal title. | 02-50 CONFIRMED (no modal title over settings) |
| `KF027_03m10s_settings_audio.jpg` | Settings AUDIO tab (Volume: Master 14 / Music 4 / SFX 100 / Dialogue 100 sliders). NO modal title. | 02-50 CONFIRMED |
| `KF028_03m18s_den_pause_menu.jpg` | Settings VIDEO tab again (same Display/Graphics Quality content, `B BACK`); NO pause buttons, NO version footer visible. Filename mismatch (NOT pause). | 02-75 CONFIRMED (KF028 ≠ pause; true pause is KF107) |
| `KF030_03m25s_mission_prep_vault_heist.jpg` | Mission prep: all three left cards visible at once (Location CONSTABLES' GUILDHALL + art/flavour, Mission Vault Heist + `Time Limit: 120 minutes`, Contract `Contract Inactive`); header MISSION PREPARATION, Mode Solo / Difficulty Novice; `X READY`/`B BACK` bottom-right; NO READY nameplate at rest. | 02-01 CONFIRMED (fixed stack all-visible; authored shape); 02-02 sub-leg CONFIRMED (READY nameplate absent at rest); 03-38 inactive-text CONFIRMED |
| `KF031_03m30s_mission_prep_countdown.jpg` | Prep countdown: header `MISSION STARTING IN 5…`, green `READY` nameplate appears above `Johnny Cipher`, prompt flips to `X UNREADY`. | 02-02 sub-leg CONFIRMED (READY only in countdown) |
| `KF032_03m35s_loading2.jpg` | Loading screen: pale ring spinner centre above `LOADING...`, gold THICK AS THIEVES logo bottom-centre, dark rooftops artwork. | 02-49 CONFIRMED (spinner + LOADING... + gold logo; matches authored 240px/color description qualitatively) |
| `KF037_04m20s_map_first_floor.jpg` | Angled parchment map overlay over live world (Guildhall gate): clock `119:28`, right rail `AUTO → CONSTABLES' GUILDHALL → ROOFTOP → SECOND FLOOR → FIRST FLOOR → BASEMENT`, footer `FLIP BETWEEN MAP AND CLUES RT`, minimap compass bottom-centre, `MAP RB [HOLD] PING MENU` bottom-left. | 02-54 CONFIRMED (angled parchment, rail order, RT flip footer, clock); presentation-deviation leg stands |
| `KF056_08m55s_death1_respawned.jpg` | First-person respawn: `Johnny Cipher has respawned` banner with small left glyph (sprite not certifiable at this size), `[HOLD] CRANK RT` / `LAUNCH RT` prompts bottom-right. | 02-44 text leg CONFIRMED qualitatively (respawn banner text); per-row icon identity TERMINAL (glyph too small — prior downgrade stands) |
| `KF070_13m30s_death2_respawn_house.jpg` | Mission respawn: `Johnny Cipher has respawned` banner, green house-outline safe-room marker with `RT CRANK` prompt, Warburg Effigy mission HUD. NOT Den spawn. | 03-27/03-28 legs CONFIRMED (KF070 = mission safe-room respawn; never cite as Den evidence) |
| `KF100_35m20s_death5_loot_dropped.jpg` | Death scene: stacked toast lines `Johnny Cipher dropp…` ×2 (chalice/goblet glyphs) + `Quest objective is no…` (diamond glyph), truncated at right edge; `[HOLD] RESPAWN` prompt; corpse + dropped loot below. | 02-44/02-37 text legs CONFIRMED qualitatively (loot-dropped/objective lines legible, clipped at right edge); icon sprite identity TERMINAL |
| `KF104_37m16s_mission_success_haul_4635.jpg` | MISSION SUCCESS: `+£1,000` reward; ILL-GOTTEN GAINS rows Cash in Hand £2,845 / Stashed Cash £790; footer `Total Haul: £4,635` then `Your Total Assets: £25,910`. | 02-58 CONFIRMED (shipped order TotalHaul→TotalAssets; £4,635 arithmetic) |
| `KF107_37m34s_pause_menu_148559.jpg` | True pause menu: RESUME / SETTINGS / RETURN TO MAIN MENU / QUIT TO DESKTOP; footer bottom-left `1.5.148559` only. NO Den row, NO Block Player. | 02-22/02-23/02-24 CONFIRMED (labels, RETURN TO MAIN MENU present, Den absent, build-only footer) |

**Outcome:** 16/16 viewed, **0 tickets closed by pixels** — every frame corroborates its prior
direction; open legs exercise code paths stills cannot reach (runtime collapse 02-01, DT tie-break
02-14/02-16 cite JSON not frames, desk-strength-100/DecoMgr cite CDO). No filename relabels applied
(this file is sole write); mismatches recorded above for index owners: KF003/KF006/KF008/KF028
filenames misdescribe content.

---

## Invocation record (complete) + counts

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **Ghidra:** exactly ONE invocation this pass (command + exit 0 + wall 0:05.03 + max-rss 714,640 KB
  + `ok=6 fail=0`, budget 12) — see Task 2. Task 1 used **zero** Ghidra (offline python + CUE4Parse
  source read only). No full analysis run; shared project `DoorProject.gpr` read-only throughout.
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence.md` (this file).
  Scratch (untracked, `/tmp`): `msky_extract/{msky_entry*,MANIFEST.txt,e2.raw}` +
  `ghidra_door/{scripts/FinalEvidenceST.java(+class),logs/finalevidence_*}`. Zero `make`/Godot/gate
  runs; zero game-code edits; zero data regeneration.
- **Per-task verdicts:** Task 1 RESOLVED-payload / TERMINAL-names+semantics (04-50 payload leg closed);
  Task 2 RESOLVED-anchor / TERMINAL-tick-semantics (F08-18/08-25 anchor closed); Task 3 16/16 viewed,
  0 closed. Net evidence upgrades: +1 (M_Sky payload located+extracted), +1 (UTATStateTreeAIComponent
  anchored), +0 tickets closed by pixels.
