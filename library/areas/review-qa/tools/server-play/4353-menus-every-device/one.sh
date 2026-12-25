#!/bin/bash
mkdir /tmp/g/claim-$1-$2 2>/dev/null || exit 0
case $1 in *XL) W=/home/user/w6;; *) W=/home/user/qa;; esac
cd $W/games/clean-a-cat/tools/cloudcheck
S=$(tr ' ' ',' < /tmp/s$2.txt)
s=$SECONDS
[ "$1" = Ltv ] && export PAD=/tmp/pad.txt
node uigate.mjs --profile $1 --short-close --scene $S --out /tmp/g/$1-$2 > /tmp/g/$1-$2.log 2>&1
echo "$1 $2 exit $? $((SECONDS-s))s" >> /tmp/g/done.txt
