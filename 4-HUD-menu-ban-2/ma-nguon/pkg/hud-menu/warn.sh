#!/bin/sh
# From the "No disclaimer" USB pack, unchanged except that it does not restart
# the CMU. Same backups, so that pack can still undo this and the other way round.
PATH=/usr/bin:/bin:/usr/sbin:/sbin
LC_ALL=C
export PATH LC_ALL
umask 077

TARGET=/jci/gui/apps/system/js/systemApp.js
BACKUP_DIR=/data_persist/startup-disclaimer-backups
ACTIVE=$BACKUP_DIR/active-backup
DIALOG=/jci/tools/jci-dialog
MOUNTINFO=/proc/self/mountinfo
LOCK=/tmp/startup-disclaimer.lock
LOG=/data_persist/startup-disclaimer-update.log
WORK=
STAGE=
ACTIVE_STAGE=
LOCKED=
REMOUNTED=

uptime_centiseconds() {
    awk 'NR == 1 && $1 ~ /^[0-9]+[.][0-9]+$/ { printf "%.0f\n", $1 * 100; ok = 1 }
         END { if (!ok) exit 1 }' /proc/uptime
}

log() { printf '%s\n' "$*"; }

show_dialog() {
    if [ "$interactive" = yes ]; then
        body=$(printf '%s\n' "$1" | fold -s -w 42 | awk '
            NR > 1 { printf "%s", "\\n" }
            { printf "%s", $0 }
        ')
        "$DIALOG" --info --title="Startup Disclaimer" --text="$body" --no-cancel </dev/null &
    fi
}

fail() {
    log "ERROR: $*"
    printf 'ERROR: %s\nLog: %s\n' "$*" "$LOG" >&3
    show_dialog "Update failed: $* Log: $LOG"
    exit 1
}

cleanup() {
    [ -z "$STAGE" ] || rm -f "$STAGE"
    [ -z "$ACTIVE_STAGE" ] || rm -f "$ACTIVE_STAGE"
    if [ -n "$WORK" ]; then
        rm -f "$WORK/original.js" "$WORK/updated.js"
        rmdir "$WORK"
    fi
    if [ -n "$REMOUNTED" ]; then
        mount -o remount,ro / || printf 'ERROR: Cannot restore read-only root.\n' >&2
    fi
    [ -z "$LOCKED" ] || rmdir "$LOCK"
}

check_mount() {
    root_mode=
    while IFS=' ' read -r mount_id parent_id device mount_root point options rest; do
        case "$point" in
            /)
                case ",$options," in
                    *,ro,*) root_mode=ro ;;
                    *,rw,*) root_mode=rw ;;
                esac
                ;;
            ?*)
                case "$TARGET" in
                    "$point"|"$point"/*) fail "A separate mount covers $TARGET ($point)." ;;
                esac
                ;;
        esac
    done < "$MOUNTINFO" || fail "Cannot read mount information."
    [ -n "$root_mode" ] || fail "Cannot determine root mount permissions."
}

show_success() {
    log "$1"
    printf '%s\nLog: %s\n' "$1" "$LOG" >&3
    show_dialog "$1"
}

interactive=no
case $#:${1-} in
    0:)
        interactive=yes
        [ -x "$DIALOG" ] || { echo 'jci-dialog is unavailable.' >&2; exit 1; }
        shown=$(uptime_centiseconds) || exit 1
        answer=0
        "$DIALOG" --3-button-dialog --title="Startup Disclaimer" \
            --text='Enable hides the startup disclaimer.\nDisable restores the disclaimer.\nThe CMU restarts after either change.' \
            --ok-label=Enable --cancel-label=Disable --button3-label=Cancel >/dev/null 2>&1 || answer=$?
        case "$answer" in
            0) action=enable ;;
            1) action=disable ;;
            2) exit 0 ;;
            *) exit 1 ;;
        esac
        # jci-dialog can exit immediately with a button's status when it fails to open.
        answered=$(uptime_centiseconds) || exit 1
        [ "$((answered - shown))" -ge 25 ] || exit 0
        ;;
    1:enable) action=enable ;;
    1:disable) action=disable ;;
    1:cancel) exit 0 ;;
    *) echo 'Usage: sh run.sh [enable|disable|cancel]' >&2; exit 2 ;;
esac

exec 3>&2
if ! ( : >> "$LOG" ) 2>/dev/null; then
    LOG=/tmp/startup-disclaimer-update.log
fi
if ! ( : >> "$LOG" ) 2>/dev/null; then
    fail "Cannot open the update log."
fi
exec >> "$LOG" 2>&1
log "--- Startup disclaimer $action started: $(date) ---"
printf 'Startup disclaimer update started. Log: %s\n' "$LOG" >&3
trap cleanup 0
trap 'exit 1' 1 2 15

[ "$(id -u)" = 0 ] || fail "Run this script as root on the CMU."
mkdir "$LOCK" || fail "Another disclaimer update may be running."
LOCKED=1
check_mount
[ -f "$TARGET" ] && [ ! -L "$TARGET" ] || fail "systemApp.js is missing or a symbolic link."
log "Checking Disclaimer block in $TARGET. Root mount: $root_mode."
WORK=$(mktemp -d /tmp/startup-disclaimer.XXXXXX) || fail "Cannot create work directory."
cp -p "$TARGET" "$WORK/original.js" || fail "Cannot snapshot systemApp.js."

[ -x /usr/bin/lua ] || fail "Lua is unavailable on this CMU."
active_backup=-
if [ -e "$ACTIVE" ] || [ -L "$ACTIVE" ]; then
    [ -f "$ACTIVE" ] && [ ! -L "$ACTIVE" ] || fail "Invalid active backup record."
    IFS= read -r backup_name < "$ACTIVE" || fail "Cannot read active backup record."
    case "$backup_name" in
        backup.*) case "$backup_name" in *[!A-Za-z0-9.]*) fail "Invalid active backup name." ;; esac ;;
        *) fail "Invalid active backup name." ;;
    esac
    active_path=$BACKUP_DIR/$backup_name
    active_backup=$active_path/systemApp.js
    [ ! -L "$active_path" ] && [ -f "$active_backup" ] && [ ! -L "$active_backup" ] ||
        fail "Active backup file is missing or invalid."
fi
/usr/bin/lua - "$WORK/original.js" "$WORK/updated.js" "$action" "$active_backup" \
    "$BACKUP_DIR"/backup.*/systemApp.js <<'LUA'
local function fail(message)
    io.stderr:write("Disclaimer patch: " .. message .. "\n")
    os.exit(1)
end

local function read_file(path)
    local source = io.open(path, "rb")
    if not source then return nil end
    local text = source:read("*a")
    source:close()
    return text
end

local replacement = [=[
"Disclaimer": {
    // No More Disclaimer
    "template": "NoCtrlTmplt",
    "hideHomeBtn": true,
    "properties": {
        "visibleSurfaces": ["TRANLOGO_SURFACE", "TRANLOGOEND_SURFACE"],
        "statusBarVisible": false,
        "customBgImage": "common/images/FullTransparent.png",
    },
    "readyFunction": function () {
        framework.sendEventToMmui("system", "DisposeIntroVideo");
        framework.sendEventToMmui("common", "Global.Yes");
        framework.sendEventToMmui("system", "NotifyDisclaimerEnd");
    }.bind(this),
]=]

local function trim(line)
    return (line:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function property(line, name)
    for _, key in ipairs({name, '"' .. name .. '"', "'" .. name .. "'"}) do
        if line:match("^" .. key .. "%s*:") then return true end
    end
    return false
end

local function locate_disclaimer(text)
    local quote, comment
    local function code_only(line)
        local code = {}
        local i = 1
        while i <= #line do
            local ch = line:sub(i, i)
            local pair = line:sub(i, i + 1)
            if comment then
                if pair == "*/" then
                    comment = false
                    i = i + 1
                end
            elseif quote then
                if ch == "\\" then
                    i = i + 1
                elseif ch == quote then
                    quote = nil
                end
            elseif pair == "//" then
                break
            elseif pair == "/*" then
                comment = true
                i = i + 1
            elseif ch == '"' or ch == "'" then
                quote = ch
            else
                code[#code + 1] = ch
            end
            i = i + 1
        end
        return table.concat(code)
    end

    local depth, tables = 0, 0
    local in_table, collecting, opened
    local first, closing, warning, indent, newline
    local position = 1
    while position <= #text do
        local line_end = text:find("\n", position, true)
        local line = text:sub(position, (line_end or (#text + 1)) - 1)
        local raw = trim(line)
        if not in_table and raw:match("^this%._contextTable%s*=%s*{") then
            tables = tables + 1
            if tables > 1 then error("More than one systemApp context table was found.") end
            in_table = true
        end
        if in_table then
            if depth == 1 and not comment and not quote then
                if property(raw, "Disclaimer") then
                    if first then error("More than one active Disclaimer property was found.") end
                    first, collecting = position, true
                    indent = line:match("^[ \t]*")
                    newline = line:sub(-1) == "\r" and "\r\n" or "\n"
                elseif property(raw, "SystemWarning") then
                    warning = position
                end
            end

            local code = code_only(line)
            local _, opens = code:gsub("{", "")
            local _, closes = code:gsub("}", "")
            if collecting then
                if code:find("/", 1, true) or code:find(string.char(96), 1, true) then
                    error("The Disclaimer includes unsupported JavaScript syntax.")
                end
                if not opened then
                    local opening = trim(code)
                    if position == first then
                        opening = trim(opening:gsub("^Disclaimer%s*", "", 1):gsub("^:", "", 1))
                    end
                    if opening ~= "" and opening ~= "{" then
                        error("Could not verify the start of the Disclaimer object.")
                    end
                    opened = opens > 0
                end
            end

            depth = depth + opens - closes
            if collecting and opened and depth == 1 then
                if not trim(code):match("^}%s*,$") then
                    error("Could not verify the closing line of the Disclaimer object.")
                end
                closing, collecting = position, false
            end
            if depth == 0 then in_table = false end
        end
        position = (line_end or #text) + 1
    end

    if tables ~= 1 or in_table then error("Could not verify the systemApp context table.") end
    if not first then error("The context table has no active Disclaimer property.") end
    if not closing or not warning or warning <= closing then
        error("Could not locate a complete Disclaimer before SystemWarning.")
    end

    return first, closing, indent, newline
end

local function description(text)
    local ok, first, closing, indent, newline = pcall(locate_disclaimer, text)
    if not ok then return nil, first end
    local lines = {}
    for line in replacement:gmatch("([^\n]+)\n") do
        lines[#lines + 1] = indent .. line .. newline
    end
    return {
        first = first, closing = closing,
        block = text:sub(first, closing - 1), patched = table.concat(lines),
    }
end

local text = assert(read_file(arg[1]))
local current, reason = description(text)
if not current then fail(reason) end
local marker = "// No More Disclaimer"
local original

local function backup_block(path)
    local saved = read_file(path)
    if not saved then return nil end
    local backup = description(saved)
    if backup and not backup.block:find(marker, 1, true) then return backup end
    return nil
end

if arg[3] == "enable" then
    if current.block ~= current.patched and current.block:find(marker, 1, true) then
        fail("The installed disclaimer patch was edited. Review that block before applying again.")
    end
    original = current.patched
elseif arg[4] ~= "-" then
    local backup = backup_block(arg[4])
    if not backup then fail("The recorded original disclaimer cannot be verified.") end
    if current.block ~= backup.patched and current.block ~= backup.block then
        fail("The current disclaimer differs from both the saved and installed versions.")
    end
    original = backup.block
    io.stderr:write("Disclaimer restored from block in " .. arg[4] .. "\n")
elseif current.block == current.patched then
    -- Older versions created full backups with no record of which one was applied.
    -- Only restore if every compatible backup agrees on the original block.
    for i = 5, #arg do
        local backup = backup_block(arg[i])
        if backup and current.block == backup.patched then
            if original and original ~= backup.block then
                fail("Older backups disagree on the original disclaimer. See the log and select the correct backup manually.")
            end
            original = backup.block
            io.stderr:write("Matching legacy backup: " .. arg[i] .. "\n")
        end
    end
    if not original then fail("No matching original disclaimer backup was found.") end
elseif current.block:find(marker, 1, true) then
    fail("The installed disclaimer patch was edited. Review that block before restoring.")
else
    original = current.block
end

local updated = text:sub(1, current.first - 1) .. original .. text:sub(current.closing)
local output = assert(io.open(arg[2], "wb"))
assert(output:write(updated))
assert(output:close())
LUA
[ "$?" -eq 0 ] || fail "Lua could not update the Disclaimer. See the preceding log entry."

if cmp -s "$WORK/original.js" "$WORK/updated.js"; then
    cmp -s "$TARGET" "$WORK/original.js" || fail "systemApp.js changed during the check."
    if [ "$action" = disable ]; then
        rm -f "$ACTIVE" || fail "Cannot clear the active backup record."
        show_success "The disclaimer block already needs no restoration."
    else
        show_success "Startup disclaimer is already hidden."
    fi
    exit 0
fi

mkdir -p "$BACKUP_DIR" || fail "Cannot create backup directory."
case "$action" in
    enable) backup_prefix=backup ;;
    disable) backup_prefix=before-disable ;;
esac
backup_slot=$(mktemp -d "$BACKUP_DIR/$backup_prefix.XXXXXX") || fail "Cannot allocate backup."
backup="$backup_slot/systemApp.js"
cp -p "$WORK/original.js" "$backup" || fail "Cannot save backup."
cmp -s "$WORK/original.js" "$backup" || fail "Backup verification failed."
sync || fail "Cannot sync backup."
log "Verified backup: $backup"

check_mount
if [ "$root_mode" = ro ]; then
    mount -o remount,rw / || fail "Cannot remount root read-write."
    REMOUNTED=1
fi
STAGE=$(mktemp "$TARGET.update.XXXXXX") || fail "Cannot create staging file."
cp -p "$backup" "$STAGE" || fail "Cannot preserve file permissions."
cat "$WORK/updated.js" > "$STAGE" || fail "Cannot stage edited systemApp.js."
cmp -s "$WORK/updated.js" "$STAGE" || fail "Staging verification failed."
sync || fail "Cannot sync staged file."

check_mount
[ ! -L "$TARGET" ] && cmp -s "$TARGET" "$WORK/original.js" ||
    fail "systemApp.js changed during the update."
if [ "$action" = enable ]; then
    # Publish the backup reference before installing the edit so Disable can recover after a restart.
    ACTIVE_STAGE=$(mktemp "$BACKUP_DIR/.active.XXXXXX") || fail "Cannot stage backup record."
    printf '%s\n' "${backup_slot##*/}" > "$ACTIVE_STAGE" &&
        mv -f "$ACTIVE_STAGE" "$ACTIVE" || fail "Cannot save the active backup record."
    ACTIVE_STAGE=
    sync || fail "Cannot sync the active backup record."
fi
mv -f "$STAGE" "$TARGET" || fail "Cannot install edited systemApp.js."
STAGE=
sync || fail "Cannot sync installed file."
cmp -s "$WORK/updated.js" "$TARGET" || fail "Installed file verification failed."
if [ -n "$REMOUNTED" ]; then
    mount -o remount,ro / || fail "Update saved, but cannot restore read-only root."
    REMOUNTED=
fi
if [ "$action" = disable ]; then
    rm -f "$ACTIVE" || fail "Cannot clear the active backup record."
    result="Disable complete. The disclaimer was restored."
else
    result="Enable complete. The disclaimer is hidden."
fi
sync || fail "Cannot sync saved changes before reboot."
show_success "$result Applies at the next start."
exit 0
