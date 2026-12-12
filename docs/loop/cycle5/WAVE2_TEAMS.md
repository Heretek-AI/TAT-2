# CYCLE 5 WAVE-2 — team-lead / coder / auditor / docs structure (2026-12-12)

Owner directive update: tests and gates are **not trusted** (they have failed
to catch shipped bugs before). They are quarantined artifacts, not proof.
Correctness = shipped-binary evidence (r2/Ghidra/TAT.hpp), extracted-JSON
field equality, and fresh minimal probes written for the change (deleted
after use, or kept only as disposable probes — never as a trusted suite).

## Roles (per team, depth-2 fan-out)

| Role | Owns | Never |
|---|---|---|
| Lead | lane queue, worktree/branch, merge order, signoff commits | self-approve own diff |
| Coder | rewrite/port/delete in its worktree; per-function address comments | touch sibling lanes' files |
| Auditor | independent re-check vs binary/JSON; fail-pre/pass-post probe; gdstyle run | trust existing tests/gates |
| Docs | `docs/loop/cycle5/teamNN.md` update + SYNTHESIS row + address index | claim unrun checks as passed |

## Standards

1. **From-scratch rewrite** for REWRITE verdicts: new implementation bound to
   shipped fields; old mechanism removed, not patched around.
2. **Per-function proof comment** (mandatory on rewritten/ported functions):
   `## Steam: <Class>::<Function> @0x<addr> (TAT.hpp:<line> / extracted/<path>)`
   or, where the native body is only a VM exec stub,
   `## Steam: UFunction <Name> stub @0x<stub> -> native @0x<native> (Ghidra Q<n>)`.
   Functions with no shipped counterpart are marked `## Port-only: <reason>`
   and listed for deletion review.
3. **gdstyle**: `gdstyle check` + `gdstyle fmt --check` on every touched file
   (warn debt recorded, errors fixed). Config: `gdstyle.toml` (repo root).
4. **Verification**: compile (`tools/check_scripts_compile.gd`, syntax only) +
   auditor fresh probe fail-pre/pass-post quoted verbatim. Existing
   `game/tests/**` and gate scripts are evidence of prior claims only.
5. **Deletions**: (a) tests/gates quarantined first per owner directive;
   (b) code deleted only with auditor zero-consumer proof (stem+class_name
   grep over game/tools/Makefile/build) AND shipped-absence or
   expansion-only justification. Court baseline: 0/145 zero-consumer in
   `game/src` today; 2 test-only files pending wire-or-delete decisions.
6. **Branches/worktrees**: sibling worktrees under `../TAT-2-w2-tNN` (never
   `/tmp`), topic branches `cycle5-w2-tNN-*`, signoff commits, explicit paths.

## Wave-2 queue (from SYNTHESIS + team dossiers)

1. T06-01 vault simultaneous 8.0 s pos+rot curves (kill 1.2 s spin).
2. T01-08 smoke failsafe 25 s → shipped 10 s; slithersap throw provenance.
3. T01-04 zipwire = `GetHotwireRange` curve alone (kill invented `min()`).
4. T07-01 loader consumes `spawn_elements` (3,389), `actors[]` (12,941),
   `lockdown_binds` (478), `sky_atmospheres`, `map_boundaries`.
5. T08-03/04 DAM producers (38 zero-consumer assets) + mantle re-gating.
6. T10-09: 67 PORT_DECISION downgrades to STILL_UNVERIFIED w/ closers.
7. T03-02/03 hearing: Ghidra v2 (native via registration structs) →
   scaled closed-portal model replacing binary occlusion.
8. T05-01 N1: native `GetRandomLootItem` body via param-block walk →
   percent-vs-weight verdict; fix port VA citation.
9. T04-01 FTUE_P: fix `gdb_fname_travel.sh` arg order + pointer untag
   (r2-confirmed), live run by dump2 owner lane only.
10. gdstyle sweep per file as lanes land; tests/gates quarantine commit last
    (after auditors stop needing them as claim inventories).
