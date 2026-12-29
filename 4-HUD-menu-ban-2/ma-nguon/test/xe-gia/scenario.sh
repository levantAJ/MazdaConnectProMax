#!/bin/sh
# the whole life of the package on a stand-in car, under BusyBox 1.19.2
ok() { echo "  ok: $*"; }
bad() { echo "FAIL: $*"; echo 1 > /w_fail; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1: [$2] != [$3]"; fi; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1: [$2] lacks [$3]" ;; esac; }
st() { printf '#!/bin/sh\n%s\n' "$2" > "$1.n"; chmod 755 "$1.n"; mv -f "$1.n" "$1"; }
# --- stock car
mkdir -p /jci/tools /jci/scripts /jci/sm /jci/bds /jci/smdb /jci/gui/apps/system/js /etc /tmp/mnt/data_persist /root /sys/class 2>/dev/null
ln -s /tmp/mnt/data_persist /data_persist; mkdir -p /car /data
for m in /bin /sbin /usr/bin /usr/sbin; do for a in mount reboot umount; do [ ! -e $m/$a ] || { rm $m/$a; st $m/$a "echo $a \"\$*\" >> /car/log"; }; done; done
st /jci/tools/jci-dialog 'echo "$*" >> /car/dialog; case "$*" in *3-button*) usleep 600000; exit $(cat /car/choice) ;; *Ac\ quy\ yeu*) exec sleep 30 ;; esac; exec sleep 1'
printf 'JCI_SW_VER="74.00.324A"\nJCI_SW_FLAVOR="cmu150_ADR"\n' > /jci/version.ini
cp /src/sm.conf /jci/sm/sm.conf; cp /src/sm.conf /jci/sm/sm_WCP.conf; cp /src/systemApp.js /jci/gui/apps/system/js/
printf '#!/bin/sh\necho stage3\n' > /jci/scripts/stage_3.sh
echo '<x><transport a="1" transportType="UART" serPort="/dev/ttymxc3" phyport="/dev/ttymxc3" initialBaudRate="115200"/></x>' > /jci/bds/BdsConfiguration.xml
printf '<a>\n  <navigation><subscribe>FALSE</subscribe></navigation>\n  <input_devices>\n  </input_devices>\n</a>\n' > /etc/aap_system_attributes.xml
printf '<c><i><name>NaviSupported</name><value>FALSE</value></i><i><name>NaviCompId</name><value>0x5555</value></i></c>\n' > /etc/devmgr_config_master.xml
for n in lvds bus_bcm; do :; done
K=/car/nv; mkdir -p $K
st /jci/scripts/set_lvds_speed_restriction_config.sh "echo \"\$1\" > $K/lvds_speed_restriction"; st /jci/scripts/set_speed_restriction_config.sh "echo \"\$1\" > $K/bus_bcm_speed_restriction"
echo 0 > /car/v; echo 160 > /car/s; echo 0 > /car/d; echo 65535 > /car/n
st /jci/smdb/smdb-read 'case "$2 $4" in "vdm_vdt_current_data VehicleSpeed") cat /car/v;; "vdm_vdt_current_data Battery_StateOfCharge") cat /car/s;; "vdm_vdt_current_data EngClnt_Te_Actl") echo 128;; "vdm_vdt_current_data Out-CarTemperature") echo 71;; "vdm PID_Drv1Dstnc_curr") cat /car/d;; "vdm Drv1AvlFuelE") cat /car/n;; *) exit 1;; esac'
snap() { (cd / && find jci etc/aap* etc/devmgr* -type f | sort | xargs md5sum); }
snap > /car/stock
# the HUD answers "no" at first, as after a restart of the CMU alone
st /usr/bin/dbus-send 'case "$*" in *GetHUDStatus*) echo x >> /tmp/asked; [ $(wc -l < /tmp/asked) -ge 3 ] && b=1 || b=0; echo "method return sender=x"; echo "   byte $b" ;; esac'
U=/tmp/mnt/sda1
plug() { rm -rf $U/* ; cp -r /src/$1/. $U/; echo $2 > /car/choice; }
# as the car does it: the .up file's name is expanded by a shell
fire() { for f in $U/*.up; do n=${f##*/}; done; HOME=/root sh -c ": \"$n\"" ; }
boot() { killall tcpsvd 2>/dev/null; for p in $(ps | awk '/hud-menu\/(boot|auto)/ && !/awk/ {print $1}'); do kill $p 2>/dev/null; done; for f in /tmp/*; do [ "$f" = /tmp/mnt ] || rm -rf "$f"; done; sh /jci/scripts/vietmap-ble-before-bds.sh; [ -f /tmp/vietmap_ble_before_bds.ready ] || bad "bds would wait for ever"; }
get() { wget -q -O - "http://127.0.0.1:8767/$1id=1&_=1" 2>/dev/null; }
echo "== the packs already on the car"
plug hudgoc 0; fire; is "HUD pack installed" "$(cat /data_persist/mazda-map-hud.active | cut -c1-20)" "mazda-map-hud-backup"
[ -f /data_persist/vietmap-ble-radio/vietmap-h50 ] && ok "original pack brought vietmap-h50" || bad "no vietmap-h50 to begin with"
plug cpu 0; fire; has "CPU Optimizer on" "$(cat /jci/sm/sm.conf)" 'name="jcidvd" path="/jci/jcidvd.so" autorun="no"'
plug nodisc 0; fire; has "notice hidden" "$(cat /jci/gui/apps/system/js/systemApp.js)" "No More Disclaimer"
cp /jci/sm/sm.conf /car/sm.before; cp /jci/gui/apps/system/js/systemApp.js /car/app.before; : > /car/dialog
echo "== first install over them"
plug moi 0; : > /car/log; fire
is "service file untouched" "$(md5sum < /jci/sm/sm.conf)" "$(md5sum < /car/sm.before)"
is "restart asked" "$(grep -c reboot /car/log)" 2
is "H50 files gone from the car" "$(ls /data_persist/vietmap-ble-radio | tr '\n' ' ')" "early.sh enable-auto "
is "nothing calls H50" "$(cat /jci/scripts/vietmap-ble-*.sh /data_persist/vietmap-ble-radio/early.sh | grep -cE 'vietmap-h50|tpmsbt|WireParam')" 0
sh /jci/scripts/vietmap-ble-start.sh; is "receiver service ends at once" $? 0
tail -n 4 $U/hud-menu-log.txt; grep ERROR $U/mazda-map-hud-log.* && bad "HUD log"
is "new CarPlay library" "$(md5sum < /data_persist/cp-hud-mod/libpatch-blmjcicarplay.so)" "$(md5sum < /src/moi/hud/cp-hud-mod/libpatch-blmjcicarplay.so)"
is "settings" "$(cat /data_persist/hud-menu/hud.cfg)" "v2 A 11100 00000 11100 05000"
echo "== first boot"
boot; sleep 1; is "settings in memory at once" "$(cat /tmp/hud-menu/hud.cfg)" "v2 A 11100 00000 11100 05000"
[ ! -e /tmp/vietmap-ble-radio ] && ok "Bluetooth path left alone" || bad "radio touched"
sleep 14; has "service answers" "$(get get.js?)" '"ok":true,"off":0,"mode":"A","auto":"C"'
has "no trips yet" "$(get trips.js?)" '"trips":[]'; has "health" "$(get health.js?)" '"health":[80,88,31]'
has "set" "$(get 'set.js?k=hdist&v=2000&')" '"dist":2000'; is "saved" "$(cat /data_persist/hud-menu/hud.cfg)" "v2 A 11100 00000 11100 02000"
is "in memory" "$(cat /tmp/hud-menu/hud.cfg)" "$(cat /data_persist/hud-menu/hud.cfg)"
has "always everything" "$(get 'set.js?k=mode&v=3&')" '"mode":"F"'; is "the HUD reads it" "$(cat /tmp/hud-menu/hud.cfg)" "v2 C 11100 00000 11100 00000"; boot; sleep 14; is "kept over a restart" "$(cat /tmp/hud-menu/hud.cfg)" "v2 C 11100 00000 11100 00000"; has "back" "$(get 'set.js?k=mode&v=0&')" '"mode":"A"'; is "own choice again" "$(cat /tmp/hud-menu/hud.cfg)" "$(cat /data_persist/hud-menu/hud.cfg)"; is "old switch gone" "$(get 'set.js?k=full&v=1&')" ""
has "arrow off" "$(get 'set.js?k=carrow&v=0&')" '"c":{"road":1,"short":1,"arrow":0,"num":1'; is "the HUD reads that" "$(cut -c6-10 /tmp/hud-menu/hud.cfg)" 11110; get 'set.js?k=carrow&v=1&' >/dev/null; is "no cover switch" "$(get 'set.js?k=cover&v=0&')" ""; echo 'window.HUDMENU_COVER=0;' > /data_persist/hud-menu/cover.js; has "start log" "$(get 'log.js?d=n1d20h45c98&')" '"ok":true'; is "in memory" "$(cat /tmp/hud-menu/start)" "n1d20h45c98"
has "touch off" "$(get 'set.js?k=touch&v=0&')" '"ok"'; is "price refused" "$(get 'set.js?k=price&v=20500&')" ""; echo 20500 > /data_persist/hud-menu/price
has "notice back" "$(get 'set.js?k=warn&v=0&')" '"ok":true'; is "app file as stock" "$(md5sum < /jci/gui/apps/system/js/systemApp.js)" "$(md5sum < /src/systemApp.js)"
has "notice hidden again" "$(get 'set.js?k=warn&v=1&')" '"warn":1'; is "same as before" "$(md5sum < /jci/gui/apps/system/js/systemApp.js)" "$(md5sum < /car/app.before)"
is "bad request" "$(get 'set.js?k=off&v=1;reboot&')" ""
echo "== a drive: 72 km/h for 65 s, then a stop with a weak battery"
echo 0 > /car/d; echo 125 > /car/n; sleep 31; echo 7200 > /car/v; sleep 32; echo 32 > /car/d; sleep 33; echo 65 > /car/d; echo 80 > /car/s; echo 0 > /car/v; : > /car/dialog
sleep 12; L=$(cat /tmp/hud-menu/trip); echo "  live: $L"; set -- $L; [ "$4" -gt 1150 ] && [ "$4" -lt 1450 ] && ok "distance $4 m" || bad "distance $4"; [ "$8" -gt 60 ] && [ "$8" -lt 140 ] && ok "fuel $8 ml" || bad "fuel $8"
is "on flash at the stop" "$(cut -d' ' -f1-4 /data_persist/hud-menu/trip.cur)" "$(cut -d' ' -f1-4 /tmp/hud-menu/trip)"
has "in the menu" "$(get trips.js?)" "\"live\":true"
sleep 105; has "weak battery notice" "$(cat /car/dialog)" 'Muc sac ac quy con 40%.\nNen'; is "once" "$(grep -c 'Ac quy yeu' /car/dialog)" 1; has "in the menu" "$(get get.js?)" '"low":true'
ps | grep -c "jci-dialog" | grep -q "^[01]$" && ok "notice closed by itself" || { sleep 8; ps | grep "[j]ci-dialog" && bad "notice still open"; }
echo "== stick in, Huy"
printf "[lib] CARPLAY_HUD_BUS_READY\n[lib] CARPLAY_IAP2_RX type=0x8059 bytes=1\n[lib] CARPLAY_IAP2_RX type=0x8059 bytes=1\n" > /tmp/carplay_bridge.log; plug moi 2; : > /car/log; fire; has "figures on the stick" "$(cat $U/hud-menu-log.txt)" "so lieu"; is "HUD state" "$(awk '{ print $2 }' /tmp/hud-menu/hud-status | tr "\n" " ")" "0 0 1 "; has "HUD state on the stick" "$(cat $U/hud-menu-log.txt)" "CARPLAY_HUD_BUS_READY"; has "guidance counted" "$(cat $U/hud-menu-log.txt)" "type=0x8059 2"; has "start-up screens" "$(cat $U/hud-menu-log.txt)" "n1d20h45c98"; has "raw" "$(tail -n 1 $U/hud-menu-log.txt)" "65 125"; is "no restart" "$(grep -c reboot /car/log)" 0
echo "== install again, boot, last trip still there"
plug moi 0; fire; is "settings kept" "$(cat /data_persist/hud-menu/hud.cfg)" "v2 A 11100 00000 11100 02000"; [ ! -e /data_persist/hud-menu/price ] && [ ! -e /data_persist/hud-menu/cover.js ] && ok "old files gone" || bad "price or cover left"
boot; sleep 15; has "trip" "$(get trips.js?)" '"live":false,"speed":true'; has "trip kept" "$(get trips.js?)" ",$4,"
echo "== an install that fails half way changes nothing"
cp -r /data_persist /car/dp; rm $U/hud/cp-hud-mod/*.so; fire; [ -d /data_persist/hud-menu ] && ok "menu still there" || bad "menu lost"; is "loader still there" "$(grep -c 'hud-menu-loader begin' /data/integration/developer_mode_GuiConfig.js)" 1
echo "== everything off again, in the order of the guide"
plug moi 1; fire; [ ! -e /data_persist/hud-menu ] && [ ! -e /data/integration/developer_mode_GuiConfig.js ] && ok "menu gone" || bad "menu left"
boot; ok "boots without the menu"
plug nodisc 1; fire; plug cpu 1; fire; cp -r /tmp/mnt/data_persist /car/before; plug hudfix 1; fire; is "nothing of the packs loaded" "$(ls /data_persist/oem-aa-mod /data_persist/cp-hud-mod 2>/dev/null | grep -c so)" 0; grep -h ERROR $U/mazda-map-hud-log.*
snap > /car/end; diff /car/stock /car/end | grep -v tpms && bad "system files differ from stock" || ok "system files exactly as stock"
[ ! -e /w_fail ] && echo "SCENARIO OK"
