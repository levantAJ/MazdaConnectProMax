cd /private/tmp/claude-504/s/562772551632/scratchpad
I="0 1 2 3 4 5 6 7 8 9"
for i in $I; do docker rm -f c_md$i >/dev/null 2>&1; docker run -d --name c_md$i --cap-add SYS_ADMIN --security-opt apparmor=unconfined -e FIRST=$((i+1)) -e STEP=10 -v $PWD/car/w:/src:ro --tmpfs /tmp/mnt/sda1:rw,size=16m cmu-test sh /src/g_matdien.sh >/dev/null; done
E=$(($(date +%s)+100)); for i in $I; do L=$((E-$(date +%s))); [ $L -gt 1 ] || L=1; timeout $L docker wait c_md$i >/dev/null || echo "md$i still running"; docker logs c_md$i > car/res_md$i.log 2>&1; done
cat car/res_md*.log | grep -c '  ok: cut'; cat car/res_md*.log | grep -E 'GO OK|cut through' | sort | uniq -c
grep -hE 'ok: cut' car/res_md*.log | sed 's/:.*(/ (/; s/):.*//' | sort | uniq -c
grep -hE 'FAIL|ERROR|LOI' car/res_md*.log | cut -c1-260 | sort | uniq -c | sort -rn | head -40
