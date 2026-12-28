--[[ "Cài đặt HUD" - saves the menu's switches. Lua 5.1, one run per request:
  tcpsvd -E 127.0.0.1 8767 /usr/bin/lua /data_persist/hud-menu/menu.lua
Loopback only. Every key and value is checked against a fixed list; nothing
from the request ever reaches a shell command or a file name.
  GET /get.js?id=N            current state
  GET /set.js?k=KEY&v=N&id=N  change one switch, then the state read back
  GET /trips.js?id=N          the trip log (written by auto.sh)
  GET /health.js?id=N         battery, coolant and outside temperature, read now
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
-- not in the menu: guidance is always on and there is no speed sign, whatever an older file says
local FIXED = { nav = "1", spl = "0", quiet = "0" }
local BIN = { ["0"] = true, ["1"] = true }
local DIST = { ["0"] = true, ["200"] = true, ["300"] = true, ["500"] = true, ["1000"] = true,
    ["2000"] = true, ["3000"] = true, ["5000"] = true, ["10000"] = true }
-- one key per switch and set: croad, cshort, cdist for the city, hroad, hshort, hdist for the highway
-- a notice when the battery charge is below this many percent; 0 = none
local BATTERY = { ["0"] = true, ["50"] = true, ["60"] = true, ["70"] = true }
local ALLOWED = { battery = BATTERY, full = BIN, mode = MODES, off = BIN, touch = BIN, warn = BIN, cdist = DIST, hdist = DIST }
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
-- "v2 A 11100 00000 11100 05000" ("v2XA..." = everything off): mode, then flags and distance of each set
local function unpack_set(c, p, flags, dist)
    for i, k in ipairs(FLAGS) do c[p .. k] = FIXED[k] or flags:sub(i, i) end
    c[p .. "dist"] = tostring(tonumber(dist))
end
local function read_cfg()
    local s, c = slurp(CFG) or "", { mode = "A", off = "0" }
    unpack_set(c, "c", "11100", "0")
    unpack_set(c, "h", "11100", "5000")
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
local function number_in(name, list, default)
    local p = (slurp(DIR .. "/" .. name) or ""):match("^(%d+)\n$")
    return p and list[p] and p or default
end
local function pack_set(c, p)
    local s = ""
    for _, k in ipairs(FLAGS) do s = s .. c[p .. k] end
    return string.format("%s %05d", s, tonumber(c[p .. "dist"]))
end
local function write_cfg(c)
    local text = "v2" .. (c.off == "1" and "X" or " ") .. c.mode .. " " .. pack_set(c, "c") .. " " .. pack_set(c, "h") .. "\n"
    -- flash first, then the copy in memory that the HUD library reads
    local live = text
    if number_in("full", BIN, "0") == "1" then
        -- arrow, distance and street name at any distance, in both sets; what was chosen stays on flash
        local f = {}
        for k, v in pairs(c) do f[k] = v end
        f.croad, f.hroad, f.cdist, f.hdist = "1", "1", "0", "0"
        live = text:sub(1, 5) .. pack_set(f, "c") .. " " .. pack_set(f, "h") .. "\n"
    end
    if slurp(CFG) ~= text and not replace(CFG, text, true) then return false end
    return slurp(LIVE) == live or replace(LIVE, live, false)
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
    if k == "full" then return replace(DIR .. "/full", v .. "\n", true) and write_cfg(read_cfg()) end
    if k == "battery" then return replace(DIR .. "/" .. k, v .. "\n", true) end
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
-- battery (half percent), coolant and outside temperature (+40), as the car has them now.
-- Through a file in memory: not every Lua build has io.popen.
local function health_json(id)
    local cmd, out = {}, RUN .. "/health"
    for i, key in ipairs({ "Battery_StateOfCharge", "EngClnt_Te_Actl", "Out-CarTemperature" }) do
        cmd[i] = "echo " .. i .. "=; timeout -t 2 '" .. R .. "/jci/smdb/smdb-read' -n vdm_vdt_current_data -e " .. key
    end
    os.remove(out)
    os.execute("{ LD_LIBRARY_PATH=/jci/lib:/usr/lib:/lib; export LD_LIBRARY_PATH; " .. table.concat(cmd, "; ") .. "; } </dev/null 2>/dev/null >'" .. out .. "'")
    local all = "\n" .. (slurp(out) or "") .. "\n"
    local function value(i, high)
        local n = tonumber(all:match("\n" .. i .. "=\n(%d+)\n"))
        return n and n >= 1 and n <= high and n or nil
    end
    local soc, water, air = value(1, 200), value(2, 254), value(3, 254)
    return string.format('if(window.HUDMENU_REPLY){HUDMENU_REPLY(%s,{"ok":true,"health":[%s,%s,%s]});}\n', id,
        soc and tostring(soc / 2) or "null", water and tostring(water - 40) or "null", air and tostring(air - 40) or "null")
end
-- newest first: { start, end, metres, moving, standing, max, ml, metres of the ml }; only whole, sane lines
local function trips_json(id)
    local all = {}
    local function add(s)
        local t = {}
        if not s:match("^1[ %d]+$") then return false end
        for n in s:sub(2):gmatch(" (%d+)") do
            if #n > 10 then return false end
            t[#t + 1] = tonumber(n)
        end
        if #t == 6 then t[7], t[8] = 0, 0 end       -- written before fuel was logged
        if #t ~= 8 then return false end
        -- the car's distance must agree with ours and the economy be possible, else no fuel
        local ml, by = t[7], t[8]
        if ml <= 0 or by < 300 or math.abs(by - t[3]) > math.max(300, t[3] * 0.15) or ml / by > 1 or ml / by < 0.01 then t[7], t[8] = 0, 0 end
        all[#all + 1] = t
        return true
    end
    for s in (slurp(DIR .. "/trips") or ""):gmatch("[^\n]+") do add(s) end
    local now = tonumber((slurp(R .. "/sys/class/rtc/rtc0/since_epoch") or ""):match("^(%d+)%s*$")) or 0
    local live = add((slurp(RUN .. "/trip") or ""):gsub("\n$", ""))
    if not live then
        -- not driving now: the last trip, unless it is too short to count or already filed
        local before = all[#all]
        if add((slurp(DIR .. "/trip.cur") or ""):gsub("\n$", "")) then
            local t = all[#all]
            if t[3] < 300 or (before and before[1] == t[1] and before[2] == t[2] and before[3] == t[3]) then all[#all] = nil end
        end
    end
    local function total(days)
        local n, m, mv, st, ml, by, nf = 0, 0, 0, 0, 0, 0, 0
        for _, t in ipairs(all) do
            if t[2] > 0 and t[2] <= now + 60 and t[2] > now - days * 86400 then
                n, m, mv, st, ml, by = n + 1, m + t[3], mv + t[4], st + t[5], ml + t[7], by + t[8]
                if t[7] > 0 then nf = nf + 1 end
            end
        end
        return string.format("[%d,%d,%d,%d,%d,%d,%d]", n, m, mv, st, ml, by, nf)
    end
    local list = {}
    for i = #all, math.max(1, #all - 29), -1 do list[#list + 1] = "[" .. table.concat(all[i], ",") .. "]" end
    return string.format('if(window.HUDMENU_REPLY){HUDMENU_REPLY(%s,{"ok":true,"live":%s,"speed":%s,"d7":%s,"d30":%s,"trips":[%s]});}\n',
        id, tostring(live), tostring((slurp(RUN .. "/speed") or ""):sub(1, 1) ~= "0"), now >= 1659312000 and total(7) or "null",
        now >= 1659312000 and total(30) or "null", table.concat(list, ","))
end
local function handle(line)
    local path = line and line:gsub("\r$", ""):match("^GET (/%S*) HTTP/1%.[01]$")
    if not path then return end
    path = path:gsub("&_=%d+$", "")
    local ok, id = true, path:match("^/trips%.js%?id=(%d+)$")
    if id then return #id <= 9 and trips_json(id) or nil end
    id = path:match("^/health%.js%?id=(%d+)$")
    if id then return #id <= 9 and health_json(id) or nil end
    id = path:match("^/get%.js%?id=(%d+)$")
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
    return string.format('if(window.HUDMENU_REPLY){HUDMENU_REPLY(%s,{"ok":%s,"off":%s,"full":%s,"mode":"%s","auto":"%s","c":%s,"h":%s,' ..
        '"touch":%s,"warn":%s,"battery":%s,"low":%s,"pending":%s});}\n', id, tostring(ok and true or false), c.off, number_in("full", BIN, "0"), c.mode, auto,
        set_json("c"), set_json("h"), t, warn_state(), number_in("battery", BATTERY, "50"),
        tostring(slurp(RUN .. "/battery") ~= nil), tostring(pending))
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
