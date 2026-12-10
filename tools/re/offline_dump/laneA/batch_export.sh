#!/usr/bin/env bash
# Lane A prototype: unattended offline batch re-export (no game launch).
# Usage: batch_export.sh <outDir> [assetPath ...]
# Default asset set = port STILL_UNVERIFIED targets (StateTree/DT/BPs).
# Requires: prebuilt TatDump (tools/re/tat_dump/bin/Debug/net10.0/TatDump),
# .NET 10 runtime (/usr/lib64/dotnet), UE4SS usmap in tools/ue4ss/output/.
set -euo pipefail
REPO="${REPO:-$PWD}"
OUT="${1:-/tmp/opencode/laneA_fresh}"
shift || true
PAKS="$HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Content/Paks"
USMAP="$REPO/tools/ue4ss/output/TAT-5.5.4-148559+++TAT+tat_release_nosrc-30afe5ff.usmap"
TATDUMP="$REPO/tools/re/tat_dump/bin/Debug/net10.0/TatDump"
ASSETS=("$@")
if [[ ${#ASSETS[@]} -eq 0 ]]; then ASSETS=(
  "TAT/Content/AI/Data/DT_HearingStimProperties"
  "TAT/Content/AI/StateTrees/ST_Guard"
  "TAT/Content/AI/StateTrees/ST_Civilian"
  "TAT/Content/AI/StateTrees/SubTrees/ST_Subtree_Combat"
  "TAT/Content/Character/Player/BP_Player_Base"
  "TAT/Content/Character/Guards/BP_Guard_Base"
  "TAT/Content/Gameplay/Traps/Turrets/BP_SecurityTurret"
  "TAT/Content/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm"
); fi
mkdir -p "$OUT"
timeout 600 "$TATDUMP" "$PAKS" "$USMAP" "$OUT" "${ASSETS[@]}"
