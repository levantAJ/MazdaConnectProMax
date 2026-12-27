#!/bin/sh
# Reads the car's speed every 5 s, for these things:
#  "Che do: Auto"     - the city or the highway set: C or H in /tmp/hud-menu/auto
#  "Nhat ky chuyen di" - distance, driving and standing time of each trip
#  "Nhac khi ac quy duoi" - a short notice while the car stands still
# A trip: "1 START END METRES MOVING STANDING MAX FUEL FUELMETRES" (UTC seconds of the
# clock chip, 0 = clock not set; seconds; km/h; ml and metres by the car's own
# trip computer, to be compared with METRES before FUEL is believed). No places are stored.
#   /tmp/hud-menu/trip  the running trip, memory only
#   $base/trip.cur      the running or last trip, saved when the car stops
#   $base/trips         the earlier ones, the newest 200
base=/data_persist/hud-menu
conf=/tmp/hud-menu/hud.cfg
out=/tmp/hud-menu/auto
live=/tmp/hud-menu/trip
seen=/tmp/hud-menu/speed
raw=/tmp/hud-menu/fuel
answer=/tmp/hud-menu/answer
weak=/tmp/hud-menu/battery
dialog=/jci/tools/jci-dialog
rtc=/sys/class/rtc/rtc0/since_epoch
smdb=/jci/smdb/smdb-read
now=C fast=0 slow=0
on= pt= pv=0 state=
fu= fd= fl=0 F=0 FM=0 idle=
bu= low=0 told= still=0 box= boxu=0

put() { now=$1; fast=0 slow=0; echo "$now" > "$out.new" && chmod 644 "$out.new" && mv -f "$out.new" "$out"; }
# $2 becomes the content of $1 in one step, on flash before anything else happens
keep() { echo "$2" > "$1.new" && { fsync "$1.new" || sync; } && mv -f "$1.new" "$1"; }
# "date" starts in 1970 at every power-on; only the clock chip knows the day
clock() {
    t=; [ ! -r "$rtc" ] || read -r t < "$rtc"
    case "$t" in *[!0-9]*) t=0 ;; [1-9]?????????) [ "$t" -ge 1659312000 ] || t=0 ;; *) t=0 ;; esac
}
line() { trip="1 $t0 $t1 $m $((mc / 100)) $((sc / 100)) $mx $((F > 0 ? F : 0)) $FM"; }
# A = the first line of the answer. Through a file: in $(...) the watchdog of BusyBox's
# timeout would hold the pipe for a second more, and one process more is started.
ask() {
    LD_LIBRARY_PATH=/jci/lib:/usr/lib:/lib timeout -t 2 "$smdb" -n "$1" -e "$2" </dev/null >"$answer" 2>/dev/null
    A=; read -r A < "$answer"
}
# The car's current drive: distance (x 0.02 km) and average economy (x 0.1 km/l), so
# litres so far = distance / economy. Both start again with a new drive.
fuel() {
    fu=$u
    ask vdm PID_Drv1Dstnc_curr; D=$A
    ask vdm Drv1AvlFuelE; N=$A
    echo "$D $N" > "$raw"
    case "$D" in ''|*[!0-9]*|0?*|????????*) return ;; esac
    [ "$D" -le 5000000 ] || return
    case "$N" in ''|*[!0-9]*|0*|??????*) N=65535 ;; esac
    if [ "$N" -ge 65535 ]; then
        # no average yet in the first metres of a drive
        if [ -z "$fd" ] && [ "$D" -lt 50 ]; then fd=$D fl=0; fi
        return
    fi
    l=$((D * 200 / N))               # ml
    if [ -z "$fd" ]; then :
    elif [ "$D" -ge "$fd" ]; then F=$((F + l - fl)) FM=$((FM + (D - fd) * 20))
    else F=$((F + l)) FM=$((FM + D * 20))
    fi
    fd=$D fl=$l
}
# the last trip goes on after a break of less than 10 minutes, else a new one starts
begin() {
    k= a= b= c= d= e= f= g= h= x=
    [ ! -f "$base/trip.cur" ] || read -r k a b c d e f g h x < "$base/trip.cur"
    case "$k$a$b$c$d$e$f$g$h" in ''|*[!0-9]*) k= ;; esac
    [ "$k" = 1 ] && [ -n "$f" ] && [ -z "$x" ] || k=
    [ -z "$g" ] || [ -n "$h" ] || k=
    g=${g:-0} h=${h:-0}
    on=1 r=0 hold=0 saved=$u
    if [ -n "$k" ] && [ "$t" -gt 0 ] && [ "$b" -gt 0 ] && [ "$t" -ge "$b" ] && [ $((t - b)) -lt 600 ]; then
        t0=$a m=$c mc=$((d * 100)) sc=$(((e + t - b) * 100)) mx=$f F=$((F + g)) FM=$((FM + h))
        return
    fi
    if [ -n "$k" ] && [ "$c" -ge 300 ]; then
        old=$(tail -n 199 "$base/trips" 2>/dev/null)
        case "$old" in
            '') keep "$base/trips" "1 $a $b $c $d $e $f $g $h" ;;
            *"1 $a $b $c $d $e $f $g $h") ;;
            *) keep "$base/trips" "$old
1 $a $b $c $d $e $f $g $h" ;;
        esac || { on=; return; }     # not saved: keep the old one, try again
    fi
    # warming up belongs to the trip, hours of standing with the engine on do not
    [ $((u - ${idle:-$u})) -lt 60000 ] || F=0 FM=0
    t0=$t m=0 mc=0 sc=0 mx=0
}
# $1 = speed x 100
travel() {
    dt=0
    [ -z "$pt" ] || dt=$((u - pt))
    if [ "$dt" -lt 0 ] || [ "$dt" -gt 1500 ]; then dt=0; fi
    pt=$u
    # every 30 s, and at each stop: the engine may be switched off next
    if [ -z "$fu" ] || [ $((u - fu)) -ge 3000 ] || { [ "$1" -lt 100 ] && [ "$pv" -ge 100 ]; }; then fuel; fi
    if [ "$1" -ge 100 ]; then
        clock
        [ -n "$on" ] || begin
        [ -n "$on" ] || return
        t1=$t
        mc=$((mc + dt)) sc=$((sc + hold)) hold=0
        [ $(($1 / 100)) -le "$mx" ] || mx=$(($1 / 100))
    elif [ -n "$on" ]; then hold=$((hold + dt))
    else pv=0 idle=${idle:-$u}; return
    fi
    r=$((r + (pv + $1) / 2 * dt))    # km/h x 100 x 1/100 s = 1/36000 m
    m=$((m + r / 36000)) r=$((r % 36000)) pv=$1
    line
    echo "$trip" > "$live"
    # flash: at a stop, at most once a minute; on the move and at a long stop every 5 minutes
    if [ "$trip" != "$kept" ] && { { [ "$hold" -gt 0 ] && [ "$hold" -le 12000 ] && [ $((u - saved)) -ge 6000 ]; } || [ $((u - saved)) -ge 30000 ] || [ "$hold" -ge 60000 ]; }; then
        keep "$base/trip.cur" "$trip" && kept=$trip
        saved=$u
    fi
    if [ "$hold" -ge 60000 ]; then on= pv=0 F=0 FM=0 idle=$u; rm -f "$live"; fi
}

# Charge in half percent. Three low readings in a row, 30 s apart, are needed; the
# notice comes once per power-on and once a day, and only after 30 s of standing still:
# a short stop while reversing must not get a window over the parking camera.
battery() {
    [ -z "$bu" ] || [ $((u - bu)) -ge 3000 ] || return
    bu=$u
    limit=; [ ! -f "$base/battery" ] || read -r limit < "$base/battery"
    case "$limit" in 0|60|70) ;; *) limit=50 ;; esac
    ask vdm_vdt_current_data Battery_StateOfCharge; S=$A
    case "$S" in [1-9]|[1-9][0-9]|1[0-9][0-9]|200) ;; *) return ;; esac
    if [ "$S" -lt $((limit * 2)) ]; then low=$((low + 1))
    elif [ "$limit" = 0 ] || [ "$S" -ge $((limit * 2 + 10)) ]; then
        low=0
        [ ! -f "$weak" ] || rm -f "$weak"
    fi
    [ "$low" -ge 3 ] || return
    [ -f "$weak" ] || echo "$S" > "$weak"
    [ -z "$told" ] && [ "$still" -ge 6 ] && [ -x "$dialog" ] || return
    told=1
    clock
    last=; [ ! -f "$base/battery.last" ] || read -r last < "$base/battery.last"
    case "$last" in ''|*[!0-9]*|0?*|???????????*) last=0 ;; esac
    if [ "$t" -gt 0 ] && [ "$t" -ge "$last" ] && [ $((t - last)) -lt 86400 ]; then return; fi
    [ "$t" = 0 ] || keep "$base/battery.last" "$t"
    XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/tmp} timeout -t 12 "$dialog" --info --title='Ac quy yeu' \
        --text="Muc sac ac quy con $((S / 2))%.\\nNen chay xe lau hon hoac di kiem tra ac quy." --no-cancel </dev/null >/dev/null 2>&1 &
    box=$! boxu=$u
}
# the car moves off: the notice goes at once, if that number still is a child of ours
unbox() {
    if [ $((u - boxu)) -ge 1500 ]; then box=; return; fi
    [ -n "$v" ] && [ "$v" -ge 100 ] || return
    pp=; [ ! -r "/proc/$box/stat" ] || read -r x x x pp x < "/proc/$box/stat"
    [ "$pp" != "$$" ] || kill "$box" 2>/dev/null
    box=
}

kept=
put C
while [ -f "$base/auto.sh" ] && [ ! -f "$base/disabled" ]; do
    sleep 5
    read -r u x < /proc/uptime
    u=${u%.*}${u#*.}                 # 1/100 s
    A=; [ ! -x "$smdb" ] || ask vdm_vdt_current_data VehicleSpeed
    v=$A
    # km/h x 100; anything else decides nothing
    case "$v" in
        0|[1-9]|[1-9][0-9]|[1-9][0-9][0-9]|[1-9][0-9][0-9][0-9]|[1-9][0-9][0-9][0-9][0-9]) [ "$v" -le 40000 ] || v= ;;
        *) v= ;;
    esac
    [ "$state" = "${v:+1}" ] && [ -f "$seen" ] || { state=${v:+1}; echo "${state:-0}" > "$seen"; }
    if [ -n "$v" ]; then travel "$v"; else pv=0 pt=; fi
    if [ -n "$v" ] && [ "$v" -lt 100 ]; then still=$((still + 1)); else still=0; fi
    [ -z "$box" ] || unbox
    battery

    cfg=; [ ! -f "$conf" ] || read -r cfg < "$conf"
    case "$cfg" in 'v2 A '*) ;; *) fast=0 slow=0; continue ;; esac
    if [ -z "$v" ]; then fast=0 slow=0
    elif [ "$v" -ge 8000 ]; then fast=$((fast + 1)) slow=0
    elif [ "$v" -lt 5000 ]; then slow=$((slow + 1)) fast=0
    else fast=0 slow=0
    fi
    # 20 s at 80 km/h or more; back after 3 minutes below 50 (a jam, a town)
    if [ "$now" = C ]; then
        [ "$fast" -lt 4 ] || put H
    elif [ "$slow" -ge 36 ]; then put C
    fi
done
