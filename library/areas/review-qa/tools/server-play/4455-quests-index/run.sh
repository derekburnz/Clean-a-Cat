#!/bin/bash
# run.sh "<live|dev>|script|args" ... all in parallel, prints the results
for x in "$@"; do IFS='|' read -r w s g <<< "$x"; n=$(echo "$x"|md5sum|cut -c1-6)
( cd /home/user/$w/games/clean-a-cat/tools/cloudcheck; [ $w = dev ] && export DEV=1; ON=${ON:-} NORAY=1 timeout ${T:-110} node mp.mjs /home/user/mp/$s "$g" 6000 > /tmp/r.$n.log 2>&1; echo "== $x ($n)"; grep "DIFF\|PROBLEM\|DONE\|TOTAL\|ODDS\|failed\|attempt" /tmp/r.$n.log | cut -c1-420 | head -${H:-40}; tail -n 1 /tmp/r.$n.log ) & done; wait
