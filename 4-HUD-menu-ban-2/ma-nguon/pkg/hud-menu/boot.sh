#!/bin/sh
# "Cai dat HUD": the menu's save service. early.sh of the HUD pack starts this
# in the background at every boot. To switch it off: touch /data_persist/hud-menu/disabled
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH
umask 022
base=/data_persist/hud-menu
run=/tmp/hud-menu
key=/sys/class/nvram/nv-config/keys/lvds_speed_restriction
[ ! -f "$base/disabled" ] || exit 0
mkdir "$run" 2>/dev/null || exit 0      # one copy per boot
# what the touch lock was at this boot: the menu offers a restart if it changes
if [ -f "$key" ]; then tr -d '\000' < "$key" > "$run/touch-boot"; else echo enable > "$run/touch-boot"; fi
# the settings, before CarPlay starts; also brings an older file up to date
/usr/bin/lua "$base/menu.lua" init </dev/null
sleep 12
[ ! -f "$base/auto.sh" ] || nice -n 10 sh "$base/auto.sh" </dev/null >/dev/null 2>&1 &
while [ -f "$base/menu.lua" ] && [ ! -f "$base/disabled" ]; do
    tcpsvd -c 4 -E 127.0.0.1 8767 /usr/bin/lua "$base/menu.lua"
    sleep 10
done
