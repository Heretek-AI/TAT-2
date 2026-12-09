# RE shared cache inventory (Depth-0, Phase 1)
2026-12-09T17:01:46-05:00

## Steam
-rwxr-xr-x. 1 john john 157M Sep 16 18:39 $HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe
-rwxr-xr-x. 1 john john  806 Aug 19 13:36 $HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Content/Paks/global.utoc
-rwxr-xr-x. 1 john john 3.5M Sep 16 18:39 $HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Content/Paks/pakchunk0-Windows.utoc
a774ee8f728c99e68384612307cfbc87d911cafe0cff61a90605849054a65164  $HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe

## Existing caches (REUSED, no duplicate heavy work)
- extracted/ (repo, gitignored): 12545 JSON files, 708M
- tools/ue4ss/output/CXXHeaderDump/: 1050 headers, 11M
-rw-r--r--. 1 john john 2.5M Nov 15 18:09 tools/ue4ss/output/TAT-5.5.4-148559+++TAT+tat_release_nosrc-30afe5ff.usmap
- /tmp/tat2_re_tools/extracted/: cue4/cue4b/legacy/stealth_dump/velocityfov/vfov_dump (C_Sky_Gradient + GE bytecode present)
- /tmp/tat2_re_tools/ghidra_door/project/DoorProject (2.2G, analyzed, strings_all.txt 1991856 lines, doorrefs.txt) — SINGLE shared project, reused as ghidra_proj; NO second full analysis
- retoc + CUE4Parse + TatDump present; r2/ghidraRun on PATH via linuxbrew

               total        used        free      shared  buff/cache   available
Mem:              62          24           4           0          34          38
## Decision
REUSE ghidra_door as the shared project (copy/symlink name ghidra_proj NOT created to avoid 2.2G duplicate; D8 queries use -noanalysis -readOnly against DoorProject). Asset cache = extracted/ + CXXHeaderDump + /tmp cue4 bytecode; retoc/CUE4Parse on demand per ticket only.
