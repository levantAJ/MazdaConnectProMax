#!/bin/sh
# "Che do: Auto" - decides between the city and the highway set, every 5 s.
# Writes C or H to /tmp/hud-menu/auto (memory, not flash); the HUD library reads it.
# Uses the VietMap speed limit while it is live, and the car's own speed.
base=/data_persist/hud-menu
conf=/tmp/hud-menu/hud.cfg
out=/tmp/hud-menu/auto
live=/tmp/vietmap-ble-radio/vm_spl_live
limit=/tmp/vietmap-ble-radio/spl.txt
smdb=/jci/smdb/smdb-read
now=C fast=0 town=0 slow=0 last=

put() { now=$1; fast=0 town=0 slow=0; echo "$now" > "$out.new" && chmod 644 "$out.new" && mv -f "$out.new" "$out"; }
# n = the number in $1 if it is one, up to $2; else $3 (no subshell: this runs all day)
number() { n=$3; case "$1" in ''|*[!0-9]*|??????*) ;; *) [ "$1" -gt "$2" ] || n=$1 ;; esac; }

put C
while [ -f "$base/auto.sh" ] && [ ! -f "$base/disabled" ]; do
    sleep 5
    cfg=; [ ! -f "$conf" ] || read -r cfg < "$conf"
    case "$cfg" in 'v2 A '*) ;; *) fast=0 town=0 slow=0 last=; continue ;; esac
    # the receiver renews this number every few seconds while the dashcam is connected
    beat=; [ ! -f "$live" ] || read -r beat < "$live"
    L=0
    if [ -n "$beat" ] && [ "$beat" != "$last" ]; then
        l=; [ ! -f "$limit" ] || read -r l < "$limit"
        number "$l" 250 0; L=$n
    fi
    last=$beat
    # the car's speed, only when it can change the answer
    v=-1
    if [ "$L" -eq 0 ] || { [ "$L" -ge 80 ] && [ "$now" = C ]; } || { [ "$L" -le 60 ] && [ "$now" = H ]; }; then
        [ ! -x "$smdb" ] || v=$(LD_LIBRARY_PATH=/jci/lib:/usr/lib:/lib timeout -t 2 "$smdb" -n vdm_vdt_current_data -e VehicleSpeed </dev/null 2>/dev/null)
        number "$v" 40000 -100; v=$((n / 100))
    fi

    want=
    if [ "$L" -ge 80 ]; then
        # a slow stretch on a fast road (a jam) keeps the highway set
        if [ "$v" -ge 70 ] || { [ "$v" -lt 0 ] && [ "$L" -ge 90 ]; }; then want=fast; fi
    elif [ "$L" -gt 0 ]; then
        if [ "$L" -le 60 ] && [ "$v" -lt 80 ]; then want=town; fi
    elif [ "$v" -ge 80 ]; then want=fast
    elif [ "$v" -ge 0 ] && [ "$v" -lt 50 ]; then want=slow
    fi
    case "$want" in
        fast) fast=$((fast + 1)) town=0 slow=0 ;;
        town) town=$((town + 1)) fast=0 slow=0 ;;
        slow) slow=$((slow + 1)) fast=0 town=0 ;;
        *) fast=0 town=0 slow=0 ;;
    esac
    # 20 s of the same answer; without a speed limit, 3 minutes of slow driving
    if [ "$now" = C ]; then
        [ "$fast" -lt 4 ] || put H
    elif [ "$town" -ge 4 ] || [ "$slow" -ge 36 ]; then put C
    fi
done
