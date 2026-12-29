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
# power lost at every point of installing the new build over the old one ($OLD): the car must start, and a second install must finish
B=/data_persist/hud-menu; H=/data/integration/developer_mode_GuiConfig.js
for p in touch hudgoc nodisc cpu $OLD; do plug $p 0; fire >/dev/null 2>&1; done; echo "v2 H 10100 00000 11100 02000" > $B/hud.cfg; echo trip > $B/trips
mkdir /car/save; cp -a /jci /data /tmp/mnt/data_persist /car/save/; cp -a /etc/aap_system_attributes.xml /etc/devmgr_config_master.xml /car/save/
state() { snap; (cd / && find data_persist/hud-menu data_persist/cp-hud-mod data_persist/oem-aa-mod data_persist/vietmap-ble-radio data/integration -type f | sort | xargs md5sum); }
cleartmp() { find /tmp -mindepth 1 -maxdepth 1 ! -name mnt -exec rm -r {} +; }
state > /car/old; plug moi 0; fire >/dev/null 2>&1; state > /car/want
for a in mv rm cp; do for d in /bin /usr/bin; do [ ! -e $d/$a ] || { st /car/$a "/bin/busybox $a \"\$@\"; r=\$?; [ -f /car/cut ] || exit \$r; n=\$((\$(/bin/busybox cat /car/n_ops) + 1)); echo \$n > /car/n_ops; if [ \$n = \"\$(/bin/busybox cat /car/cut)\" ]; then /bin/busybox mv /car/cut /car/cutdone; for p in \$(/bin/busybox ps | /bin/busybox awk '/sda1.*run.sh/ && !/awk/ {print \$1}'); do kill -9 \$p 2>/dev/null; done; fi; exit \$r"; /bin/busybox mv -f /car/$a $d/$a; }; done; done
for d in /bin /usr/bin; do [ ! -e $d/sleep ] || st $d/sleep 'exec /bin/busybox usleep 100000'; done
n=$FIRST; while :; do
  find /jci /data /tmp/mnt/data_persist -mindepth 1 -maxdepth 1 -exec rm -r {} +
  cp -a /car/save/jci/. /jci/; cp -a /car/save/data/. /data/; cp -a /car/save/data_persist/. /tmp/mnt/data_persist/; cp -a /car/save/*.xml /etc/
  cleartmp; state | diff /car/old - >/dev/null || { bad "test itself: old state not restored"; break; }
  plug moi 0; echo 0 > /car/n_ops; echo $n > /car/cut
  setsid sh $U/run.sh --install >/dev/null 2>&1 </dev/null; [ ! -f /car/cut ] || { /bin/busybox mv /car/cut /car/cutdone; echo "  all $(cat /car/n_ops) file operations cut through"; break; }
  /bin/busybox usleep 200000; F=; cleartmp
  sh /jci/scripts/vietmap-ble-before-bds.sh >/dev/null 2>&1; [ -f /tmp/vietmap_ble_before_bds.ready ] || { F=1; bad "cut $n: car would not start normally"; }
  for s in $(grep -ho 'path="/jci/scripts/[^"]*"' /jci/sm/sm.conf /jci/sm/sm_WCP.conf | cut -d'"' -f2 | sort -u); do case $s in *vietmap*) [ -s $s ] || { F=1; bad "cut $n: sm.conf calls $s which is gone"; } ;; esac; done
  l=$(grep -c 'hud-menu-loader begin' $H)$(grep -c 'hud-menu-loader end' $H); [ "$l" = 11 ] || { F=1; bad "cut $n: loader block $l"; }
  for f in hud-menu/menu.js hud-menu/menu.lua hud-menu/boot.sh hud-menu/auto.sh hud-menu/warn.sh hud/cp-hud-mod/libpatch-blmjcicarplay.so; do t=/data_persist/${f#hud/}; cmp -s $t /src/moi/$f || cmp -s $t /src/$OLD/$f || { F=1; bad "cut $n: $f is neither old nor new"; }; done
  half=$(state | diff /car/want - | grep -c '^[+-][^+-]')
  for p in $(ps | awk '/hud-menu\/(boot|auto)|tcpsvd/ && !/awk/ {print $1}'); do kill $p 2>/dev/null; done; cleartmp
  sh $U/run.sh --install > /car/out 2>&1; state | diff /car/want - > /car/d2 && [ -z "$F" ] && echo "  ok: cut $n ($half lines from done)" || { bad "cut $n: second install"; head -20 /car/d2; grep -hE 'ERROR|LOI' /car/out $U/*log* | sort -u; }
  n=$((n + STEP))
done
[ ! -e /w_fail ] && echo "CUT OK"
