#!/bin/sh
# USB pack "Go tat ca": takes off everything that was put on the car, in the one
# order that works, with one restart at the end.
#   sh run.sh              Go tat ca / Kiem tra / Huy dialog
#   sh run.sh --all | --check
# Each step is the pack's own uninstaller (go/*.sh, see dong-goi.py): it verifies the
# car's files against its backup and stops, changing nothing, when they do not match.
PATH=/usr/sbin:/usr/bin:/sbin:/bin:/jci/bin
export PATH
umask 022
here=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P) || exit 1
dialog=/jci/tools/jci-dialog
title='Go tat ca'
log=$here/go-tat-ca-log.txt
hook=/data/integration/developer_mode_GuiConfig.js
sysapp=/jci/gui/apps/system/js/systemApp.js
lvds=/jci/scripts/set_lvds_speed_restriction_config.sh
speed=/jci/scripts/set_speed_restriction_config.sh
touch_key=/sys/class/nvram/nv-config/keys/lvds_speed_restriction
watchdog='/sys/class/gpio/Watchdog Disable/value'
lock=/tmp/go-tat-ca.lock
box=

say() { printf '%s\n' "$*"; printf '%s\n' "$*" >> "$log" 2>/dev/null || :; }
close_box() { [ -z "$box" ] || kill "$box" 2>/dev/null; box=; }
show() {    # $1 = --info or --error
    close_box
    [ -x "$dialog" ] || return 0
    "$dialog" "$1" --title="$title" --text="$2" --no-cancel </dev/null >/dev/null 2>&1 &
    box=$!
}
centis() { awk 'NR == 1 { printf "%.0f\n", $1 * 100 }' /proc/uptime; }
stop() { say "LOI: $*"; show --error "$*"; exit 1; }

name_of() {
    case "$1" in
        menu) echo 'Menu Cai dat mo rong' ;;
        cpu) echo 'CPU Optimizer' ;;
        hud) echo 'HUD' ;;
        disc) echo 'An canh bao khoi dong' ;;
        touch) echo 'Cho phep cham khi xe chay' ;;
    esac
}
# Is it on the car now? 0 yes, 1 no. The touch lock cannot always be read: then 2, "khong ro".
# grep also answers 2 when a file is missing, which here just means no.
present() {
    case "$1" in
        menu) [ -e /data_persist/hud-menu ] || grep -q 'hud-menu-loader' "$hook" 2>/dev/null || return 1 ;;
        cpu) [ -d /data_persist/cmu-service-trim/active ] || return 1 ;;
        hud) [ -e /data_persist/mazda-map-hud.active ] ||
            grep -qE 'cp-hud-mod|oem-aa-mod|vietmap_ble' /jci/sm/sm.conf /jci/sm/sm_WCP.conf 2>/dev/null || return 1 ;;
        disc) grep -q '// No More Disclaimer' "$sysapp" 2>/dev/null || return 1 ;;
        touch)
            case "$(tr -d '\000 \n' < "$touch_key" 2>/dev/null)" in
                enable) return 1 ;; disable) return 0 ;; *) return 2 ;;
            esac ;;
    esac
}
take_off() {
    case "$1" in
        menu) sh "$here/go/menu.sh" --uninstall ;;
        cpu) sh "$here/go/cpu.sh" disable ;;
        hud) sh "$here/go/hud.sh" --uninstall ;;
        disc) sh "$here/go/disc.sh" disable ;;
        touch) [ -x "$lvds" ] && [ -x "$speed" ] && "$lvds" enable && "$speed" enable ;;
    esac >> "$log" 2>&1 </dev/null
}

check() {
    text=
    for part in menu cpu hud disc touch; do
        present "$part"
        case $? in 0) state='dang cai' ;; 1) state='khong co' ;; *) state='khong ro' ;; esac
        say "$(name_of "$part"): $state"
        text="$text$(name_of "$part"): $state\\n"
    done
}

take_all() {
    [ "$(id -u)" = 0 ] || stop 'Can chay bang root tren CMU.'
    for f in menu cpu hud disc; do [ -s "$here/go/$f.sh" ] || stop "USB thieu file go/$f.sh. Chua thay doi gi."; done
    [ -d /data_persist ] || stop 'Khong thay /data_persist. Chua thay doi gi.'
    mkdir "$lock" 2>/dev/null || stop 'Dang go o cua so khac.'
    show --info 'Dang go, mat khoang 1 phut.\nKhong rut USB, khong tat may.'
    # The steps leave a writable system partition as it is, so it is opened once here.
    mount -o remount,rw / 2>/dev/null
    case ",$(awk '$2 == "/" { o = $4 } END { print o }' /proc/mounts)," in
        *,rw,*) ;;
        *) rmdir "$lock"; stop 'Khong mo duoc phan he thong de ghi. Chua thay doi gi.' ;;
    esac
    # as the packs do while they write; put back before the restart
    dog=$(cat "$watchdog" 2>/dev/null)
    [ "$dog" != 0 ] || echo 1 > "$watchdog"

    failed=
    for part in menu cpu hud disc touch; do
        name=$(name_of "$part")
        present "$part"
        [ $? -ne 1 ] || { say "$name: khong co, bo qua."; continue; }
        # the HUD's record of sm.conf only matches once CPU Optimizer's edit is out of it
        if [ "$part" = hud ] && present cpu; then
            say "$name: CHUA GO, vi CPU Optimizer chua go duoc."
            failed="$failed\\n- $name"
            continue
        fi
        say "$name: dang go..."
        done=
        for try in 1 2; do
            if take_off "$part"; then
                present "$part"
                case "$?" in 1) done=1 ;; 2) [ "$part" != touch ] || done=1 ;; esac
            fi
            [ -z "$done" ] || break
        done
        if [ -n "$done" ]; then say "$name: DA GO."; else say "$name: LOI, chua go duoc."; failed="$failed\\n- $name"; fi
    done

    # temporary files of an earlier run that lost power; every original is back in place now
    [ -n "$failed" ] || rm -rf /jci/sm/.cmu-service-trim.?????? "$sysapp".update.?????? \
        /jci/sm/.mazda-map-hud.?????? /jci/scripts/.mazda-map-hud.?????? /jci/bds/.mazda-map-hud.?????? \
        /etc/.mazda-map-hud.?????? /data_persist/oem-aa-mod/.mazda-map-hud.?????? \
        /data_persist/cp-hud-mod/.mazda-map-hud.?????? /data_persist/vietmap-ble-radio/.mazda-map-hud.??????
    [ "$dog" != 0 ] || echo 0 > "$watchdog"
    sync
    rmdir "$lock"
    if [ -z "$failed" ]; then
        say 'KET QUA: da go tat ca.'
        show --info 'Da go tat ca. Rut USB ra.\nXe khoi dong lai sau 8 giay...'
        sleep 8
    else
        say "KET QUA: con phan chua go duoc:$failed"
        show --error "Chua go duoc:$failed\\nCac phan khac da go. Giu file go-tat-ca-log.txt tren USB.\\nKhoi dong lai sau 20 giay..."
        sleep 20
    fi
    close_box
    sync
    mount -o remount,ro / 2>/dev/null
    reboot || stop 'Khong khoi dong lai duoc. Hay tat may xe roi mo lai.'
    [ -z "$failed" ]
}

main() {
    action=
    case "${1:-}" in
        --all) action=all ;;
        --check) action=check ;;
        '')
            [ -x "$dialog" ] || { say 'Khong mo duoc hop thoai.'; exit 1; }
            shown=$(centis)
            choice=0
            "$dialog" --3-button-dialog --title="$title" \
                --text='Go menu, HUD, CPU Optimizer, an canh bao va mo cham?\nXe tro ve nhu truoc khi cai, roi khoi dong lai.' \
                --ok-label='Go tat ca' --cancel-label='Kiem tra' --button3-label='Huy' >/dev/null 2>&1 || choice=$?
            # a dialog that could not open returns at once with a button's code
            [ "$(($(centis) - shown))" -ge 25 ] || { say 'Hop thoai dong ngay lap tuc, khong lam gi.'; exit 1; }
            case "$choice" in 0) action=all ;; 1) action=check ;; *) exit 0 ;; esac
            ;;
        *) echo 'Dung: sh run.sh [--all|--check]' >&2; exit 2 ;;
    esac
    mount -o remount,rw "$here" 2>/dev/null
    say "--- $action $(date)"
    if [ "$action" = check ]; then
        check
        show --info "${text}Chua thay doi gi."
        exit 0
    fi
    take_all
}
main "$@"
exit
