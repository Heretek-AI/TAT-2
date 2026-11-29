# Poststamp canary #44 — accident guard, not an auth boundary

**Status:** documented **non-boundary** by design. No change required and none
made. This record is docs-only; the forge below was read from the code and the
issue, not re-run in this lane.

Issue: <https://github.com/Heretek-AI/TAT-2/issues/44>.

## What the canary guards

`tools/check_gate_ratchet.py --generating-poststamp` skips one
self-referential binding (the static poststamp artifact it is about to write),
so a bare call is a footgun that can be pasted into a script or CI step by
mistake. The wrapper `build/qa/poststamp_gate_ratchet.sh` mints a fresh 128-bit
hex nonce, writes it to a canary file and exports
`TAT2_GATE_RATCHET_{CANARY,NONCE}`; the checker consumes (deletes) the canary
and refuses a missing, mismatched, stale (>600 s) or symlinked canary
(`tools/check_gate_ratchet.py:115-160`, `_consume_poststamp_canary`;
`build/qa/poststamp_gate_ratchet.sh:15-22`).

## What it is not

It is **not authentication**. Any shell caller can mint a nonce, write the
canary and export the env pair, then run the flag; the checker accepts it and
deletes the canary (issue #44 repro:
`NONCE=$(python3 -c 'import secrets; print(secrets.token_hex(16))')`,
write `$NONCE` to a temp file, export both, run `--generating-poststamp`). The
stale and symlink checks do refuse, but they only make the footgun a little
harder to trip. The forge still runs the full checker, so it does **not** bypass
verification content — it only defeats the "do not drop this flag in by mistake"
guard. The code comments say exactly this at
`tools/check_gate_ratchet.py:115-124` and
`build/qa/poststamp_gate_ratchet.sh:15-22` ("accident guard, not
authentication").

## Decision

- Keep the canary as an **accident guard** and never describe it as an auth
  boundary, a trust anchor or a CI security control.
- No code/default change: upgrading the threat model (for example requiring a
  signed wrapper or an out-of-band token) is a separate design change with its
  own issue, not part of #44.
- If the canary is ever promoted, it must be by a producer/checker change with
  measured evidence; until then it stays a documented `PARTIAL` by design.
