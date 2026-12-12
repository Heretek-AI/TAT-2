# AGENTS.md — conduct rules for porting work

These rules govern process only. Factual state lives in the pointed
documents below; verify against sources before relying on any of it.

## Anchor everything

- Every kept or rewritten function carries its anchor in a `## Steam:`
  comment: a `TAT.hpp` line, an `extracted/json/` path, or an r2wave
  shard address (`docs/loop/cycle5/r2wave/LEDGER.md` indexes shards).
- Reach for `docs/loop/cycle5/r2wave/INDEX.md` when you need a native
  address or a shared idiom; reach for the CXX header dump when you
  need a class or field shape.
- A behaviour without an anchor is a guess. Label it `## Port-only:`
  with the reason, or `STILL_UNVERIFIED`, and list it as a cut
  candidate in your change notes.

## Cut beats keep

- Delete unproven behaviour; git history is the archive.
- Faked success is the one unforgivable shortcut: unknown leaves stay
  `UNKNOWN`, unknown values stay sentinel, unknown semantics stay
  `STILL_UNVERIFIED` — callers handle the unknown explicitly.
- A `PORT_DECISION` label is earned only by expansion content or by
  proof the shipped build never implemented the feature. Everything
  else is reverse-engineered 1:1 or honestly unverified.

## Work in lanes

- Name your scope directory before editing; one subsystem per change.
- Reach for `docs/loop/cycle6/REAP_PLAN.md` when a change falls in an active
  reap wave: its scope table decides who may touch what.
- The Ghidra lane belongs to its owning session: read its outputs,
  never run Ghidra from this work.
- The sibling extraction tree is read-only evidence. Write only here.

## Steps, with done criteria

1. **Recon.** Survey anchors for every function you will touch.
   Done when each one has a citation or an explicit unknown.
2. **Implement or cut.** Done when the diff contains zero unanchored
   behaviour changes and every deletion's consumers are accounted for.
3. **Validate.** Done when all three are quoted in your report:
   compile check output (`tools/check_scripts_compile.gd`, import first
   on a fresh tree), `gdstyle fmt` clean on touched files, and ≥10
   anchor spot-checks against the cited sources.
4. **Land.** Signoff commit with explicit paths only. Done when the
   coordinator has spot-verified and merged — not before.

## Data rules (bring your own files)

- Commit no game files. `extracted/` and generated JSON are artifacts.
- Reach for `docs/SETUP.md` whenever a task needs data regenerated;
  follow it instead of improvising extraction commands.
- No machine-local paths, no secrets, in any committed file.

## Pointers

- `docs/PLUGIN_AUDIT.md` — reach for it before touching code a plugin
  owns; re-verify its verdict for your subsystem before citing it.
- `docs/loop/cycle6/REAP_PLAN.md` — reach for it at the start of any
  subsystem change during an active reap wave.
- `docs/loop/cycle5/r2wave/INDEX.md` + `LEDGER.md` — reach for them
  before claiming any native address, idiom, or slice census.
- `docs/SETUP.md` — reach for it before any extraction, normalization,
  or fresh-clone verification step.
