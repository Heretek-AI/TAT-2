# 061 — Mission controller orchestration & phase wiring parity audit

Date: 2026-12-11 · Read-only except this report. Sources: ROSTER, r2wave INDEX/LEDGER,
TAT.hpp + TAT_enums.hpp + BP dumps, `game/src/missions/mission_controller.gd` (8,035 L),
`game/src/core/game_state.gd`, `game_data.gd`, `hud.gd`, `escape_gate.gd`, footage frames in
`/tmp/opencode/parity-audit/agent_061/frames/` (f_<sec>.jpg, video 2255.75 s).

## Census

- `mission_controller.gd`: **186 funcs, 36 `## Steam:`-anchored / 150 `## Port-only:`**
  (contiguous preceding comment block rule). No shipped `ATATMissionController` exists in
  TAT.hpp — the port controller is an invented orchestrator replacing shipped
  ATATGameMode + ATATGameState + MapVariationMgr + EscapePoint authority + QuestGraph.nodes.
- r2wave: grep `ATATGameState|AuthorityStartEndgame|MatchPhase` over all 100 shards → **0 hits**.
  Targeted r2 (`timeout 120 r2 -q -c 'aa; izz~ATATGameState'`) returned empty, exit 0 —
  inconclusive (UTF-16 strings invisible to izz, INDEX:64-66). No native VA for any phase
  function is established. All native phase bodies below are **STILL_UNVERIFIED**.

## Shipped phase model (dump-proven shapes only)

- `ETATMatchPhase { Unstarted=0, Main=1, Endgame=2, MAX=3 }` (`TAT_enums.hpp:653-657`) — no "resolved".
- `FTATReplicatedMatchPhase { Phase; float duration; float EndAt }` (`TAT.hpp:2462-2469`),
  stored at `ATATGameState._matchPhase 0x434` with `_matchDuration 0x444`,
  `_maxTimeInSecondsBeforeStartingMatchTimer 0x430` (=30.0 on the BP CDO,
  `extracted/json/Core/BP_TATGameState.json`), `_mapSeed 0x440`, `_playerHasEscapedWithMatchObjective 0x448`.
- Delegates: `OnPhaseChanged 0x398`, `OnPhaseTimerChanged 0x388`, `OnGameFrozenChanged 0x378`,
  `OnPlayerEscapedWithMatchObjective 0x3D0` (`TAT.hpp:5028-5048`); methods incl.
  `AuthorityStartEndgame(ETATEndgameReason)`, `_OnRep_MatchPhase`, `GetTimeLeftInPhase`,
  `GetCurrentPhase*`, `GetTotalMatchDuration` (`TAT.hpp:5061-5085`).
- `ETATEndgameReason { Mission=0, Timer=1, Loot=2 }` (`TAT_enums.hpp:388-392`).
- `BP_EscapePoint._AuthorityOnMatchTimerUpdated(ETATMatchPhase)` (`TAT.hpp:4952`) — escape
  gates are phase-driven server-side; body STILL_UNVERIFIED.
- `BPUI_MissionTimeRemaining`: `invisibleUntilEndgame`, `bEndgameMatchTimerStarted`,
  5m/1m/10s audio events, `OnPhaseChanged` (`BPUI_MissionTimeRemaining.hpp`) — the shipped
  countdown widget is **endgame-only**.
- Hub is a separate class: `ATATThievesDenGameState` (`TAT.hpp:6337`) with
  `ETATThievesDenScreen`; `ATATHubGameState` (`TAT.hpp:5202`) separate lobby state.

## Port wiring (mission_controller.gd unless noted)

Boot: `_ready:288` → `_connect_coop_listener:333`, `GameState.objective_completed.connect(_on_objective_completed):321-323`,
then `start_contract(order):324`. `start_contract:1187` order: `GameState.reset_run:1218`
(game_state.gd:404; sets `state="playing"`, `phase=PHASE_MAIN`, seed, zeroes clock/objectives)
→ PersonalQuest.on_deploy → scene-variant selection → `_setup_mission_objectives:1290`
(defined :3869; loot_amount/set/single via DT_LootInfo_Quest + mission plan) →
`_apply_run_clock:1291` (:1601) → LoadingScreen → `load_sublevels_async/sync` →
`_spawn_player:1444` → swinging doors → guards/loot/clues/personal/`_spawn_escape:1501`/
devices → `hud.set_contract_info:1513` → `finish_loading:1516` → audio beds/music/VO →
`_trigger_mission_start_letter:1539` → `mission_ready.emit:1560` → nav await **after** ready (:1565).

Phase tick: `_process:7006` — only when `state=="playing"`. MAIN: letter-grace pause, else
`elapsed_sec += delta`, expiry → `_on_time_expired:7978`; plus poll safety-net
`are_all_objectives_complete() → _start_endgame:7042`. ENDGAME: `endgame_elapsed += delta`,
expiry → `_on_door_collapsed:7461` (collapses gates → `_finish_run("timeout", DOOR_COLLAPSED)`),
and `_rearm_escape_gates():7057` every frame. Respawn ticks run before phase ticks (:7025).

Transitions: `GameState.begin_endgame` (game_state.gd:768; MAIN-only, idempotent, emits
`phase_changed`) ← `_on_objective_completed:7143` (signal) or poll (:7043); `_start_endgame:7188`
activates every escape marker (:7197) and clears letter grace. Extraction:
`escape_gate.extracted → _on_escape_gate_extracted:7259` (ENDGAME-only, expired-gate guard,
client → host `request_run_resolved("escape")`) → single finisher `_finish_run:7287`
(bank once via `_payout_applied`, `state = victory|escaped|failed`, `resolve_phase()`,
hud result, host broadcast). Timeout/downed: `_on_time_expired:7978`,
`_enter_respawn_loop:7561` (never finishes run; drops carried loot :7574).
Co-op: `_on_coop_run_request:398` (host only), `_on_coop_run_resolved:418` (client applies
banked record), `_on_coop_connection_lost:362` settle-as-capture — self-labelled
STILL_UNVERIFIED (:351-359, cites declaration-only `AuthorityOnEarlyDisconnect`).

Clock sources (`_apply_run_clock:1601` + game_data.gd:1121): main = mission-row
MatchDurationsByDifficulty else map row; endgame precedence KF13 briefing override (1200 s)
> ladder [1200/600/300] > QG EndgameDuration (480/300) > 480 s fallback (asserted alias
`ENDGAME_FALLBACK_SEC`, :1639). Thieves Den: both limits 0, phase MAIN (:1602-1615).
HUD: `door_warning_text` endgame-only (hud.gd:5510), but main phase also appends
`(%s)` countdown (hud.gd:5417-5420).

## Footage mission flow (sampled frames, /tmp/opencode/parity-audit/agent_061/)

- 0:00 menu (`PLAY/SETTINGS/CREDITS/QUIT`); 1:00 Den hub desk — no objective row, no clock.
- 20:00 (f_1200): MAIN — `£745`, `Mission: Steal Warburg Effigy`, **no countdown, no exit banner**.
- 32:30 (f_1950): still MAIN — `£1,355`, diamond objective marker 17 m.
- 34:10 (f_2050): ENDGAME — `£4,855`, `Find the exit and escape with your loot!`,
  `2ND FLOOR EXIT 19:47`. Transition occurred in (1950, 2050]; exact frame not sampled.
- 35:00 (f_2100): `18:57`; 35:50 (f_2150): `£0` after KO loot-drop, both
  `Mission: Steal Warburg Effigy` **and** `An exit has opened. Get out while you can!` +
  `2ND FLOOR EXIT 18:07`; 36:40 (f_2200): re-collected `£2,845`, `17:17`.
- 37:20 (f_2240): `MISSION SUCCESS!`, XP breakdown `Getaway Successful 100`, Major Loot 0.

## Findings

1. **MATCH — two-phase shape.** Port MAIN→ENDGAME→resolved mirrors shipped
   Unstarted/Main/Endgame + AuthorityStartEndgame; endgame window ≈20:00 at default
   difficulty in footage (19:47 at f_2050) matches KF13/ladder 1200 s, not QG 300 s.
2. **DIVERGENCE — main-phase countdown display.** Shipped timer widget is
   `invisibleUntilEndgame` and footage MAIN shows no MM:SS; port HUD appends `(MM:SS)`
   in MAIN (hud.gd:5419). Port-only display behaviour, unanchored.
3. **DIVERGENCE (minor) — "resolved" phase.** Port adds `PHASE_RESOLVED` (game_state.gd:36,793);
   shipped enum MAX=3 has no resolved value. Run outcome lives in port `state`
   (victory/escaped/failed :7366-7371) — a second, port-only axis beside `phase`.
4. **STILL_UNVERIFIED — endgame trigger mapping.** Port `_start_endgame("objective_complete")`
   collapses shipped reasons Mission/Timer/Loot into one string; a loot-goal completion
   (`are_all_objectives_complete` includes `loot_goal`, game_state.gd:1072) emits the same
   `objective_complete`, never `Loot`. Native trigger conditions unknown (no r2 VA).
5. **WEAK ANCHOR — `_on_objective_completed:7141`** cites `OnPlayerEscapedWithMatchObjective`
   (escape-with-objective delegate) for an objective-complete→endgame transition; only
   `AuthorityStartEndgame:5077` is apt. `_rearm_escape_gates:7155` cites AuthorityStartEndgame
   for a 240 s re-arm cycle — the shipped `_AuthorityOnMatchTimerUpdated(Phase)` (:4952) is the
   real consumer and its body is STILL_UNVERIFIED; re-arm is a port assumption, though footage
   shows the exit usable across >240 s of endgame (19:47→extraction before 37:20).
6. **STILL_UNVERIFIED — letter grace ≡ `_maxTimeInSecondsBeforeStartingMatchTimer` (30 s)?**
   Port pauses MAIN ticking during `_letter_grace_sec` (:7031); shipped 30 s CDO value is
   suggestive but semantics unproven. Footage MAIN has no visible clock, so no contradiction.
7. **STILL_UNVERIFIED — timer authority.** Shipped phase is replicated (`_OnRep_MatchPhase`,
   EndAt wall-clock); port ticks local `elapsed_sec/endgame_elapsed` accumulators (:7035,7048)
   with client→host outcome requests. Drift behaviour unproven.
8. **MATCH — KO in endgame.** Footage £4,855→£0→£2,845 during ENDGAME (:35:50-:36:40) matches
   `_enter_respawn_loop` dropping carried loot without finishing the run and the endgame
   clock continuing to tick (:7046-7052); both mission line and exit-open line co-visible
   matches port HUD keeping objective lines under the endgame suffix (hud.gd:5412-5445).
9. **MATCH — hub has no mission clock.** f_60 shows no timer/objective in Den; port zeroes
   both limits for `thieves_den` (:1602). Caveat: port still sets `state="playing"` +
   `phase=MAIN` for the hub (game_state.gd:438,498) where shipped uses a distinct
   DenGameState class — folding is port architecture, honestly labelled in-code (:1589-1595).
10. **MATCH — single finisher.** `MISSION SUCCESS!` + Getaway-100 XP (f_2240) is consistent
    with `_finish_run("escape")` → victory axis (escape + objectives_done, :7345-7366);
    capture/timeout/door-collapse all funnel through the same once-banked finisher.
11. **Anchor debt.** `start_contract`'s `## Steam:` (:1185) cites only the contracts table —
    the orchestration sequence itself (load→spawn→letter→nav-after-ready) has no shipped
    counterpart and is port sequencing, however sensible. `_finish_run:7285` dual-labels
    Port-only + Steam:AuthorityStartEndgame, which does not cover payout/banking semantics.

## Unknowns

- Native VAs/bodies for `AuthorityStartEndgame`, `_OnRep_MatchPhase`, `GetTimeLeftInPhase`,
  EscapePoint `_AuthorityOnMatchTimerUpdated` — STILL_UNVERIFIED (no r2 shard coverage).
- Whether shipped MAIN timer expiry fails the run, starts endgame (Timer reason), or both;
  port `_on_time_expired` fails directly from MAIN (:7979).
- Exact footage transition instant between f_1950 (MAIN) and f_2050 (ENDGAME 19:47);
  30 s pre-timer semantics; escape-gate 240 s cycle vs summoned-until-window-close.
