#!/bin/bash
# g.sh name|profile|scenesfile|hold : one UI gate run on dev's switches
IFS='|' read -r n p s h <<< "$1"
cd /home/user/dev/games/clean-a-cat/tools/cloudcheck
mkdir -p /tmp/gate
HOLD=$h timeout 1500 node uigate.mjs --profile $p --scene "$(cat $s)" --short-close --out /tmp/gate/$n > /tmp/gate/$n.txt 2>&1; echo "exit $?" >> /tmp/gate/$n.txt
