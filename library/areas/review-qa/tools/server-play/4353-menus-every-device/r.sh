#!/bin/bash
# r.sh Size-part ... : render and png
for d in "$@"; do node /tmp/render.mjs /tmp/g/$d && node /tmp/shots.js /tmp/g/$d /tmp/png; done
