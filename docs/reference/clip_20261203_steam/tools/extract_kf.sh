#!/bin/bash
# Steam truth-clip keyframe extractor (structure mirrors clip_1795033698901/tools).
# Accurate seek (-ss after -i); strips 72px OBS title bar; keeps 16:9 without distortion.
# Usage: ./tools/extract_kf.sh  (reads KF list below: "<seconds> <outfile>")
set -euo pipefail
SRC="$HOME/Videos/gameplay 12-3-2026/STEAM 2026-12-03 17-53-56.mp4"
OUT="$(dirname "$0")/../clean"
mkdir -p "$OUT"
declare -a KF=(
  "2 KF01_00m02s_startscreen.jpg"
  "14 KF02_00m14s_den_moonshaft.jpg"
  "20 KF03_00m20s_map_table_manors.jpg"
  "23 KF04_00m23s_telescope_cheese_moon.jpg"
  "40 KF05_00m40s_den_gramophone.jpg"
  "51 KF06_00m51s_map_modal.jpg"
  "57 KF07_00m57s_mission_prep.jpg"
  "65 KF08_01m05s_loading.jpg"
  "69 KF09_01m09s_briefing_letter.jpg"
  "72 KF10_01m12s_spawn_overlook.jpg"
  "81 KF11_01m21s_street_lamp.jpg"
  "92 KF12_01m32s_roof_tiles_crank.jpg"
  "96 KF13_01m36s_turret_white_lamp.jpg"
  "106 KF14_01m46s_turret_yellow_beam.jpg"
  "112 KF15_01m52s_truck_ladder.jpg"
  "118 KF16_01m58s_ladder_pull_switch.jpg"
  "86 KF17_01m26s_door_lamp.jpg"
  "128 KF18_02m08s_terrace_purple_orb.jpg"
  "138 KF19_02m18s_last_frame.jpg"
)
for e in "${KF[@]}"; do
  read -r ts name <<< "$e"
  ffmpeg -v error -y -i "$SRC" -ss "$ts" -frames:v 1 \
    -vf "crop=3760:2088:32:72,scale=1920:1066,pad=1920:1080:0:7:black" "$OUT/$name"
done
ls -l "$OUT"
