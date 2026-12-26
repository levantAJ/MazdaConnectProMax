--[[ "Cài đặt HUD" - saves the menu's switches. Lua 5.1, one run per request:
  tcpsvd -E 127.0.0.1 8767 /usr/bin/lua /data_persist/hud-menu/menu.lua
Loopback only. Every key and value is checked against a fixed list; nothing
from the request ever reaches a shell command or a file name.
  GET /get.js?id=N            current state
  GET /set.js?k=KEY&v=N&id=N  change one switch, then the state read back
  GET /reboot.js?id=N         restart the CMU
Based on the approach of tpms-cmd.lua, (c) 2026 Dang Khoa (dangkhoa116), MIT. ]]
local R = os.getenv("HUDMENU_TEST_ROOT") or ""
local DIR, RUN = R .. "/data_persist/hud-menu", R .. "/tmp/hud-menu"
local CFG = DIR .. "/hud.cfg"
local TOUCH = R .. "/sys/class/nvram/nv-config/keys/lvds_speed_restriction"
local SCRIPTS = R .. "/jci/scripts/"
local SYSAPP = R .. "/jci/gui/apps/system/js/systemApp.js"
local BIN = { ["0"] = true, ["1"] = true }
local ALLOWED = { nav = BIN, road = BIN, spl = BIN, touch = BIN, warn = BIN,
    dist = { ["0"] = true, ["500"] = true, ["1000"] = true, ["2000"] = true, ["3000"] = true, ["5000"] = true } }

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
local function read_cfg()
    local n, r, d, s = (slurp(CFG) or ""):match("^n=([01]) r=([01]) d=(%d+) s=([01])\n$")
    if not n or not ALLOWED.dist[d] then return { nav = "1", road = "1", dist = "0", spl = "1" } end
    return { nav = n, road = r, dist = d, spl = s }
end
local function write_cfg(c)
    local text = string.format("n=%s r=%s d=%s s=%s\n", c.nav, c.road, c.dist, c.spl)
    local f = io.open(CFG .. ".new", "wb")
    if not f then return false end
    local ok = f:write(text)
    f:close()
    -- the CarPlay process reads this file, whoever it runs as
    ok = ok and run("chmod 644 '" .. CFG .. ".new'") and os.rename(CFG .. ".new", CFG)
    run("sync")
    return ok and slurp(CFG) == text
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
    c[k] = v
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
    return string.format('if(window.HUDMENU_REPLY){HUDMENU_REPLY(%s,{"ok":%s,"nav":%s,"road":%s,"dist":%s,"spl":%s,' ..
        '"touch":%s,"warn":%s,"pending":%s});}\n', id, tostring(ok and true or false), c.nav, c.road, c.dist, c.spl,
        t, warn_state(), tostring(pending))
end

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
