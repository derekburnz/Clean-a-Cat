#!/usr/bin/env bash
# After build.sh: song, sound effects, mix, title drop on the outro, then the copy with scene numbers.
#
# Usage: ./finish.sh WORK_DIR SYNC_FILE SFX_FILE TITLE_FRAMES_DIR OUT_BASE
#   WORK_DIR          build.sh's work folder (video.mp4, frames.txt)
#   SYNC_FILE         frames the music is written to (r14/sync.txt)        SFX_FILE  sound events (r14/sfx.txt)
#   TITLE_FRAMES_DIR  PNG frames from titleanim.py (t0000.png ...), laid over the last scene from its first frame
#   OUT_BASE          writes OUT_BASE.mp4 and OUT_BASE-numbered.mp4
# Environment: NUMBER_FONT (a bold .ttf for the scene numbers; default DejaVu Sans Bold), GAIN (mix gain in dB),
#   UPLOAD=1 encodes OUT_BASE.mp4 for a Roblox upload: H.264 High at a constant 15 Mbps (issue 3666), not crf 17.
set -euo pipefail
VENC="-c:v libx264 -crf 17 -preset fast"
[ "${UPLOAD:-0}" = 1 ] && VENC="-c:v libx264 -profile:v high -preset slow -b:v 15M -minrate 15M -maxrate 15M -bufsize 30M -x264-params nal-hrd=cbr -g 60"
W=${1:?work folder}; SYNC=${2:?sync file}; SFX=${3:?sfx file}; TITLE=${4:?title frames}; OUT=${5:?output base}
H=$(cd "$(dirname "$0")" && pwd); mkdir -p "$W/audio" "$(dirname "$OUT")"
NUMBER_FONT=${NUMBER_FONT:-/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf}
TOTAL=$(awk '{s+=$3} END{print s}' "$W/frames.txt")
LAST=$(awk '{n=$2} END{print n}' "$W/frames.txt")
S_LAST=$(awk -v l="$LAST" '$2!=l{s+=$3} END{print s+0}' "$W/frames.txt")
python3 "$H/song_sync.py" "$SYNC" "$W/audio/music.wav"
python3 "$H/sfx.py" "$SFX" "$TOTAL" "$W/audio/sfx.wav" "$W/audio/music.wav"
python3 "$H/mix.py" "$W/audio/music.wav" "$W/audio/sfx.wav" "$W/audio/final.wav" ${GAIN:-}
ffmpeg -nostdin -v error -y -i "$W/video.mp4" -framerate 30 -i "$TITLE/t%04d.png" -i "$W/audio/final.wav" \
  -filter_complex "[1:v]setpts=PTS-STARTPTS+$S_LAST/30/TB[t];[0:v][t]overlay=0:0:eof_action=pass,format=yuv420p[v]" \
  -map "[v]" -map 2:a $VENC -c:a aac -b:a 256k -ar 48000 -movflags +faststart -shortest "$OUT.mp4"
# scene numbers, top left: one box per run of shots with the same scene number
F=$(awk -v font="$NUMBER_FONT" '
  function box(n, a, b) { printf "%sdrawtext=text=%s:fontfile=%s:fontsize=66:fontcolor=0xFFD84A:box=1:boxcolor=0x2A2440@0.9:boxborderw=20:x=42:y=36:enable=between(n\\,%d\\,%d)", sep, n, font, a, b; sep="," }
  { if (NR>1 && $2!=prev) { box(prev, start, at-1); start=at } prev=$2; at+=$3 }
  END { box(prev, start, at-1) }' "$W/frames.txt")
ffmpeg -nostdin -v error -y -i "$OUT.mp4" -vf "$F" -c:v libx264 -crf 17 -preset fast -c:a copy -movflags +faststart \
  "$OUT-numbered.mp4"
echo "wrote $OUT.mp4 and $OUT-numbered.mp4 ($TOTAL frames)"
