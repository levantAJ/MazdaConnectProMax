#!/bin/sh
[ -f /.dockerenv ] || { echo "only inside the test container"; exit 1; }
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
# install over an older menu build ($OLD), as on the owner's car
B=/data_persist/hud-menu; H=/data/integration/developer_mode_GuiConfig.js
for p in touch hudgoc nodisc cpu; do plug $p 0; fire >/dev/null 2>&1; done
cp /jci/sm/sm.conf /car/sm.before
plug $OLD 0; fire >/dev/null 2>&1; boot; sleep 15; has "$OLD answers" "$(get get.js?)" '"ok":true'
get 'set.js?k=hdist&v=2000&' >/dev/null; get 'set.js?k=croad&v=0&' >/dev/null; get 'set.js?k=mode&v=2&' >/dev/null
is "old settings stored" "$(cat $B/hud.cfg)" "v2 H 10100 00000 11100 02000"
[ "$FULL" != 1 ] || { get 'set.js?k=full&v=1&' >/dev/null; is "old switch stored" "$(cat $B/full)" 1; }
echo "1 1798000000 1798000600 12000 600 0 60 1000 12000" > $B/trips; T=$(md5sum < $B/trips); C=$(cat $B/hud.cfg); echo 'other_addon=1;' > /car/o; cat $H >> /car/o; cp /car/o $H
echo "== new build over it, twice"
for r in 1 2; do : > /car/log; plug moi 0; fire >/dev/null 2>&1; [ $(grep -c reboot /car/log) -ge 1 ] && ok "$r restart asked" || bad "$r no restart"; grep -hE 'LOI|ERROR' $U/*log* && bad "$r error in log"
is "$r settings kept" "$(cat $B/hud.cfg)" "$C"; is "$r trips kept" "$(md5sum < $B/trips)" "$T"
for f in $(cd /src/moi/hud-menu && ls); do cmp -s $B/$f /src/moi/hud-menu/$f || bad "$r $f is not the new one"; done; ok "$r menu files compared"
for f in $(cd /src/moi/hud && find cp-hud-mod oem-aa-mod vietmap-ble-radio -type f); do cmp -s /data_persist/$f /src/moi/hud/$f || bad "$r $f is not the new one"; done; ok "$r HUD files compared"
is "$r one loader block" "$(grep -c 'hud-menu-loader begin' $H)$(grep -c 'hud-menu-loader end' $H)" 11; is "$r other add-on kept" "$(grep -c 'other_addon=1;' $H)" 1
is "$r no leftovers" "$(ls -a $B | grep -c '\.new')$(ls -a /data/integration | grep -c '\.hud-menu')" 00; is "$r service file" "$(md5sum < /jci/sm/sm.conf)" "$(md5sum < /car/sm.before)"; done
boot; sleep 15; G=$(get get.js?); has "new build answers" "$G" '"ok":true'
if [ "$FULL" = 1 ]; then has "old switch became the mode" "$G" '"mode":"F"'; is "HUD shows everything" "$(cat /tmp/hud-menu/hud.cfg)" "v2 C 11100 00000 11100 00000"; else has "mode kept" "$G" '"mode":"H"'; is "HUD reads own choice" "$(cat /tmp/hud-menu/hud.cfg)" "$C"; fi
has "trip in the menu" "$(get trips.js?)" ",12000,"
has "back to own highway mode" "$(get 'set.js?k=mode&v=2&')" '"mode":"H"'; is "own choice intact" "$(cat /tmp/hud-menu/hud.cfg)" "$C"
is "one server" "$(ps | grep -c '[t]cpsvd')" 1
echo "== remove everything"; plug gotatca 0; fire >/dev/null 2>&1; [ ! -e $B ] && ok "menu gone" || bad "menu left"; snap > /car/end; diff /car/stock /car/end && ok "system files as stock" || bad "differs from stock"
[ ! -e /w_fail ] && echo "UPGRADE OK"
