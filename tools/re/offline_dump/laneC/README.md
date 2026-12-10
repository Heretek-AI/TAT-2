# Lane C — unattended attach prototypes

| File | What |
|---|---|
| `laneC_snapshot.sh` | Full pipeline: auto-launch (Proton+Xvfb, copied install/prefix) → `st_dumper.py` snapshot → GDB descriptor-walk → auto-kill (process-group + `wineserver -k` + confirm loop). Zero human input. |

See `docs/loop/offline_dump/laneC_attach_automation.md` for measured
verdicts, root-causes, and known bounds (settle timing, map-load arg,
StateTree tick body = permanent leg). Outputs default to
`/tmp/opencode/lanec-out` (gitignored).
