/* "Cài đặt mở rộng" for Mazda Connect (CMU150, v74): one more row in Applications,
 * drawn with the car's own list and Back arc. ES5 only (Opera 12).
 * How the stock controls are hosted, and how the knob is routed to them, is
 * adapted from mzd-connect-tpms (tpms.js), (c) 2026 Dang Khoa (dangkhoa116),
 * MIT License - see LICENSE-tpms.txt. */
(function () {
    "use strict";
    if (window.HUDMENU) { return; }
    var SERVER = window.HUDMENU_SERVER || "http://127.0.0.1:8767/";
    var LIST_JS = "common/controls/List2/js/List2Ctrl.js", LIST_CSS = "common/controls/List2/css/List2Ctrl.css";
    var T = {
        title: "Cài đặt mở rộng", hud: "Cài đặt HUD", mode: "Chế độ", off: "Tắt toàn bộ mod HUD", c: "Chế độ đô thị", h: "Chế độ cao tốc", road: "Tên đường", dist: "Chỉ hiện khi còn dưới",
        short: "Rút gọn tên đường",
        touch: "Cho phép chạm khi xe chạy", warn: "Ẩn cảnh báo khởi động",
        reboot: "Khởi động lại để áp dụng", rebootNow: "Khởi động lại ngay", later: "Để sau",
        rebooting: "Đang khởi động lại...", wait: "Đang đọc cài đặt...", offline: "Chưa kết nối được - chạm để thử lại", failed: "Chưa lưu được, hãy thử lại", na: "Không hỗ trợ"
    };
    var MODES = [["A", "Auto"], ["C", "Đô thị"], ["H", "Cao tốc"]];
    var DIST = [[0, "Luôn hiện"], [200, "200 m"], [300, "300 m"], [500, "500 m"], [1000, "1 km"], [2000, "2 km"], [3000, "3 km"], [5000, "5 km"],
                [10000, "10 km"]];
    var ui = { layer: null, box: null, list: null, left: null, leftFocus: false, last: null, page: "main",
               prof: "c", from: {}, at: null, loading: false };
    var st = null, link = "wait", note = "";         // the car's settings; wait / ok / offline / reboot
    var queue = [], busy = false, serial = 0, waiting = {}, watcher = null;

    // ---- the save service: a <script> per request, one at a time
    window.HUDMENU_REPLY = function (id, data) { if (waiting[id]) { waiting[id](data); } };
    function send(path, ms, done) {
        var id = ++serial, s = document.createElement("script"), timer;
        function end(data) {
            if (!waiting[id]) { return; }
            delete waiting[id];
            clearTimeout(timer);
            if (s.parentNode) { s.parentNode.removeChild(s); }
            done(data);
        }
        waiting[id] = end;
        timer = setTimeout(function () { end(null); }, ms);
        s.onerror = function () { end(null); };
        s.src = SERVER + path + "id=" + id + "&_=" + new Date().getTime();
        (document.getElementsByTagName("head")[0] || document.body).appendChild(s);
    }
    function next() {
        if (busy || !queue.length) { return; }
        var job = queue.shift();
        busy = true;
        send(job.path, job.ms, function (data) {
            busy = false;
            if (!data) {
                // changes behind a lost one are dropped; a read still gets its turn
                queue = queue.filter(function (j) { return j.path === "get.js?"; });
                if (!queue.length) { link = "offline"; }
            }
            else {
                if (link !== "reboot") { link = "ok"; }
                if (!data.ok) { note = T.failed; }
                // later taps are still on their way: their values stay on screen
                if (!queue.length) { st = data; }
            }
            render();
            next();
        });
    }
    function ask(path, ms) {
        // one read waiting is enough, however often the menu is opened
        for (var i = 0; i < queue.length; i++) { if (path === "get.js?" && queue[i].path === path) { return; } }
        queue.push({ path: path, ms: ms });
        next();
    }
    function read() { note = ""; ask("get.js?", 6000); }
    // k: a switch of the page's own set, or one of the car's
    function set(k, v) {
        var own = typeof st[ui.prof][k] === "number", i;
        if (own) { st[ui.prof][k] = v; k = ui.prof + k; }
        else {
            st[k] = v;
            if (k === "mode") { for (i = 0; MODES[i][0] !== v; i++) { /* its number */ } v = i; }
        }
        note = "";
        // hiding or restoring the notice rewrites a system file: it takes a moment
        ask("set.js?k=" + k + "&v=" + v + "&", (k === "warn") ? 45000 : 15000);
        render();
    }

    // ---- pages
    function textOf(list, v) {
        for (var i = 0; i < list.length; i++) { if (list[i][0] === v) { return list[i][1]; } }
        return list[0][1];
    }
    function modeText() { return textOf(MODES, st.mode) + (st.mode === "A" ? " (" + textOf(MODES, st.auto) + ")" : ""); }
    function more(k, label, off) {
        return { itemStyle: "style06", text1: T[k], label1: label, appData: k, hasCaret: true, disabled: !!off };
    }
    function radios(list, now, key) {
        var r = [], i, a;
        for (i = 0; i < list.length; i++) {
            a = {};
            a[key] = list[i][0];
            r.push({ itemStyle: "style03", image1: "radio", checked: now === list[i][0], text1: list[i][1], appData: a, hasCaret: false });
        }
        return r;
    }
    function line(text, appData) { return { itemStyle: "style01", text1: text, appData: appData || "none", hasCaret: false }; }
    function toggle(k, off, from) {
        from = from || st;
        if (from[k] === null) { return { itemStyle: "style06", text1: T[k], label1: T.na, appData: "none", hasCaret: false }; }
        return { itemStyle: "styleOnOff", text1: T[k], value: from[k] ? 1 : 2, appData: k, hasCaret: false, disabled: !!off };
    }
    function pageOf(page) {
        var r = [], p;
        if (link === "reboot") { return { title: T.title, items: [line(T.rebooting)] }; }
        if (link === "offline") { return { title: T.title, items: [line(T.offline, "retry")] }; }
        if (!st) { return { title: T.title, items: [line(T.wait)] }; }
        p = st[ui.prof];
        if (page === "mode") { return { title: T.mode, items: radios(MODES, st.mode, "mode") }; }
        if (page === "dist") { return { title: T.dist, items: radios(DIST, p.dist, "dist") }; }
        if (page === "reboot") { return { title: T.reboot, items: [line(T.later, "later"), line(T.rebootNow, "rebootNow")] }; }
        if (page === "prof") {
            r = [toggle("road", false, p), toggle("short", !p.road, p), more("dist", textOf(DIST, p.dist))];
        } else if (page === "hud") {
            r = [more("mode", modeText(), st.off), more("c", "", st.off), more("h", "", st.off), toggle("off")];
        } else {
            r = [more("hud", ""), toggle("touch"), toggle("warn")];
            // always there, so the list keeps its shape and is not drawn anew
            r.push({ itemStyle: "style01", text1: T.reboot, appData: "reboot", hasCaret: true, disabled: !st.pending });
        }
        if (note) { r.push(line(note)); }
        return { title: page === "prof" ? T[ui.prof] : page === "hud" ? T.hud : T.title, items: r };
    }

    // ---- the car's own controls
    function make(cls, parent) {
        var e = document.createElement("div");
        e.className = cls;
        parent.appendChild(e);
        return e;
    }
    function drop(list, box) {
        if (list) { try { list.cleanUp(); } catch (e) { /* gone with its div */ } }
        if (box && box.parentNode) { box.parentNode.removeChild(box); }
    }
    function build(page, focus, top) {
        var p = pageOf(page), items = [], i, k, it, list = ui.list, box = ui.box;
        ui.page = page;
        ui.last = p.items;
        for (i = 0; i < p.items.length; i++) {      // the control keeps the objects it is given
            it = {};
            for (k in p.items[i]) { if (p.items[i].hasOwnProperty(k)) { it[k] = p.items[i][k]; } }
            items.push(it);
        }
        ui.list = null;
        ui.box = make("TemplateWithStatusLeft", ui.layer);
        ui.list = new window.List2Ctrl("system", ui.box, "hudMenuList", {
            titleConfiguration: "listTitle",
            title: { titleStyle: "style02", text1: p.title },
            smallItemText: true,
            dataList: { itemCountKnown: true, itemCount: items.length, items: items },
            focussedItem: Math.min(focus || 0, items.length - 1), scrollTo: top || 0,
            selectCallback: select
        });
        ui.list.handleControllerEvent(ui.leftFocus ? "lostFocus" : "acceptFocusInit");
        drop(list, box);
    }
    function render() {
        if (!ui.layer || !ui.list) { return; }
        var now = pageOf(ui.page).items, was = ui.last, L = ui.list, same = was.length === now.length, i, k, redraw;
        for (i = 0; same && i < now.length; i++) {
            same = was[i].itemStyle === now[i].itemStyle && was[i].text1 === now[i].text1;
        }
        if (!same) { build(ui.page, ui.row || 0, typeof L._topItem === "number" ? L._topItem : 0); return; }
        for (i = 0; i < now.length; i++) {
            redraw = false;
            for (k in now[i]) {
                if (!now[i].hasOwnProperty(k) || k === "appData" || was[i][k] === now[i][k]) { continue; }
                if (k === "value") { L.setToggleValue(i, now[i].value); }
                else if (k === "checked") { L.setCheckBox(i, now[i].checked); }
                else { L.dataList.items[i][k] = now[i][k]; redraw = true; }
            }
            if (redraw) { L.updateItems(i, i); }
        }
        ui.last = now;
    }
    function rowOf(appData) {
        for (var i = 0; i < ui.last.length; i++) { if (ui.last[i].appData === appData) { return i; } }
        return -1;
    }
    function select(ctrl, a, params) {
        if (!ui.layer || ctrl !== ui.list || !a || a === "none") { return; }
        var v = params ? params.additionalData : null, i;
        if (a === "retry") { st = null; link = "wait"; read(); render(); return; }
        if (!st || link !== "ok") { return; }
        if (a.dist !== undefined) { set("dist", a.dist); return; }
        if (a.mode) { set("mode", a.mode); return; }
        i = rowOf(a);
        if (i < 0 || ui.last[i].disabled) { return; }
        ui.row = i;
        if (a === "later") { back(); }
        else if (a === "rebootNow") { link = "reboot"; ask("reboot.js?", 15000); render(); }
        else if (v === 1 || v === 2) { set(a, v === 1 ? 1 : 0); }
        else if (ui.last[i].hasCaret) {
            // remember the place on this page for the way back
            ui.from[ui.page] = { row: i, top: typeof ctrl._topItem === "number" ? ctrl._topItem : 0 };
            if (a === "c" || a === "h") { ui.prof = a; a = "prof"; }
            ui.row = 0;
            build(a, a === "dist" ? indexOf(DIST, st[ui.prof].dist) : a === "mode" ? indexOf(MODES, st.mode) : 0);
        }
    }
    function indexOf(list, v) {
        for (var i = 0; i < list.length; i++) { if (list[i][0] === v) { return i; } }
        return 0;
    }
    function back() {
        var to = ui.page === "dist" ? "prof" : (ui.page === "prof" || ui.page === "mode") ? "hud" : "main", at = ui.from[to] || { row: 0, top: 0 };
        if (ui.page === "main") { close(); return; }
        ui.row = at.row;
        build(to, at.row, at.top);
    }
    function where() {
        try { return framework.getCurrentApp() + "/" + framework.getCurrCtxtId(); } catch (e) { return null; }
    }
    function load(done) {
        if (typeof window.List2Ctrl === "function") { done(); return; }
        var called = false;
        function finish() { if (!called) { called = true; done(); } }
        try { utility.loadCss(LIST_CSS); utility.loadScript(LIST_JS, null, finish); } catch (e) { finish(); return; }
        setTimeout(finish, 4000);
    }
    function open() {
        if (ui.layer || ui.loading) { return; }
        var at = where();
        ui.loading = true;
        load(function () {
            ui.loading = false;
            if (where() !== at || typeof window.List2Ctrl !== "function" || typeof window.LeftBtnCtrl !== "function") { return; }
            ui.at = at; ui.row = 0; ui.from = {}; ui.prof = "c"; ui.leftFocus = false;
            // known from last time: on screen at once, then brought up to date
            if (!st || link !== "ok") { st = null; link = "wait"; }
            note = "";
            try {
                ui.layer = make("hudMenu", document.body);
                make("CommonBgImg hudMenuBg", ui.layer);
                make("CommonRightChrome", ui.layer);
                ui.left = new window.LeftBtnCtrl("common", ui.layer, "hudMenuBack", { selectCallback: back });
                build("main", 0);
            } catch (e) { close(); return; }
            read();
            // away at once when the car shows something else (reversing camera, a call)
            watcher = setInterval(function () { if (where() !== ui.at) { close(); } }, 100);
        });
    }
    function close() {
        var layer = ui.layer;
        if (!layer) { return; }
        clearInterval(watcher);
        drop(ui.list, ui.box);
        if (ui.left) { try { ui.left.cleanUp(); } catch (e) { /* gone with the layer */ } }
        ui.layer = ui.box = ui.list = ui.left = ui.last = null;
        ui.page = "main";
        if (layer.parentNode) { layer.parentNode.removeChild(layer); }
    }

    // ---- the knob goes to our list while it is open
    function knob(ev, first) {
        var L = ui.list, r;
        if (ev === "goBack") { back(); return; }
        if (first || !L) { return; }
        if (ev === "touchActive" || ev === "controllerActive") {
            ui.left.handleControllerEvent(ev);
            L.handleControllerEvent(ev);
        } else if (ui.leftFocus) {
            r = ui.left.handleControllerEvent(ev);
            if (r === "giveFocusRight" && L.handleControllerEvent("acceptFocusFromLeft") === "consumed") {
                ui.left.handleControllerEvent("lostFocus");
                ui.leftFocus = false;
            }
        } else if (L.handleControllerEvent(ev) === "giveFocusLeft") {
            ui.left.handleControllerEvent("acceptFocusFromRight");
            L.handleControllerEvent("lostFocus");
            ui.leftFocus = true;
        }
    }
    function hookKnob() {
        var c = window.framework && framework.common, origKnob, origLeft;
        if (!c || typeof c.handleControllerEvent !== "function") { return false; }
        origKnob = c.handleControllerEvent;
        c.handleControllerEvent = function (ev, first) {
            if (!ui.layer) { return origKnob.apply(this, arguments); }
            try { knob(ev, first); } catch (e) { close(); }
        };
        origLeft = c._leftBtnSelectEvent;
        if (typeof origLeft === "function") {
            c._leftBtnSelectEvent = function () {
                if (ui.layer) { back(); return; }
                return origLeft.apply(this, arguments);
            };
        }
        return true;
    }

    // ---- the row in Applications
    var ITEM = { appData: { appName: "hudmenu", isVisible: true, audioSourceId: "None", mmuiEvent: "" },
                 text1: T.title, disabled: false, itemStyle: "style01", hasCaret: false };
    function hookSystem() {
        var app = null, props, origBuild, origSelect, origItem;
        try { app = framework.getAppInstance("system"); } catch (e) { app = null; }
        if (!app || !app._contextTable || !app._contextTable.Applications) { return false; }
        origBuild = app._buildApplicationsDataList;
        app._buildApplicationsDataList = function () {
            var list = origBuild.apply(this, arguments);
            try {
                if (this._currentContext && this._currentContext.ctxtId === "Applications" &&
                        list.items.indexOf(ITEM) < 0) {
                    list.items.push(ITEM);
                    list.itemCount = list.items.length;
                    if (!st && !busy) { read(); }       // ready by the time the row is tapped
                }
            } catch (e) { /* the stock list */ }
            return list;
        };
        function wrap(orig) {
            return function (ctrl, appData) {
                if (appData && appData.appName === "hudmenu") { open(); return; }
                return orig.apply(this, arguments);
            };
        }
        props = app._contextTable.Applications.controlProperties.List2Ctrl;
        origSelect = props.selectCallback;
        props.selectCallback = wrap(origSelect);
        origItem = app._menuItemSelectCallback;      // other add-ons route selections through this one
        if (typeof origItem === "function") { app._menuItemSelectCallback = wrap(origItem); }
        return true;
    }

    function start() {
        if (!document.body || !window.framework) { setTimeout(start, 200); return; }
        var css = document.createElement("style"), system = false, knobs = false;
        css.appendChild(document.createTextNode(
            ".hudMenu{position:absolute;left:0;top:64px;width:800px;height:416px;overflow:hidden;z-index:10005}" +
            ".hudMenu .hudMenuBg{top:-64px}" +
            ".hudMenu .CommonRightChrome,.hudMenu .LeftBtnCtrl,.hudMenu .TemplateWithStatusLeft{top:0}"));
        document.getElementsByTagName("head")[0].appendChild(css);
        // the system app is created some time after start-up; then nothing runs here
        var hooks = setInterval(function () {
            try { system = system || hookSystem(); } catch (e) { system = true; }
            try { knobs = knobs || hookKnob(); } catch (e2) { knobs = true; }
            if (system && knobs) { clearInterval(hooks); }
        }, 500);
    }
    window.HUDMENU = { version: "2.0" };
    start();
}());
