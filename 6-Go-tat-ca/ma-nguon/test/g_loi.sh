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
U=/tmp/mnt/sda1
plug() { rm -rf $U/* ; cp -r /src/$1/. $U/; echo $2 > /car/choice; }
# as the car does it: the .up file's name is expanded by a shell
fire() { for f in $U/*.up; do n=${f##*/}; done; HOME=/root sh -c ": \"$n\"" ; }
boot() { killall tcpsvd 2>/dev/null; for p in $(ps | awk '/hud-menu\/(boot|auto)/ && !/awk/ {print $1}'); do kill $p 2>/dev/null; done; for f in /tmp/*; do [ "$f" = /tmp/mnt ] || rm -rf "$f"; done; sh /jci/scripts/vietmap-ble-before-bds.sh; [ -f /tmp/vietmap_ble_before_bds.ready ] || bad "bds would wait for ever"; }
get() { wget -q -O - "http://127.0.0.1:8767/$1id=1&_=1" 2>/dev/null; }
# readable touch lock and watchdog, as on the car
/bin/busybox mount -t tmpfs none /sys/class && { mkdir -p "/sys/class/gpio/Watchdog Disable" /sys/class/nvram/nv-config/keys; echo 0 > "/sys/class/gpio/Watchdog Disable/value"; K=/sys/class/nvram/nv-config/keys; } || bad "no /sys/class"
st /jci/scripts/set_lvds_speed_restriction_config.sh "echo \"\$1\" > $K/lvds_speed_restriction"; st /jci/scripts/set_speed_restriction_config.sh "echo \"\$1\" > $K/bus_bcm_speed_restriction"
echo enable > $K/lvds_speed_restriction
touchkey() { cat $K/lvds_speed_restriction; }
snap > /car/stock
packs() { for p in touch hudgoc nodisc cpu; do plug $p 0; fire >/dev/null 2>&1; done; echo 0 > '/sys/class/gpio/Watchdog Disable/value'; }
stock() { snap > /car/end; diff /car/stock /car/end > /car/d1 && [ "$(touchkey)" = enable ] && ok "$1: system files and touch lock exactly as stock" || { bad "$1: not stock"; cat /car/d1; touchkey; }; }
changed_from_stock() { snap | diff /car/stock - >/dev/null && bad "$1: the packs are not on" || ok "$1: packs are on"; }
echo "== the car as it is today: no menu yet; Kiem tra and Huy change nothing"
packs; snap > /car/a; plug gotatca 1; : > /car/log; fire; snap | diff /car/a - >/dev/null && ok "check changes nothing" || bad "check changed"; is "four on, menu not" "$(grep -c 'dang cai' $U/go-tat-ca-log.txt) $(grep -c 'khong co' $U/go-tat-ca-log.txt)" "4 1"
echo 2 > /car/choice; fire; snap | diff /car/a - >/dev/null && ok "cancel changes nothing" || bad "cancel changed"; is "no restart" "$(grep -c reboot /car/log)" 0
cp /jci/tools/jci-dialog /car/dlg; st /jci/tools/jci-dialog 'exit 0'; fire; snap | sed '/jci-dialog/d' > /car/b; sed '/jci-dialog/d' /car/a | diff - /car/b >/dev/null && ok "a dialog that dies at once does nothing" || bad "ran without an answer"; cp -p /car/dlg /jci/tools/jci-dialog
rm $U/go/hud.sh; echo 0 > /car/choice; fire; snap | diff /car/a - >/dev/null && ok "incomplete stick changes nothing" || bad "changed"; [ ! -e /tmp/go-tat-ca.lock ] && ok "no lock left" || bad lock
plug gotatca 0; fire; stock "today's car"
echo "== sm.conf edited by something else: CPU stays, HUD waits, the rest goes"
packs; plug moi 0; fire >/dev/null 2>&1; cp -p /jci/sm/sm.conf /car/sm; echo '<!-- x -->' >> /jci/sm/sm.conf; md5sum /jci/sm/* /etc/aap* > /car/m; plug gotatca 0; : > /car/dialog; : > /car/log; fire
is "untouched" "$(md5sum /jci/sm/* /etc/aap*)" "$(cat /car/m)"; is "app file stock" "$(md5sum < /jci/gui/apps/system/js/systemApp.js)" "$(md5sum < /src/systemApp.js)"; is "touch lock" "$(touchkey)" enable; [ ! -e /data_persist/hud-menu ] && ok "menu gone" || bad menu
[ -f /data_persist/cp-hud-mod/libpatch-blmjcicarplay.so ] && ok "HUD still whole" || bad "half a HUD"; has "names them" "$(cat /car/dialog)" 'Chua go duoc:\n- CPU Optimizer\n- HUD'; grep -vE '^[0-9]' $U/go-tat-ca-log.txt | tail -n 12; is "one restart" "$(grep -c reboot /car/log)" 1; is "watchdog back" "$(cat '/sys/class/gpio/Watchdog Disable/value')" 0
echo "== put right, run again: finishes"; cp -p /car/sm /jci/sm/sm.conf; fire; stock "after repair"
echo "== a HUD file edited"; packs; echo '<!-- y -->' >> /etc/devmgr_config_master.xml; plug gotatca 0; : > /car/dialog; fire; has "names HUD" "$(cat /car/dialog)" 'Chua go duoc:\n- HUD\n'; sed -i '/<!-- y -->/d' /etc/devmgr_config_master.xml; fire; stock "after HUD repair"
[ ! -e /w_fail ] && echo "GO OK"
