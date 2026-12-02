// 40C3 "MODEL CITIZENS" hacker watch face
// Fonts: Jersey 10 + Hack. Icons + Lucky Cat from the 40C3 styleguide,
// packed as glyph fonts so everything can be drawn in one configurable color.

import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class ChaosFaceView extends WatchUi.WatchFace {

    // 40C3 palette, index = value of the "AccentColor" setting
    const PALETTE = [
        0x75B54B, // 0  green (key color 0)
        0xDFEED5, // A  light (key color A)
        0x13AEA3, // 1  teal
        0x999FCD, // 2  lavender
        0xB78FBF, // 3  lilac
        0xEB5D9D, // 4  pink
        0xEB6F83, // 5  rose
        0xF28931, // 6  orange
        0xFAB93E, // 7  yellow
        0x7EAE83, // 8  sage
        0xB69D93  // 10 taupe
    ];

    // Congress dates (40C3: 27.-30.12.2026, Hamburg Messe)
    const CON_YEAR  = 2026;
    const CON_MONTH = 12;
    const CON_DAY   = 27;
    const CON_DAYS  = 4;

    const WEEKDAYS = ["SO", "MO", "DI", "MI", "DO", "FR", "SA"];

    // glyphs in IconFont / IconSmall / CatFont
    const IC_STEPS = "a"; // Icon_Boot
    const IC_HEART = "b"; // Icon_Blinkenheart
    const IC_POWER = "c"; // Icon_USB
    const IC_BT    = "d"; // Icon_Bitspider
    const IC_MAIL  = "e"; // Chaospost
    const CAT_UP   = "u";
    const CAT_DOWN = "d";

    private var _fTime;
    private var _fAod;
    private var _fHead;
    private var _fData;
    private var _fSmall;
    private var _fIcon;
    private var _fIconS;
    private var _fCat;
    private var _sleeping as Boolean = false;
    private var _burnIn as Boolean = false;

    private var _col  as Number = 0x75B54B; // accent
    private var _mid  as Number = 0x75B54B; // ~65 % of accent
    private var _dark as Number = 0x75B54B; // ~30 % of accent (glow, always-on)

    function initialize() {
        WatchFace.initialize();
        var s = System.getDeviceSettings();
        if (s has :requiresBurnInProtection) {
            _burnIn = s.requiresBurnInProtection;
        }
        loadColors();
    }

    function onLayout(dc as Dc) as Void {
        _fTime  = WatchUi.loadResource(Rez.Fonts.TimeFont);
        _fAod   = WatchUi.loadResource(Rez.Fonts.AodFont);
        _fHead  = WatchUi.loadResource(Rez.Fonts.HeadFont);
        _fData  = WatchUi.loadResource(Rez.Fonts.DataFont);
        _fSmall = WatchUi.loadResource(Rez.Fonts.SmallFont);
        _fIcon  = WatchUi.loadResource(Rez.Fonts.IconFont);
        _fIconS = WatchUi.loadResource(Rez.Fonts.IconSmall);
        _fCat   = WatchUi.loadResource(Rez.Fonts.CatFont);
    }

    // called from the app when settings change
    function loadColors() as Void {
        var idx = 0;
        try {
            var v = Application.Properties.getValue("AccentColor");
            if (v instanceof Number) { idx = v; }
        } catch (e) {
            idx = 0;
        }
        if (idx < 0 || idx >= PALETTE.size()) { idx = 0; }
        _col  = PALETTE[idx] as Number;
        _mid  = shade(_col, 65);
        _dark = shade(_col, 30);
    }

    function onEnterSleep() as Void {
        _sleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _sleeping = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var t = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var timeStr = t.hour.format("%02X") + ":" + t.min.format("%02X");
        var vc = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // AMOLED always-on: minimal, dim, shifting every minute (burn-in)
        if (_sleeping && _burnIn) {
            var shifts = [[0, 0], [6, 4], [-6, 4], [6, -4], [-6, -4]];
            var sft = shifts[t.min % 5] as Array<Number>;
            dc.setColor(_dark, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx + sft[0], (h * 0.42).toNumber() + sft[1], _fAod, timeStr, vc);
            dc.drawText(cx + sft[0], (h * 0.58).toNumber() + sft[1], _fHead, "40C3", vc);
            return;
        }

        // shell prompt with blinking cursor
        var prompt = "modelcitizen@40c3:~$ ";
        var py = (h * 0.15).toNumber();
        var px = cx - dc.getTextWidthInPixels(prompt + "_", _fSmall) / 2;
        dc.setColor(_mid, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px, py, _fSmall, prompt, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        if (!_sleeping && (t.sec % 2 == 0)) {
            dc.setColor(_col, Graphics.COLOR_TRANSPARENT);
            dc.drawText(px + dc.getTextWidthInPixels(prompt, _fSmall), py, _fSmall, "_", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        // big hex time (24h) with glow
        var ty = (h * 0.305).toNumber();
        dc.setColor(_dark, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - 3, ty, _fTime, timeStr, vc);
        dc.drawText(cx + 3, ty, _fTime, timeStr, vc);
        dc.drawText(cx, ty - 3, _fTime, timeStr, vc);
        dc.drawText(cx, ty + 3, _fTime, timeStr, vc);
        dc.setColor(_col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, ty, _fTime, timeStr, vc);

        // date
        var date = WEEKDAYS[(t.day_of_week as Number) - 1] + " " + t.day.format("%02d") + "." + (t.month as Number).format("%02d") + ".";
        dc.setColor(_mid, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.455).toNumber(), _fSmall, date, vc);

        // Lucky Cat, waves every second
        var paw = ((t.sec % 2) == 0 || _sleeping) ? CAT_UP : CAT_DOWN;
        dc.setColor(_col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.595).toNumber(), _fCat, paw, vc);

        // sensor block: icon + value, both lines left-aligned
        var steps = getSteps();
        var bb = getBodyBattery();
        var stStr = " " + ((steps != null) ? steps.format("%05d") : "-----");
        var bbStr = " " + ((bb != null) ? bar(bb, 8) + " " + bb.format("%02d") : "[--------] --");
        var i1 = dc.getTextWidthInPixels(IC_STEPS, _fIcon);
        var i2 = dc.getTextWidthInPixels(IC_HEART, _fIcon);
        var iw = (i1 > i2) ? i1 : i2;
        var t1 = dc.getTextWidthInPixels(stStr, _fData);
        var t2 = dc.getTextWidthInPixels(bbStr, _fData);
        var x0 = cx - (iw + ((t1 > t2) ? t1 : t2)) / 2;
        var y1 = (h * 0.73).toNumber();
        var y2 = (h * 0.795).toNumber();
        var lj = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(_col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0 + (iw - i1) / 2, y1, _fIcon, IC_STEPS, lj);
        dc.drawText(x0 + (iw - i2) / 2, y2, _fIcon, IC_HEART, lj);
        dc.drawText(x0 + iw, y1, _fData, stStr, lj);
        dc.drawText(x0 + iw, y2, _fData, bbStr, lj);

        // congress status / survival tips, rotating every minute
        dc.setColor(_col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.858).toNumber(), _fSmall, footer(t), vc);

        // status line: power, bluetooth, messages
        var s = System.getDeviceSettings();
        var parts = [IC_POWER, " " + System.getSystemStats().battery.toNumber() + "%  ",
                     IC_BT,    s.phoneConnected ? " up  " : " dn  ",
                     IC_MAIL,  " " + s.notificationCount];
        var fonts = [_fIconS, _fSmall, _fIconS, _fSmall, _fIconS, _fSmall];
        var cols  = [_mid, _mid, _mid, _mid, _mid, _mid];
        var total = 0;
        for (var i = 0; i < parts.size(); i++) {
            total += dc.getTextWidthInPixels(parts[i] as String, fonts[i]);
        }
        drawRow(dc, cx - total / 2, (h * 0.918).toNumber(), parts, fonts, cols);
    }

    // ---------------------------------------------------------------------

    private function footer(t as Gregorian.Info) as String {
        var mode = (t.min as Number) % 3;
        if (mode == 1) { return "6h sleep|2 meals|1 shower"; }
        if (mode == 2) { return "drink water, not only mate"; }

        var today = Gregorian.moment({:year => t.year, :month => t.month as Number, :day => t.day,
                                      :hour => 0, :minute => 0, :second => 0});
        var start = Gregorian.moment({:year => CON_YEAR, :month => CON_MONTH, :day => CON_DAY,
                                      :hour => 0, :minute => 0, :second => 0});
        var diff = (start.value() - today.value()) / 86400;
        if (diff > 0) {
            return "T-" + diff + "d -> 40C3 Hamburg";
        }
        var day = 1 - diff;
        if (day <= CON_DAYS) {
            return "DAY " + day + "/" + CON_DAYS + " // be excellent";
        }
        return "40C3 done. go sleep.";
    }

    private function getSteps() as Number? {
        var info = ActivityMonitor.getInfo();
        return (info != null) ? info.steps : null;
    }

    private function getBodyBattery() as Number? {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
            var it = SensorHistory.getBodyBatteryHistory({:period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST});
            if (it != null) {
                var sample = it.next();
                if (sample != null && sample.data != null) {
                    return (sample.data as Numeric).toNumber();
                }
            }
        }
        return null;
    }

    private function bar(value as Number, len as Number) as String {
        var filled = (value * len + 50) / 100;
        if (filled > len) { filled = len; }
        if (filled < 0) { filled = 0; }
        var s = "[";
        for (var i = 0; i < len; i++) {
            s += (i < filled) ? "#" : "-";
        }
        return s + "]";
    }

    // scales an RGB color to pct percent brightness
    private function shade(c as Number, pct as Number) as Number {
        var r = ((c >> 16) & 0xFF) * pct / 100;
        var g = ((c >> 8) & 0xFF) * pct / 100;
        var b = (c & 0xFF) * pct / 100;
        return (r << 16) | (g << 8) | b;
    }

    // draws text/icon segments left to right, vertically centered on y
    private function drawRow(dc as Dc, x as Number, y as Number, texts as Array, fonts as Array, colors as Array) as Void {
        for (var i = 0; i < texts.size(); i++) {
            var txt = texts[i] as String;
            dc.setColor(colors[i] as Number, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y, fonts[i], txt, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            x += dc.getTextWidthInPixels(txt, fonts[i]);
        }
    }
}
