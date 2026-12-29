#!/bin/bash
# film.sh <scene>: all frames in 3 workers, cues, mix, join
v=$1;cd /tmp/w;rm -rf ff_$v;D=$(node shoot5.js $v cues >/dev/null; python3 -c "import json;print(json.load(open('/tmp/w/$v.json'))['d'])");N=$(python3 -c "print(int($D*30))");H=$((N/3));I=$((2*N/3))
node shoot5.js $v clip 0 $H ff_$v & node shoot5.js $v clip $H $I ff_$v & node shoot5.js $v clip $I $N ff_$v & wait
/tmp/k/v3/bin/python mix6.py $v
ffmpeg -v error -y -framerate 30 -i ff_$v/%05d.jpg -i $v.wav -c:v libx264 -preset slow -crf 17 -pix_fmt yuv420p -c:a aac -ar 48000 -b:a 192k -shortest -movflags +faststart out/$v.mp4;ls ff_$v | wc -l;ffprobe -v error -show_entries format=duration,size -of compact out/$v.mp4
