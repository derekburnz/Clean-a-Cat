#!/usr/bin/env bash
# finish_gameplay.sh: the store page video as a plain gameplay preview (issue 3567). After build.sh with every speed 1:
# the game's own music under the picture, optional game sound effects on frames, then the upload encode
# (1920x1080, 30 fps, H.264 High, constant 15 Mbps, AAC 48 kHz). No title, no scene numbers, no text.
# Constant, not average: an average target undershot to 7.8 Mbps on still Studio takes (issue 3666).
#
# Usage: ./finish_gameplay.sh WORK_DIR MUSIC.ogg OUT.mp4 [SFX_FILE]
#   WORK_DIR  build.sh's work folder (video.mp4, frames.txt). Run build.sh with FIT set for a real 1080p take:
#             FIT="scale=1920:1080:flags=lanczos,setsar=1" (a take that is already 1920x1080 passes through unchanged)
#   MUSIC     a track the game itself plays, from assets/clean-a-cat/audio/music/ (no lyrics, no voice)
#   SFX_FILE  optional events file in sfx.py's format (see r14/sfx.txt); leave out for music only
# Environment: MUSIC_START (seconds into the track to start, default 0), GAIN (mix gain in dB, default 2).
# Then: bash check_take.sh OUT.mp4 sheet.jpg
set -euo pipefail
W=${1:?work folder}; MUSIC=${2:?music .ogg}; OUT=${3:?output .mp4}; SFX=${4:-}
H=$(cd "$(dirname "$0")" && pwd); mkdir -p "$W/audio" "$(dirname "$OUT")"
TOTAL=$(awk '{s+=$3} END{print s}' "$W/frames.txt")
DUR=$(awk -v f="$TOTAL" 'BEGIN{printf "%.3f", f/30}')
FADE=$(awk -v d="$DUR" 'BEGIN{printf "%.3f", d-1.5}')
# The song loops if the picture is longer; fade in 0.3 s, out over the last 1.5 s.
ffmpeg -nostdin -v error -y -stream_loop -1 -ss "${MUSIC_START:-0}" -i "$MUSIC" -t "$DUR" \
  -af "afade=t=in:d=0.3,afade=t=out:st=$FADE:d=1.5,loudnorm=I=-18:TP=-2" -ar 48000 -ac 2 -c:a pcm_s16le "$W/audio/music.wav"
if [ -n "$SFX" ]; then
  python3 "$H/sfx.py" "$SFX" "$TOTAL" "$W/audio/sfx.wav" "$W/audio/music.wav"
  python3 "$H/mix.py" "$W/audio/music.wav" "$W/audio/sfx.wav" "$W/audio/final.wav" ${GAIN:-}
else
  cp "$W/audio/music.wav" "$W/audio/final.wav"
fi
ffmpeg -nostdin -v error -y -i "$W/video.mp4" -i "$W/audio/final.wav" -map 0:v -map 1:a \
  -vf "scale=1920:1080:flags=lanczos,setsar=1,fps=30,format=yuv420p" \
  -c:v libx264 -profile:v high -preset slow -b:v 15M -minrate 15M -maxrate 15M -bufsize 30M -x264-params nal-hrd=cbr -g 60 \
  -c:a aac -b:a 192k -ar 48000 -movflags +faststart -shortest "$OUT"
echo "wrote $OUT ($TOTAL frames, $DUR s)"
