#!/bin/bash
# pr.sh <root> <script> "<args1>" "<args2>" ... : runs in parallel (max 4), prints the finds
root=$1; sc=$2; shift 2; cd $root/games/clean-a-cat/tools/cloudcheck; export NORAY=1; i=0
for a in "$@"; do i=$((i+1)); (timeout ${T:-100} node mp.mjs $sc "$a" 90000 > /tmp/pr$i.txt 2>&1; echo "exit $?" >> /tmp/pr$i.txt) & done; wait
for k in $(seq 1 $i); do echo "== $k"; grep -h "PROBLEM\|TOTAL\|DONE\|not built\|ERR\|real)\|exit\|INFO\|stands" /tmp/pr$k.txt | cut -c1-${W:-330}; done
