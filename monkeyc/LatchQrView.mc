import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

//! The unlock screen as a view of its own, for a settings menu: buy before
//! the trial ends. Push it with a plain BehaviorDelegate; Back closes it.
//!   WatchUi.pushView(new LatchQrView(url, id, price),
//!       new WatchUi.BehaviorDelegate(), WatchUi.SLIDE_LEFT);
//! Nothing redraws a menu's screen by itself, so a timer keeps its time right.
class LatchQrView extends WatchUi.View {
    private var _qr as ByteArray;
    private var _id as String;
    private var _price as String;
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _min as Number = -1;

    function initialize(url as String, id as String, price as String) {
        View.initialize();
        _qr = LatchQr.matrix(url);
        _id = id;
        _price = price;
    }

    function onShow() as Void {
        _timer.start(method(:onSecond), 1000, true);
    }

    function onHide() as Void {
        _timer.stop();
    }

    function onSecond() as Void {
        if (System.getClockTime().min != _min) {
            WatchUi.requestUpdate();
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        _min = System.getClockTime().min;
        LatchQr.drawUnlock(dc, _qr, LatchQr.timeText(), _id, _price);
    }
}
