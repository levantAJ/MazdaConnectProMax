#!/bin/sh
# USB pack "Cai dat mo rong": the menu plus the HUD pack it works with.
#   sh run.sh                 Cai / Go bo / Huy dialog
#   sh run.sh --install | --uninstall
# Install:   /data_persist/hud-menu/ (new folder), one marked block in
#            /data/integration/developer_mode_GuiConfig.js, then the HUD pack's
#            own installer (hud/run.sh), which backs up what it replaces.
# Uninstall: takes the menu, its block and its settings away. The HUD pack stays
#            and shows everything, as before the menu.
PATH=/usr/sbin:/usr/bin:/sbin:/bin:/jci/bin
export PATH
umask 022
root=
base=$root/data_persist/hud-menu
hook=$root/data/integration/developer_mode_GuiConfig.js
dialog=$root/jci/tools/jci-dialog
title='Cai dat mo rong'
here=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P) || exit 1
files='menu.js menu.lua boot.sh auto.sh warn.sh loader.js LICENSE-tpms.txt'
created=
hook_changed=
hook_old=/tmp/hud-menu-hook.old
hook_new=/tmp/hud-menu-hook.new

say() { printf '%s\n' "$*"; printf '%s\n' "$*" >> "$here/hud-menu-log.txt" 2>/dev/null || :; }
show() {
    [ -x "$dialog" ] || return 0
    "$dialog" "$1" --title="$title" --text="$2" --no-cancel </dev/null >/dev/null 2>&1 &
}
undo() {
    if [ -n "$hook_changed" ]; then
        if [ -f "$hook_old" ]; then cat "$hook_old" > "$hook"; else rm -f "$hook"; fi
    fi
    [ -z "$created" ] || rm -rf "$base"
    sync
}
fail() {
    undo
    say "LOI: $*"
    show --error "$*"
    exit 1
}
centis() { awk 'NR == 1 { printf "%.0f\n", $1 * 100 }' "$root/proc/uptime"; }

# Our block out of the shared loader file; every other line stays as it is.
# Refuses a file in which our block is not closed.
strip_block() {
    awk '
        /^\/\* hud-menu-loader begin/ { if (b) bad = 1; b = 1; next }
        /^\/\* hud-menu-loader end \*\// { if (!b) bad = 1; b = 0; next }
        !b { print }
        END { exit (bad || b) ? 1 : 0 }' "$1"
}
put_hook() {    # $1 = the new content; empty = the file goes away
    if [ -s "$1" ]; then
        cat "$1" > "$hook.hud-menu" && chmod 644 "$hook.hud-menu" && cmp -s "$1" "$hook.hud-menu" &&
            mv -f "$hook.hud-menu" "$hook"
    else
        rm -f "$hook"
    fi
}
restart() {
    show --info "$1\\nKhoi dong lai sau 5 giay..."
    sync
    sleep 5
    reboot
}

# how the HUD came up at this start: no street names, no places
hud_state() {
    cat "$root/tmp/hud-menu/hud-status"
    awk '/IAP2_RX|CDRP_RX/ { for (i = 1; i <= NF; i++) if ($i ~ /^type=/) n[$i]++; next }
        /CARPLAY_|hud_send|hud sender/ && ++k <= 40 { print }
        END { for (t in n) print t, n[t] }' "$root/tmp/carplay_bridge.log"
}
# for questions about the trip log: plugging the stick in and pressing Huy is enough
mount -o remount,rw "$here" 2>/dev/null || :
{ [ ! -d "$base" ] || { echo '--- so lieu'; hud_state; tail -n 5 "$base/trips"; cat "$base/trip.cur" "$root/tmp/hud-menu/start" "$root/tmp/hud-menu/trip" "$root/tmp/hud-menu/speed" "$root/tmp/hud-menu/fuel"; } >> "$here/hud-menu-log.txt"; sync; } 2>/dev/null || :
action=
case "${1:-}" in
    --install) action=install ;;
    --uninstall) action=uninstall ;;
    '')
        [ -x "$dialog" ] || { say 'Khong mo duoc hop thoai.'; exit 1; }
        shown=$(centis)
        choice=0
        "$dialog" --3-button-dialog --title="$title" \
            --text='Cai menu Cai dat mo rong vao Applications?\nGo bo: xoa menu, HUD van chay nhu cu.' \
            --ok-label='Cai' --cancel-label='Go bo' --button3-label='Huy' >/dev/null 2>&1 || choice=$?
        # a dialog that could not open returns at once with a button's code
        [ "$(($(centis) - shown))" -ge 25 ] || { say 'Hop thoai dong ngay lap tuc, khong lam gi.'; exit 1; }
        case "$choice" in 0) action=install ;; 1) action=uninstall ;; *) exit 0 ;; esac
        ;;
    *) say 'Dung: sh run.sh [--install|--uninstall]'; exit 2 ;;
esac

[ "$(id -u)" = 0 ] || fail 'Can chay bang root tren CMU.'
mount -o remount,rw "$here" 2>/dev/null || :
say "--- $action"
[ -d "$root/data_persist" ] || fail 'Khong thay /data_persist.'
rm -f "$hook_old" "$hook_new"
if [ -e "$hook" ]; then
    [ -f "$hook" ] && [ ! -L "$hook" ] || fail 'File nap menu cua xe khong binh thuong.'
    cp -p "$hook" "$hook_old" || fail 'Khong doc duoc file nap menu.'
    strip_block "$hook" > "$hook_new" || fail 'File nap menu bi do dang. Chua thay doi gi.'
else
    : > "$hook_new"
fi

if [ "$action" = uninstall ]; then
    if [ ! -d "$base" ] && { [ ! -f "$hook" ] || cmp -s "$hook" "$hook_new"; }; then
        say 'Menu chua duoc cai.'
        show --info 'Menu chua duoc cai.'
        exit 0
    fi
    if [ -f "$hook" ]; then
        hook_changed=1
        put_hook "$hook_new" || fail 'Khong go duoc menu khoi file nap.'
        hook_changed=
    fi
    rm -rf "$base" || fail 'Khong xoa duoc thu muc menu.'
    say 'Da go menu. HUD van hien day du nhu truoc.'
    restart 'Da go menu Cai dat mo rong.'
    exit 0
fi

for f in $files; do [ -s "$here/hud-menu/$f" ] || fail "USB thieu file hud-menu/$f."; done
[ -f "$here/hud/run.sh" ] || fail 'USB thieu goi HUD.'
[ -x "$root/usr/bin/lua" ] || fail 'Xe khong co lua.'
command -v tcpsvd >/dev/null 2>&1 || fail 'Xe khong co tcpsvd.'
command -v setsid >/dev/null 2>&1 || fail 'Xe khong co setsid.'

# a second install keeps the settings already chosen
[ -d "$base" ] || { created=1; mkdir "$base" || fail 'Khong tao duoc thu muc menu.'; }
chmod 755 "$base"
for f in $files; do
    cp "$here/hud-menu/$f" "$base/$f.new" && chmod 644 "$base/$f.new" && cmp -s "$here/hud-menu/$f" "$base/$f.new" &&
        mv -f "$base/$f.new" "$base/$f" || fail "Khong chep duoc $f."
done
rm -f "$base/price" "$base/cover.js"     # from earlier versions
# what the HUD pack leaves behind when the power goes in the middle of an install
rm -f "$root"/data_persist/cp-hud-mod/.mazda-map-hud.?????? "$root"/data_persist/oem-aa-mod/.mazda-map-hud.?????? \
    "$root"/data_persist/vietmap-ble-radio/.mazda-map-hud.??????
[ -f "$base/hud.cfg" ] || { printf 'v2 A 11100 00000 11100 05000\n' > "$base/hud.cfg" && chmod 644 "$base/hud.cfg"; } ||
    fail 'Khong luu duoc cai dat mac dinh.'

mkdir -p "${hook%/*}" || fail 'Khong tao duoc thu muc nap menu.'
# the last line of another add-on may lack its line end
[ ! -s "$hook_new" ] || [ -z "$(tail -c 1 "$hook_new")" ] || echo >> "$hook_new"
cat "$here/hud-menu/loader.js" >> "$hook_new" || fail 'Khong chuan bi duoc file nap menu.'
hook_changed=1
put_hook "$hook_new" || fail 'Khong ghi duoc file nap menu.'
sync
say 'Da chep menu, dang cai goi HUD.'

# Restarts the CMU by itself, unless the same HUD files are already there.
if ! sh "$here/hud/run.sh" --install; then
    undo
    say 'LOI: goi HUD khong cai duoc nen menu da duoc go lai. Xem file mazda-map-hud-log.'
    exit 1          # the HUD pack shows its own message
fi
hook_changed=
created=
say 'Cai xong.'
restart 'Da cai menu Cai dat mo rong.'
