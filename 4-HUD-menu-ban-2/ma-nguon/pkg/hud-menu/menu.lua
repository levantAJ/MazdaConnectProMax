--[[ "Cài đặt HUD" - saves the menu's switches. Lua 5.1, one run per request:
  tcpsvd -E 127.0.0.1 8767 /usr/bin/lua /data_persist/hud-menu/menu.lua
Loopback only. Every key and value is checked against a fixed list; nothing
from the request ever reaches a shell command or a file name.
  GET /get.js?id=N            current state
  GET /set.js?k=KEY&v=N&id=N  change one switch, then the state read back
  GET /reboot.js?id=N         restart the CMU
"menu.lua init" (boot.sh) hands the saved settings to the HUD library.
Based on the approach of tpms-cmd.lua, (c) 2026 Dang Khoa (dangkhoa116), MIT. ]]
local R = os.getenv("HUDMENU_TEST_ROOT") or ""
local DIR, RUN = R .. "/data_persist/hud-menu", R .. "/tmp/hud-menu"
local CFG, LIVE = DIR .. "/hud.cfg", RUN .. "/hud.cfg"
local TOUCH = R .. "/sys/class/nvram/nv-config/keys/lvds_speed_restriction"
local SCRIPTS = R .. "/jci/scripts/"
local SYSAPP = R .. "/jci/gui/apps/system/js/systemApp.js"
local MODES = { ["0"] = "A", ["1"] = "C", ["2"] = "H" }
local FLAGS = { "nav", "road", "short", "spl", "quiet" }
-- not in the menu: guidance and the speed sign are always on, whatever an older file says
local FIXED = { nav = "1", spl = "1", quiet = "0" }
local BIN = { ["0"] = true, ["1"] = true }
local DIST = { ["0"] = true, ["200"] = true, ["300"] = true, ["500"] = true, ["1000"] = true,
    ["2000"] = true, ["3000"] = true, ["5000"] = true, ["10000"] = true }
-- one key per switch and set: croad, cshort, cdist for the city, hroad, hshort, hdist for the highway
local ALLOWED = { mode = MODES, off = BIN, touch = BIN, warn = BIN, cdist = DIST, hdist = DIST }
for _, k in ipairs(FLAGS) do
    if not FIXED[k] then ALLOWED["c" .. k], ALLOWED["h" .. k] = BIN, BIN end
end

local function slurp(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return s
end
local function run(cmd)
    local r = os.execute(cmd .. " </dev/null >/dev/null 2>&1")
    return r == 0 or r == true
end
-- hud.cfg, fixed width, read by the HUD library:
-- "v2 A 11110 00000 11110 03000" ("v2XA..." = everything off): mode, then flags and distance of each set
local function unpack_set(c, p, flags, dist)
    for i, k in ipairs(FLAGS) do c[p .. k] = FIXED[k] or flags:sub(i, i) end
    c[p .. "dist"] = tostring(tonumber(dist))
end
local function read_cfg()
    local s, c = slurp(CFG) or "", { mode = "A", off = "0" }
    unpack_set(c, "c", "11110", "0")
    unpack_set(c, "h", "11110", "3000")
    local x, m, cf, cd, hf, hd = s:match("^v2([ X])([ACH]) ([01][01][01][01][01]) (%d%d%d%d%d) ([01][01][01][01][01]) (%d%d%d%d%d)\n$")
    if m and DIST[tostring(tonumber(cd))] and DIST[tostring(tonumber(hd))] then
        c.mode, c.off = m, x == "X" and "1" or "0"
        unpack_set(c, "c", cf, cd)
        unpack_set(c, "h", hf, hd)
        return c
    end
    -- the first version had one set of four switches: both sets start from it
    local n, r, d, l = s:match("^n=([01]) r=([01]) d=(%d+) s=([01])\n$")
    if n and DIST[d] then
        unpack_set(c, "c", n .. r .. "1" .. l .. "0", d)
        unpack_set(c, "h", n .. r .. "1" .. l .. "0", d)
    end
    return c
end
-- a reader sees the old file or the new one, never half of it
local function replace(path, text, flash)
    local f = io.open(path .. ".new", "wb")
    if not f then return false end
    local ok = f:write(text)
    f:close()
    ok = ok and run("chmod 644 '" .. path .. ".new'")
    -- only this file, not a "sync" of everything the car is writing
    if ok and flash and not run("fsync '" .. path .. ".new'") then run("sync") end
    return ok and os.rename(path .. ".new", path) and slurp(path) == text
end
local function pack_set(c, p)
    local s = ""
    for _, k in ipairs(FLAGS) do s = s .. c[p .. k] end
    return string.format("%s %05d", s, tonumber(c[p .. "dist"]))
end
local function write_cfg(c)
    local text = "v2" .. (c.off == "1" and "X" or " ") .. c.mode .. " " .. pack_set(c, "c") .. " " .. pack_set(c, "h") .. "\n"
    -- flash first, then the copy in memory that the HUD library reads
    if slurp(CFG) ~= text and not replace(CFG, text, true) then return false end
    return slurp(LIVE) == text or replace(LIVE, text, false)
end
-- "disable" = the speed lock is off = touch works while driving; the key does
-- not exist until it is first set, and the car then behaves as "enable"
local function lock_at(path)
    local s = slurp(path)
    if s == nil then return "enable" end
    return s:gsub("%z", ""):match("^%s*(%a+)%s*$")
end
local function touch_state()
    if not slurp(SCRIPTS .. "set_lvds_speed_restriction_config.sh") then return "null" end
    local v = lock_at(TOUCH)
    return v == "disable" and "1" or v == "enable" and "0" or "null"
end
local function warn_state()
    local s = slurp(SYSAPP)
    if not s or not s:find("Disclaimer", 1, true) then return "null" end
    return s:find("// No More Disclaimer", 1, true) and "1" or "0"
end
local function set(k, v)
    if k == "touch" then
        local mode = v == "1" and "disable" or "enable"
        local ok = run("'" .. SCRIPTS .. "set_lvds_speed_restriction_config.sh' " .. mode)
        -- same as the "Khoa cam ung" button of the USB pack
        if v == "0" then ok = run("'" .. SCRIPTS .. "set_speed_restriction_config.sh' enable") and ok end
        run("sync")
        return ok and touch_state() == v
    elseif k == "warn" then
        return run("sh '" .. DIR .. "/warn.sh' " .. (v == "1" and "enable" or "disable")) and warn_state() == v
    end
    local c = read_cfg()
    c[k] = k == "mode" and MODES[v] or v
    return write_cfg(c)
end
local function handle(line)
    local path = line and line:gsub("\r$", ""):match("^GET (/%S*) HTTP/1%.[01]$")
    if not path then return end
    path = path:gsub("&_=%d+$", "")
    local ok, id = true, path:match("^/get%.js%?id=(%d+)$")
    if not id then
        id = path:match("^/reboot%.js%?id=(%d+)$")
        if id then
            os.execute("(sleep 1; sync; reboot) </dev/null >/dev/null 2>&1 &")
        else
            local k, v
            k, v, id = path:match("^/set%.js%?k=(%a+)&v=(%d+)&id=(%d+)$")
            if not id or not ALLOWED[k] or not ALLOWED[k][v] then return end
            ok = set(k, v)
        end
    end
    if #id > 9 then return end
    local c, t = read_cfg(), touch_state()
    local boot = (slurp(RUN .. "/touch-boot") or ""):match("^(%a+)")
    local now = t == "1" and "disable" or "enable"
    local pending = t ~= "null" and boot ~= nil and boot ~= now
    local function set_json(p)
        local j = {}
        for _, k in ipairs(FLAGS) do
            if not FIXED[k] then j[#j + 1] = '"' .. k .. '":' .. c[p .. k] end
        end
        return "{" .. table.concat(j, ",") .. ',"dist":' .. c[p .. "dist"] .. "}"
    end
    local auto = (slurp(RUN .. "/auto") or ""):sub(1, 1) == "H" and "H" or "C"
    return string.format('if(window.HUDMENU_REPLY){HUDMENU_REPLY(%s,{"ok":%s,"off":%s,"mode":"%s","auto":"%s","c":%s,"h":%s,' ..
        '"touch":%s,"warn":%s,"pending":%s});}\n', id, tostring(ok and true or false), c.off, c.mode, auto,
        set_json("c"), set_json("h"), t, warn_state(), tostring(pending))
end

if arg and arg[1] == "init" then os.exit(write_cfg(read_cfg()) and 0 or 1) end

local line = io.read("*l")
-- read the headers first: closing with unread bytes resets the connection
for _ = 1, 50 do
    local h = line and io.read("*l")
    if not h or h:gsub("\r$", "") == "" then break end
end
local body = handle(line)
io.write(body and "HTTP/1.0 200 OK" or "HTTP/1.0 400 Bad Request", "\r\nContent-Type: application/javascript\r\n",
    "Cache-Control: no-store\r\nContent-Length: ", #(body or ""), "\r\n\r\n", body or "")
io.flush()
