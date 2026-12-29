v=$1;cd /tmp/w;ffmpeg -v error -y -framerate 30 -i ff_$v/%05d.jpg -i $v.wav -c:v libx264 -preset slow -crf 17 -pix_fmt yuv420p -c:a aac -ar 48000 -b:a 192k -shortest -movflags +faststart out/$v.mp4
