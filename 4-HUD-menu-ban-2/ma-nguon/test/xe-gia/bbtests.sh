printf '#!/bin/sh\nexec /in/car/busybox3 sh "$@"\n' > /usr/local/bin/dash; chmod 755 /usr/local/bin/dash
mkdir /t; cp -r /in/m2 /t/; cd /t/m2; rm -rf test/root test/troot* test/chrome test/chr3; python3 --version; dash -c 'echo ash $((2147483647+1))'
for n in auto trip inst early; do (python3 test/$n.py > o_$n 2>&1; echo "rc $?" >> o_$n) & done; wait; for n in auto trip inst early; do echo "== $n"; tail -n 3 o_$n | cut -c1-500; done
