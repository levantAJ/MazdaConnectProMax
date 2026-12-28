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
echo "== power lost at any moment, then run once more"
st /jci/tools/jci-dialog 'case "$*" in *3-button*) usleep 300000; exit $(cat /car/choice) ;; esac; exec sleep 1'; snap > /car/stock
packs; plug moi 0; fire >/dev/null 2>&1; snap > /car/full; cp /jci/tools/jci-dialog /car/dlg
rm -rf /car/save; mkdir /car/save; cp -a /jci /etc /data /tmp/mnt/data_persist /car/save/
# every mv, rm, cp and cat of a file is a place to lose power: the Nth one is done, then all is dead
for a in mv rm cp; do st /car/$a "/bin/busybox $a \"\$@\"; r=\$?; [ -f /car/cut ] || exit \$r; n=\$((\$(/bin/busybox cat /car/n_ops) + 1)); echo \$n > /car/n_ops; if [ \$n = \"\$(/bin/busybox cat /car/cut)\" ]; then /bin/busybox rm -f /car/cut; for p in \$(/bin/busybox ps | /bin/busybox awk '/sda1\\/(run|go)/ && !/awk/ {print \$1}'); do kill -9 \$p 2>/dev/null; done; fi; exit \$r"; done
for a in mv rm cp; do for d in /bin /usr/bin; do [ ! -e $d/$a ] || { /bin/busybox rm $d/$a; /bin/busybox cp /car/$a $d/$a; }; done; done
for d in /bin /usr/bin; do [ ! -e $d/sleep ] || { rm $d/sleep; st $d/sleep '[ "$1" -lt 5 ] 2>/dev/null && exec /bin/busybox sleep $1; exec /bin/busybox sleep 0.2 2>/dev/null'; }; done
n=$FIRST; while :; do
  for x in jci etc data; do (cd /$x && rm -rf ./* 2>/dev/null; cp -a /car/save/$x/. /$x/ 2>/dev/null); done; rm -rf /tmp/mnt/data_persist/* /tmp/mnt/data_persist/.[a-z]*; cp -a /car/save/data_persist/. /tmp/mnt/data_persist/; echo disable > $K/lvds_speed_restriction
  for f in /tmp/*; do [ "$f" = /tmp/mnt ] || rm -rf "$f"; done
  plug gotatca 0; echo 0 > /car/n_ops; echo $n > /car/cut
  setsid sh $U/run.sh --all >/dev/null 2>&1 </dev/null; [ ! -f /car/cut ] || { /bin/busybox rm -f /car/cut; echo "  all $(cat /car/n_ops) file operations cut through"; break; }
  at=$(grep -E ': (dang go|DA GO|LOI)' $U/go-tat-ca-log.txt | tail -n 1); snap | diff /car/stock - >/dev/null && half= || half=" half done"
  for f in /tmp/*; do [ "$f" = /tmp/mnt ] || rm -rf "$f"; done
  if [ -f /jci/scripts/vietmap-ble-before-bds.sh ]; then sh /jci/scripts/vietmap-ble-before-bds.sh >/dev/null 2>&1; [ -f /tmp/vietmap_ble_before_bds.ready ] || bad "cut $n: car would not start"; elif grep -q vietmap-ble-before-bds /jci/sm/sm.conf /jci/sm/sm_WCP.conf; then bad "cut $n: sm.conf calls a script that is gone"; fi
  sh $U/run.sh --all > /car/out 2>&1; stock "cut at operation $n ($at$half)"; grep -hE 'ERROR|LOI' /car/out $U/go-tat-ca-log.txt $U/mazda-map-hud-log.* 2>/dev/null | sort -u
  n=$((n + STEP))
done
[ ! -e /w_fail ] && echo "GO OK"
