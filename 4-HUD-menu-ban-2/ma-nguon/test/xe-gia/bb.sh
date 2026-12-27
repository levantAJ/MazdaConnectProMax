cd /s; [ -d busybox-1.19.2 ] || tar xf busybox.tar.bz2; cd busybox-1.19.2; make defconfig >/dev/null 2>&1
off() { sed -i "s/^CONFIG_$1=y/# CONFIG_$1 is not set/" .config; }
sed -i 's/^# CONFIG_STATIC is not set/CONFIG_STATIC=y/' .config
for c in FEATURE_MOUNT_NFS FEATURE_INETD_RPC SH_MATH_SUPPORT_64 $OFF; do off $c; done
yes '' | make oldconfig >/dev/null 2>&1
grep -n "arith_t;" include/*.h shell/*.h
sed -i 's/^typedef long arith_t;/typedef int arith_t;/' include/*.h shell/*.h
sed -i "s|#include <sys/time.h>|#include <sys/time.h>\n#include <sys/resource.h>|" include/libbb.h; sed -i 's/^typedef long long arith_t;/typedef int arith_t;/; s/"%lld"/"%d"/; s/"%ld"/"%d"/' shell/math.h; make -k -j4 busybox > mk.log 2>&1; grep -E "error|Error" mk.log | head -20; cp busybox /s/busybox && ls -la /s/busybox
