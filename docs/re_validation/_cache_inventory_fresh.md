# RE cache inventory — fresh round (Depth-0, Phase 1)
2026-12-09T23:14:04-05:00
32fd0e15

a774ee8f728c99e68384612307cfbc87d911cafe0cff61a90605849054a65164  /home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe
usmap: -rw-r--r--. 1 john john 2.5M Nov 15 18:09 tools/ue4ss/output/TAT-5.5.4-148559+++TAT+tat_release_nosrc-30afe5ff.usmap
CXXHeaderDump: 1050 headers
extracted/json: 12545 files
Ghidra: single shared DoorProject at /tmp/tat2_re_tools/ghidra_door (2.2G, REUSED — no second full analysis; queries -noanalysis -readOnly only)
retoc/CUE4Parse/TatDump present in /tmp/tat2_re_tools
               total        used        free      shared  buff/cache   available
Mem:              62          18           5           2          39          43

Inputs: docs/audit_post_rewrite/_fresh_*.md + _fresh_wave2_*.md + INDEX.md (fresh audit @1c8dc3ca), docs/audit_line_by_line/, prior docs/re_validation/ (baseline, untrusted). HEAD now 32fd0e15 — domains must re-verify at HEAD, esp. post-1c8dc3ca fixes (42e87f59 waves1-4, 32fd0e15 final-fix).
