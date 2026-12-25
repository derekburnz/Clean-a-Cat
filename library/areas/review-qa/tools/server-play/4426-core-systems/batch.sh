#!/bin/bash
# batch.sh <live|dev> <script> <out> <parallel> args...
cd /home/user/$1/games/clean-a-cat/tools/cloudcheck
[ "$1" = dev ] && export DEV=1
s=$2; o=$3; j=$4; shift 4
export NORAY=1
i=0; for a in "$@"; do i=$((i+1)); echo "$i|$a"; done | xargs -P $j -I{} bash -c 'x="{}"; n=${x%%|*}; a=${x#*|}; timeout 280 node mp.mjs /home/user/mp/'$s' "$a" 6000 > '$o'.$n.log 2>&1'
