#!/usr/bin/env bash
# Speed-ramp cut for the page video: each shot is a source range played at its own speed, cut to an exact number of
# 30 fps frames so sound can be placed on frames later. Picture only; finish.sh adds title, sound and scene numbers.
#
# Usage: ./build.sh SHOTS_FILE TAKES_ROOT WORK_DIR
#   SHOTS_FILE  one shot per line:  scene  take  start  end  speed  [hold]
#               scene = the number drawn on the numbered copy; take = path under TAKES_ROOT without .mp4;
#               start, end = seconds in the take; speed = 1 is real time; hold = seconds to freeze the last frame.
#   TAKES_ROOT  folder that holds the take folders
#   WORK_DIR    scratch folder; gets video.mp4 and frames.txt (shot, scene, frame count)
# Environment: FIT (the crop and scale filter; the default fits a 1504x812 Studio take to 1920x1080).
# Speed-ups drop frames, they never blend them. To cut frames out of a take (a stray pop-up), end one shot before
# them and start the next after them: same scene number, same speed.
set -euo pipefail
SHOTS=${1:?shot table}; T=${2:?takes root}; W=${3:?work folder}
FIT=${FIT:-crop=1443:812:30:0,scale=1920:1080:flags=lanczos,setsar=1}
rm -rf "$W/seg"; mkdir -p "$W/seg"; : > "$W/list.txt"; : > "$W/frames.txt"
i=0
grep -v '^\s*\(#\|$\)' "$SHOTS" | while read -r n take st en sp pad; do
  i=$((i+1)); o=$W/seg/$(printf %02d $i).mp4
  fr=$(awk -v s="$st" -v e="$en" -v p="$sp" -v h="${pad:-0}" 'BEGIN{printf "%d", (e-s)/p*30+h*30+0.5}')
  P=""; [ -n "${pad:-}" ] && P=",tpad=stop_mode=clone:stop_duration=$pad"
  ffmpeg -nostdin -v error -y -ss "$st" -t "$(awk -v s="$st" -v e="$en" 'BEGIN{print e-s+0.05}')" -i "$T/$take.mp4" -an \
    -vf "setpts=(PTS-STARTPTS)/$sp,fps=30,$FIT$P" -frames:v "$fr" -c:v libx264 -crf 14 -pix_fmt yuv420p "$o"
  echo "file '$o'" >> "$W/list.txt"; echo "$i $n $fr" >> "$W/frames.txt"
done
ffmpeg -nostdin -v error -y -f concat -safe 0 -i "$W/list.txt" -c copy "$W/video.mp4"
awk '{printf "shot %2d  scene %s  frames %4d to %4d\n", $1, $2, s, s+$3-1; s+=$3} END{printf "total %d frames, %.2f s\n", s, s/30}' "$W/frames.txt"
