#!/bin/bash
# one.sh root|script|args|OFF|REAL|name
IFS="|" read -r root sc args off real name savef <<< "$1"
cd /home/user/$root/games/clean-a-cat/tools/cloudcheck
export NORAY=1; [ "$root" = dev ] && export DEV=1; [ -n "$off" ] && export OFF=$off; [ -n "$real" ] && export REAL=1
[ -n "$savef" ] && export SAVEF=$savef
timeout 280 node mp.mjs /home/user/mp/$sc.luau "$args" 90000 > /tmp/runs/$name.txt 2>&1; echo "exit $?" >> /tmp/runs/$name.txt
