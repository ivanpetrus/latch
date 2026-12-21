import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! The unlock screen as a view of its own, for a settings menu: buy before
//! the trial ends. Push it with a plain BehaviorDelegate; Back closes it.
//!   WatchUi.pushView(new LatchQrView(url, id, title, note, accent),
//!       new WatchUi.BehaviorDelegate(), WatchUi.SLIDE_LEFT);
class LatchQrView extends WatchUi.View {
    private var _qr as ByteArray;
    private var _id as String;
    private var _title as String;
    private var _note as String;
    private var _accent as Number;

    function initialize(url as String, id as String, title as String, note as String, accent as Number) {
        View.initialize();
        _qr = LatchQr.matrix(url);
        _id = id;
        _title = title;
        _note = note;
        _accent = accent;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        LatchQr.drawUnlock(dc, _qr, null, _title, _id, _note, _accent);
    }
}
