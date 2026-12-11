# Steam-runtime tracing round 2 (user-authorized; user played, agent monitored)

Round-1 findings in `_fresh_runtime_tracing.md` (UE4SS stall, hearing impl
`FUN_144f38f20`, threshold ~1.01e-8). This round: offline descriptor walk,
glyph-impl identification, in-mission breakpoint harvest, stack sampling.

## Offline descriptor walk (exe file, no runtime)

`{NamePtr, FuncPtr}` registrar pairs read from the shipped exe:
- `GetKeyTextForInputAction` @VA `0x147df3c58` → exec **`0x144808040`** (744 B)
- `GetKeyTextForActionMappingName` → exec `0x144807d80` (691 B)
- `GetKeysForInputAction` → exec `0x144808330`
Decompiled (1 readOnly invocation): both text execs unpack the frame then run
the lookup in helpers — the BP-visible deciding function for 02-14 is
`0x144808040` (`OSEInputFunctionLibrary:GetKeyTextForInputAction`).

## Live harvest (GDB, FIFO-controlled, user in Den→Guildhall mission)

Thread-event stops freeze the game during level loads (Wine thread churn);
handled by detaching during loads and re-attaching settled, plus
`handle SIGSTOP nostop noprint pass`. Final clean harvest:

| Session | Hearing hits | Loudness split | Glyph exec hits |
|---|---|---|---|
| trace4 (Den+mission load) | 62 | 1.5×42, 1.0×13, 0.0×7 | **36** @`0x144808040` |
| trace5 (in-mission) | 26 | 1.5×17, 1.0×9 | 0 (widgets cached; no new prompt types) |

- Glyph exec fires in bursts at HUD construction (36 hits during
  Den→mission transition), then never again for cached widgets — Den
  prompts clicked post-attach produced 0 calls (texts resolved at
  construction). Result-text capture via `finish` produced 0 captures
  (no fresh calls in trace5 window); Enter-winner text itself not captured.
- Hearing: cumulative round-1+2 = 201 hits; Loudness ∈ {0.0 (gated), 1.0, 1.5}
  only. Emission model confirmed again: caller-supplied, no attenuation.

## StateTree tick stack-sampling — inconclusive

12 attach/sample cycles × all-thread `bt 1` during post-takedown play:
1644 frame-0s, dominated by libc idle waits; **0 frames** in StateTree
ranges (`0x144f4*`, `0x144f5*`, `0x144c3*`). Guards were not actively
ticking StateTree at sample moments (area cleared/idle). F08-18/25 remain
permanent; a conclusive sample needs active guard AI in frame.

## Session hygiene

GDB detached cleanly at every stage (attach-probe verified free); game
thread healthy throughout (`S`/`R`, CPU advancing). No UE4SS installed
this round (game dir verified clean before launch).

## Car-alarm addendum (same session)

User triggered a car-alarm interaction near guards with breakpoints armed:
10 further impl hits (1.5 x5, 0.0 x4, 1.0 x1), glyph 0. Cumulative hearing
harvest across both sessions: **211 hits**, Loudness values only
{0.0 (gated), 1.0, 1.5}. No new explicit-loudness tier observed from the
alarm in this window. GDB detached clean afterwards (attach-probe verified).

## Alert/kill addendum (StateTree exec breakpoints)

Breakpoints on the evidence12-anchored execs `SendStateTreeEvent`
(0x144c44d80) and `GetStateTreeRunStatus` (0x144c44d30) plus hearing impl,
armed through full-alert → guard-kill → respawn: **0 hits on all three**.
Native StateTree transitions in this build do not route through those BP
exec wrappers during combat; stack-sampling likewise caught 0 ST-range
frames in 2466 total samples. F08-18/25 tick legs remain permanent —
the tick/eval path is internal native dispatch with no observable
exec-level or sampled-frame signature at this instrumentation depth.
