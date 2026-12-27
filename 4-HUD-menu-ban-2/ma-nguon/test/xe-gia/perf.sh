#!/bin/sh
# after scenario's car set-up: what the add-on costs while driving
sum() { for p in $(ps | awk '/hud-menu|tcpsvd/ && !/awk/ {print $1}'); do [ -r /proc/$p/status ] || continue
  awk -v c="$(tr '\000' ' ' < /proc/$p/cmdline | cut -c1-48)" '/^VmRSS/ {r=$2} /^RssAnon/ {a=$2} END {printf "  %-50s %5d KB, own %4d KB\n", c, r, a}' /proc/$p/status; done; }
A=$(ps | awk '/hud-menu\/auto.sh/ && !/awk/ {print $1; exit}')
cpu() { awk '{print $14+$15+$16+$17}' /proc/$A/stat; }
echo 6000 > /car/v; echo 160 > /car/s; echo 100 > /car/d; echo 125 > /car/n
echo "== memory"; sum
c0=$(cpu); w0=$(cat /data_persist/hud-menu/* | md5sum); set -- $(cat /proc/uptime); sleep 60; c1=$(cpu)
echo "== recorder: $((c1 - c0)) ticks of 6000 in 60 s of driving"
echo "== answers"; for u in get.js? trips.js? health.js?; do set -- $(cat /proc/uptime); a=${1%.*}${1#*.}; for i in 1 2 3 4 5; do wget -q -O /dev/null "http://127.0.0.1:8767/${u}id=1"; done; set -- $(cat /proc/uptime); b=${1%.*}${1#*.}; echo "  $u $(( (b - a) * 10 / 5 )) ms"; done
echo "== space"; du -sk /data_persist/hud-menu /tmp/hud-menu
