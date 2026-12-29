#!/bin/sh
# every test at low priority, one after another; run from the project folder
for n in emu latch inst auto early trip svc web; do nice python3 test/$n.py > "o_$n" 2>&1; echo "rc $?" >> "o_$n"; echo "== $n"; tail -n 2 "o_$n"; done
(cd .. && nice python3 m2/test/emu_glyph.py "$PWD") | tail -n 1

node test/cover.mjs
node test/queue.mjs
