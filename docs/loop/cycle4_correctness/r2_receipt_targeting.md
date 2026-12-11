# R2 receipt — StateTree targeting considerations (R-17 closer attempt)

- Date/HEAD: 2026-12-11, `08415d5be2cd026fb71a4283727881a4447882e6` (working tree dirty from other lanes; untouched).
- Binary (read-only, static): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (156.6 MiB), PE imagebase `0x140000000`: `.text` VA `0x140001000` size `0x6fa1000`; `.rdata` VA `0x146fa2000` size `0x21d0000`; `.data` VA `0x149172000`.
- Tools: `r2`/`rabin2` 6.2.6 (`r2 -v` verbatim above). Commands used: targeted `izz`, `axt`, `pd`/`pdf`-style linear disassembly, plus raw qword/LEA scans of the same file. **No `aaa`/`AAA`**: one `aa`+`afl` attempt timed out at 120 s with no symbol hits (binary is stripped of per-function names for these classes; only 691 exported symbols, none matching `TargetingConsideration`/`StateTree`).
- Scope note: `axt` on every targeting string VA returned **zero hits** and a raw `.text` LEA scan found **no RIP-relative references** to `UTATStateTreeTargetingConsiderationInput_Distance` (`0x1480aa850`), `_IsAttitude` (`0x1480a9720`), `_MatchesTagQuery` (`0x1480ab400`), `UTATStateTreeTargetingConsiderations` class name (`0x1480a6e70`), base input (`0x1480a7d50`), or `GetBestTargetForTargetingGroup` (`0x1480adc40`) — the sole exception is the `PathDistance` sibling name at `0x144f1d046` inside a registration constructor. This is the normal UE5 reflection pattern (registration is data-table driven via `Z_Construct_UClass`/`ConstructUClass`), **not** evidence the classes are unreferenced.

## What the binary proves (registration layer)

Each input class is a real reflected `UClass` under `/Script/TAT`, constructed by a generated `Z_Construct_UClass_<Class>` body. The three registrations in question:

| Class (name string VA) | `UClass*` private var | Construct fn (VA) | `FClassParams` (VA) | Properties registered (name-string VA → struct → **field offset**) |
|---|---|---|---|---|
| `UTATStateTreeTargetingConsiderationInput_Distance` `0x1480aa850` | `0x14967e3a0` | `0x144f1d000` | `0x1480ab070` | `MinDistance` `0x147b13a58` → `0x1480aa8f0` → `0x2c0001` ⇒ **offset `0x28`, float**; `MaxDistance` `0x147536eb8` → `0x1480aa8b8` → `0x280001` ⇒ **offset `0x2c`, float** (both `FPropertyParamsBase` size field `0xa`, flags dword `0x00100001`, `FNumericPropertyParams` tail `0x45`) |
| `UTATStateTreeTargetingConsiderationInput_IsAttitude` `0x1480a9720` | (in `0x14967e*` block) | (sibling ctor in `0x144f11f40`/`0x144f1cbc0` pair) | — | `TargetAttitude` `0x147d9d730` → `0x1480a97d0` → `0x0000001e` ⇒ **offset `0x30`**, size `0x45`?? (recorded verbatim: size dword at struct `+0x18` = `0x000000450000001e`, i.e. enum-sized slot at `0x30`; next-pointer chain `+0x38→0x1447d4240`, `+0x40→` UnderlyingType prop `0x1480a9790`, `+0x48→` self `0x1480a97d0`) |
| `UTATStateTreeTargetingConsiderationInput_MatchesTagQuery` `0x1480ab400` | (in `0x14967e*` block) | ctor pair `0x144f11c90`/`0x144f1d520` | — | `TagQuery` `0x14762df08` → `0x1480ab480` → `0x00000019` ⇒ **offset `0x28`**, size `0x40` (64-byte `FGameplayTagQuery`) |

`Z_Construct_UClass_UTATStateTreeTargetingConsiderationInput_Distance` @ **`0x144f1d000`** (disassembled with `pd 80`): lazy-init guard on `qword [0x14967e3a0]`; builds the params on-stack (`/Script/TAT`, class-name string, CDO ctor `0x140f814e0` slot, `0x141199490`, `0x144f1cd90`, `0x144f22140`, `Engine`, zeroed vtable-ish slots, stack args `0x10000000`/`8`/`0`) and calls `0x1412243b0` (`ConstructUClass`). This is registration only — it never reads `MaxDistance`/`MinDistance`.

Scoring entry registration also exists: `GetBestTargetForTargetingGroup` `UFunctionParams` at `0x1480ae898` → exec wrapper `0x144f14b30` (sibling `OnActorKnowledgeRemoved` `0x144f14d10`, `OnStimAdded` `0x144f148f0`), owned by the class whose params follow at `0x1480ae0c0` (`UTATActionNodeComponent_IncorrectObjectState`) / `0x1480ae1e0` (`UTATAIReactionCoordinatorSubsystem`, params `0x14967e5c8`). Header path string for the base input: `C:\jenkins\tat-release\TAT\Plugins\OSEAI\Source\OSEAI\Public\AI\Utility\ConsiderationInput.h` @ `0x147e68ae0` — the targeting inputs are OSEAI-plugin classes, consistent with `UConsiderationInput::GetValue` @ `0x147e68a98`.

## Per-field verdicts

### `MaxDistance` — **UNRESOLVED** (registration-proven; evaluation body not isolated)
- Binary: reflected `FFloatProperty` on `…Input_Distance`, **field offset `0x2c`** (struct `0x1480aa8b8`, name `0x147536eb8`), sibling `MinDistance` at **`0x28`** (struct `0x1480aa8f0`) — `MinDistance` appears **nowhere in the extracted DA data**, so shipped DAs rely on the CDO default for the lower bound.
- Data: set in 6 of 9 DAs (`ClueGiveablePlayer` 1500, `ForcedAgroActors` 1000, `Guard` 5000, `PlayerTool` 10000, `Projectiles` 1000, `UnconciousNPC` 10000; `HostileActor`/`SuspiciousActor`/`IncorrectOrBrokenActor` use no Distance input).
- Evaluation: **not isolated.** A `.text` scan for `movss [rcx+0x28]`/`[rcx+0x2c]` found only 3 close pairs (`0x141ce1c5d`, `0x141f8f1aa`, `0x14446a4b5`), all in unrelated float-array/clamp code (parents store 6-wide `[rcx+0x28..0x40]` vectors) — none is the Distance `GetValue` override. The override is a **virtual** on the Distance class CDO vtable; no RTTI type names survive (`?AVUTATStateTreeTargetingConsiderationInput_*` searches: 0 hits), so the vtable cannot be named from strings alone.
- **Exact closer:** Ghidra pass on `Z_Construct_UClass_…_Distance` @ `0x144f1d000` → resolve the CDO vtable written by `ConstructUClass` call @ `0x1412243b0` (params @ `0x1480ab070`), then decompile the virtual override (base-class contract `UConsiderationInput::GetValue`, header @ `0x147e68ae0`) and confirm the reads `[this+0x28]`/`[this+0x2c]` against the context distance. Expected shape (unproven): boolean `MinDistance <= dist <= MaxDistance` fed through the authored `ResponseCurve` (`RC_BoolIsTrue` in every DA) — the *equation* (clamp vs. bool gate vs. normalized falloff) is exactly what remains open.

### `TargetAttitude` — **UNRESOLVED** (registration-proven; evaluation body not isolated)
- Binary: reflected enum property on `…Input_IsAttitude`, **field offset `0x30`** (struct `0x1480a97d0`, name `0x147d9d730`; a second `TargetAttitude` name-pointer exists at `0x147d9c9e0`, belonging to the unrelated `UConsiderationInput_TargetAttitudeComparison` OSEAI class).
- Data: set in 2 DAs — `HostileActor` and `UnconciousNPC`, both `EOSETeamAttitude::Hostile`.
- Evaluation: **not isolated** (same vtable problem; the `+0x38` qword `0x1447d4240` in its property struct is a function pointer in the registration tail, not identified as the evaluator).
- **Exact closer:** same Ghidra vtable pass on `…Input_IsAttitude` (ctor pair `0x144f11f40`/`0x144f1cbc0`); confirm `[this+0x30]` compared against the target-context team attitude (`EOSETeamAttitude`), presumably equality → bool → `RC_BoolIsTrue`.

### `TagQuery` — **UNRESOLVED** (registration-proven; evaluation body not isolated)
- Binary: reflected `FGameplayTagQuery` on `…Input_MatchesTagQuery`, **field offset `0x28`**, 64-byte slot (struct `0x1480ab480`, name `0x14762df08`). The sibling `…Input_CheckUtilityTargetingGroup` carries a `TagQuery` too (data-side: 3 DAs).
- Data: 11 `TagQuery` properties across the 9 DAs (dictionary + token-stream + `AutoDescription` preserved verbatim in the dumps); two `TagQuery` inputs in `HostileActor`/`SuspiciousActor`/`UnconciousNPC` pair ANY/NONE semantics via the token stream.
- Evaluation: **not isolated.** Generic engine helper exists (`DoesContainerMatchTagQuery` @ `0x14762df18`, `IsTagQueryEmpty` @ `0x14762ed60`) but the targeting override that calls it with `[this+0x28]` was not sliced by r2 within budget.
- **Exact closer:** same vtable pass on `…Input_MatchesTagQuery` (ctor pair `0x144f11c90`/`0x144f1d520`); confirm `MatchesGameplayTagQuery([this+0x28], targetTags)`.

**None of the three fields is DATA-ONLY-DEAD on binary evidence:** all three are live reflected properties with concrete field offsets on live `/Script/TAT` classes, and the consuming task (`Add Targeting Groups` / `GetBestTargetForTargetingGroup`, exec `0x144f14b30`) is registered. What is *not* proven by this pass is the scoring equation inside each virtual evaluator — hence UNRESOLVED, not CONSUMED-BY-BINARY. (A `DATA-ONLY-DEAD` verdict would require showing the CDO property offsets are never read by any `.text` code; the vtable-mediated read path defeats that negative claim at this slice depth.)

## Data cross-check (extracted DA JSON vs binary)

Fields present in `extracted/json/AI/StateTrees/Targeting/DA_TargetingConsideration_*.json` (9 files): `MaxDistance` ×6, `TargetAttitude` ×2, `TagQuery` ×11 (+ `QueryToRun` ×1 on `HasIndividualKnowledgeOfTarget`, `CollisionProfile` ×1, `Trait` ×1, `ComparisonMethod`/`DetectionLevel` ×5), each consideration wiring `Enabled`/`Input`/`ResponseCurve` (`RC_BoolIsTrue`/`RC_BoolIsFalse`)/`EvaluationCondition` (`AlwaysEvaluate` ×35, `IgnoreIfCurrentTarget` ×1), DA-level `TargetingTag` + `TargetType` (`Players` only where authored). Binary-only field with no data presence: **`MinDistance`** (offset `0x28`, CDO default). No data field lacked a binary registration.

## Port cross-check (HEAD `08415d5b`)

- Producer **does** carry the fields: `tools/parse_state_tree.py:945` collects `TargetingConsiderationInput` exports into `targeting_considerations` (9 entries, inputs + verbatim `properties` incl. `MaxDistance`/`TargetAttitude`/`TagQuery`); `tools/check_logic_data.py:1354` asserts the count. `game/data/generated/gameplay/guard_behavior.json` top-level key `targeting_considerations` holds all 9 (verified by parse).
- Producer **drops** the consideration wiring: each entry has only `{kind,name,package,asset,inputs}` — no `Considerations[]` (`Enabled`/`ResponseCurve`/`EvaluationCondition`), no `TargetingTag`/`TargetType`. Even a port interpreter that wanted to score could not reproduce the shipped weighting from this payload alone.
- Consumer **never reads them**: `grep -rn 'targeting_considerations' game/src/` → **0 hits**; `game/src/ai/statetree/interpreter.gd` (1136 lines) → **0 hits** for `targeting|consideration|MaxDistance|TagQuery|Attitude` (verified; the only `max_distance` hits in `game/src/` are audio/xray/perf systems). R-17's REFUTED disposition stands at the port layer regardless of the binary equation.
- Port implication: closing R-17 needs (a) the Ghidra equation above, (b) producer preservation of the `Considerations[]` wiring, and (c) an interpreter consumption path — in that order; (b) is blocked on (a) only for the scoring semantics, not for carrying the data.

## Commands (repro)

```
rabin2 -S/-z/-E TAT-Win64-Shipping.exe            # sections; TargetingConsideration strings; no matching exports
r2 -q -c 'izz~TargetingConsideration|MaxDistance|TargetAttitude|TagQuery' TAT-Win64-Shipping.exe
r2 -q -e bin.relocs.apply=true -c 'axt <string VA>' …   # 0 hits for all six targeting strings
r2 -q -c 'pd 80 @ 0x144f1d000' …                  # Z_Construct_UClass_…_Distance
python3  # qword dumps @ 0x1480aa8b8/0x1480aa8f0/0x1480a97d0/0x1480ab480; LEA scan; movss-pair scan
grep -rn 'targeting_considerations' game/src/    # 0 hits (port consumption)
```
