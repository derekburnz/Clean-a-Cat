#!/bin/bash
# go.sh script out args secs
cd ${ROOT:-/home/user/live}/games/clean-a-cat/tools/cloudcheck; cp /tmp/w/play.mjs qa-play.mjs; cat /tmp/w/lib.luau /tmp/w/$1.luau > /tmp/w/_$2.luau; timeout ${LIMIT:-280} node qa-play.mjs /tmp/w/_$2.luau /tmp/out/$2 "$3" $4 2>&1
