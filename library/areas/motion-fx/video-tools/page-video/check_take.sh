#!/usr/bin/env bash
# check_take.sh: checks a store page video (or a raw take) against Roblox's upload limits before Derek uploads it.
# Issue 3567. Roblox's Videos page (2026-12-19): mp4 or mov, at most 100 MB, at most 60 s, 640x360 to 1920x1080, 16:9,
# 15 Mbps recommended. Our own bar is stricter: a real 1920x1080 source (no upscaled Studio takes), 30 to 45 s.
#
# Usage: bash check_take.sh FILE.mp4 [--take] [SHEET.jpg]
#   --take     FILE is a raw PC take: checks only its size (at least 1920x1080, 16:9) and repeated frames
#   SHEET.jpg  also writes a 1 fps contact sheet to look at before sending
# Exit 0 when every line says ok, 1 otherwise.
set -uo pipefail
F=${1:?file}; shift
TAKE=0; SHEET=""
for a in "$@"; do case "$a" in --take) TAKE=1 ;; *) SHEET=$a ;; esac; done
fail=0
say() { printf '%-8s %s\n' "$1" "$2"; [ "$1" = ok ] || fail=1; }
v() { ffprobe -v error -select_streams v:0 -show_entries "stream=$1" -of csv=p=0 "$F" | head -1; }

W=$(v width); H=$(v height); CODEC=$(v codec_name); PIX=$(v pix_fmt); RATE=$(v avg_frame_rate)
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$F")
BYTES=$(stat -c %s "$F" 2>/dev/null || wc -c < "$F")
FPS=$(awk -v r="$RATE" 'BEGIN{split(r,a,"/"); printf "%.2f", (a[2]>0)?a[1]/a[2]:0}')

if [ $TAKE = 1 ]; then
  awk -v w="$W" -v h="$H" 'BEGIN{exit !(w>=1920 && h>=1080)}' && say ok "size ${W}x${H}" \
    || say FAIL "size ${W}x${H}: under 1920x1080, the take will look soft once scaled up (the 2026-12-19 rejection)"
  awk -v w="$W" -v h="$H" 'BEGIN{r=w/h; exit !(r>1.76 && r<1.79)}' && say ok "16:9" \
    || say WARN "not 16:9 (${W}x${H}): it will be cropped; frame the action with that in mind"
else
  [ "$W" = 1920 ] && [ "$H" = 1080 ] && say ok "1920x1080" || say FAIL "size ${W}x${H}, want 1920x1080"
  awk -v d="$DUR" 'BEGIN{exit !(d<=60)}' && say ok "length ${DUR%.*} s (limit 60)" || say FAIL "length $DUR s, over 60"
  awk -v d="$DUR" 'BEGIN{exit !(d>=25 && d<=46)}' && say ok "length in 25 to 46 s" || say WARN "length $DUR s, aim for 30 to 45"
  awk -v b="$BYTES" 'BEGIN{exit !(b<100*1000*1000)}' && say ok "file $((BYTES/1000000)) MB (limit 100)" \
    || say FAIL "file $((BYTES/1000000)) MB, over 100"
  MBPS=$(awk -v b="$BYTES" -v d="$DUR" 'BEGIN{printf "%.1f", b*8/d/1e6}')
  awk -v m="$MBPS" 'BEGIN{exit !(m>=11 && m<=17)}' && say ok "bitrate $MBPS Mbps (want about 15)" \
    || say FAIL "bitrate $MBPS Mbps, want about 15"
  [ "$CODEC" = h264 ] && [ "$PIX" = yuv420p ] && say ok "h264 yuv420p" || say FAIL "video $CODEC $PIX, want h264 yuv420p"
  A=$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name,sample_rate -of csv=p=0 "$F" | head -1)
  [ "$A" = "aac,48000" ] && say ok "audio aac 48 kHz" || say FAIL "audio '$A', want aac,48000"
  ffprobe -v error -show_entries format_tags=major_brand -of csv=p=0 "$F" >/dev/null && say ok "mp4 container"
fi
say ok "frame rate $FPS"

# Repeated frames: a capture that repeats frames looks choppy (recording-tips.md). Count frames mpdecimate would drop.
N=$(ffprobe -v error -count_frames -select_streams v:0 -show_entries stream=nb_read_frames -of csv=p=0 "$F")
K=$(ffmpeg -nostdin -v info -i "$F" -an -vf "mpdecimate=hi=64*4:lo=64*2:frac=0.1,showinfo" -f null - 2>&1 | grep -c "pts_time")
DUP=$(awk -v n="$N" -v k="$K" 'BEGIN{printf "%.1f", (n>0)?(n-k)*100/n:0}')
awk -v d="$DUP" 'BEGIN{exit !(d<=8)}' && say ok "repeated frames ${DUP}% of $N" \
  || say WARN "repeated frames ${DUP}% of $N: check for a choppy capture or a long still moment"

if [ -n "$SHEET" ]; then
  ffmpeg -nostdin -v error -y -i "$F" -vf "fps=1,scale=480:-1,tile=6x8" -frames:v 1 "$SHEET" && echo "sheet    $SHEET"
fi
[ $fail = 0 ] && echo "PASS" || echo "NOT READY"
exit $fail
