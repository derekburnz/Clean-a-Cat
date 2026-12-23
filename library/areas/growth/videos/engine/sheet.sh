#!/bin/bash
# sheet.sh out cols width files...
o=$1;c=$2;w=$3;shift 3;n=$#;r=$(((n+c-1)/c));rm -rf /tmp/w/sh;mkdir /tmp/w/sh;i=0;for f in "$@";do cp $f /tmp/w/sh/$(printf %03d $i).jpg;i=$((i+1));done
ffmpeg -v error -y -framerate 1 -i /tmp/w/sh/%03d.jpg -vf "scale=$w:-1,tile=${c}x$r" -frames:v 1 $o
