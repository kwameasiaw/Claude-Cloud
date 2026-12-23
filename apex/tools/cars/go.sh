#!/bin/bash
# go.sh car paint views [w h spp]
D=$(dirname $0); /opt/bl/bin/python $D/build.py $1 && /opt/bl/bin/python $D/render.py $D/../../game/assets/cars/$1.glb /tmp/claude-0/s/091776857020/scratchpad/$1.jpg $3 $2 ${4:-800} ${5:-450} ${6:-20} 2>&1 | grep -iE "error|Trace" -A5
