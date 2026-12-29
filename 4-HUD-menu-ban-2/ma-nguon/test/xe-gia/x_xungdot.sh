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

echo "== conflicts: what the package changes, listens on and leaves running, next to the other packs"
plug hudgoc 0; fire >/dev/null 2>&1; plug cpu 0; fire >/dev/null 2>&1; plug nodisc 0; fire >/dev/null 2>&1; boot; sleep 1
all() { find / -xdev \( -path /proc -o -path /sys -o -path /car -o -path /src -o -path /dev -o -path /tmp/mnt/sda1 \) -prune -o \( -type f -o -type l \) -print | grep -v '^/w_fail$' | sort | xargs md5sum 2>/dev/null; }
all > /car/f0; ps | awk '{$1="";print}' | sort > /car/p0
plug moi 0; fire >/dev/null 2>&1; boot; sleep 15
for r in 'set.js?k=cdist&v=500&' 'set.js?k=cdist&v=0&' 'set.js?k=mode&v=1&' 'set.js?k=mode&v=0&' 'set.js?k=mode&v=3&' 'set.js?k=mode&v=0&' 'set.js?k=carrow&v=0&' 'set.js?k=cnum&v=0&' 'set.js?k=carrow&v=1&' 'set.js?k=cnum&v=1&' 'log.js?d=n1h2c3&' 'set.js?k=off&v=1&' 'set.js?k=off&v=0&' 'set.js?k=battery&v=60&' 'set.js?k=touch&v=0&' 'set.js?k=warn&v=0&' 'set.js?k=warn&v=1&' 'trips.js?' 'health.js?'; do has "$r" "$(get "$r")" '"ok":true'; done
get 'set.js?k=touch&v=1&' >/dev/null      # no nvram here to read it back from: svc.py checks that
all > /car/f1
diff /car/f0 /car/f1 | awk '/^[-+][0-9a-f]/ {print $2}' | sort -u > /car/changed
grep -vE '^/tmp/mnt/data_persist/(hud-menu/|mazda-map-hud|vietmap-ble-radio/(tpmsbt|vietmap-h50|H50WireParameters.bin|early.sh)$|cp-hud-mod/libpatch-blmjcicarplay.so$|oem-aa-mod/libpatch-blmjciaapa.so$|startup-disclaimer)|^/data/integration/developer_mode_GuiConfig.js$|^/jci/scripts/vietmap-ble-start.sh$|^/tmp/(hud-menu/|vietmap)' /car/changed > /car/foreign
echo "  changed or new: $(grep -vc '^/tmp/mnt/data_persist/hud-menu/' /car/changed) files outside our folder:"; grep -v '^/tmp/mnt/data_persist/hud-menu/' /car/changed | sed 's/^/    /'
[ "$(grep -c "^/tmp/mnt/data_persist/vietmap-ble-radio/vietmap-h50$" /car/changed)" = 1 ] && ok "the check sees what the package does change" || bad "the check is blind"
# the Android Auto library: 34 bytes of its letter table (Vietnamese street names), nothing else
is "Android Auto library: letters only" "$(cmp -l /src/hudgoc/oem-aa-mod/libpatch-blmjciaapa.so /data_persist/oem-aa-mod/libpatch-blmjciaapa.so | awk '$1 < 68800 || $1 > 68990 {bad++} {n++} END {print n, bad + 0}')" "34 0"
is "no file of the system or of another pack changed" "$(cat /car/foreign)" ""
is "only our port, only inside the car" "$(netstat -ltn | awk '/LISTEN/ {print $4}')" "127.0.0.1:8767"
is "only our processes" "$(ps | awk '{$1="";print}' | sort | diff /car/p0 - | grep '^+[^+]' | grep -vE 'hud-menu|tcpsvd|sleep|ps|awk|sort|diff|grep|x_xungdot|timeout' )" ""
A=$(ps | awk '/hud-menu\/auto.sh/ && !/awk/ {print $1; exit}'); is "recorder gives way to everything" "$(awk '{print $19}' /proc/$A/stat)" 10
echo x >> /jci/version.ini; all | diff /car/f1 - | grep -q "^+[0-9a-f].*/jci/version.ini" && ok "a changed system file would be seen" || bad "the check is blind"
echo "== the port is taken by another program"
killall tcpsvd; for p in $(ps | awk '/hud-menu\/(boot|auto)/ && !/awk/ {print $1}'); do kill $p; done; rm -rf /tmp/hud-menu
tcpsvd -E 127.0.0.1 8767 /bin/echo other & O=$!; sleep 1; setsid sh /data_persist/hud-menu/boot.sh </dev/null >/dev/null 2>&1 & sleep 26
[ -d /proc/$O ] && ok "the other program is left alone" || bad "killed it"; is "no pile of retries" "$(ps | grep -c '[t]cpsvd -c 4')" 0
[ ! -e /w_fail ] && echo "NO CONFLICT"
