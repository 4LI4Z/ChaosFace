import Toybox.Complications;
import Toybox.Lang;
import Toybox.WatchUi;

// Tapping the calendar row opens the watch's own calendar view,
// since a watch face can only read the event's time, not its title.
class ChaosFaceDelegate extends WatchUi.WatchFaceDelegate {

    private var _view as ChaosFaceView;

    function initialize(view as ChaosFaceView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    function onPress(evt as WatchUi.ClickEvent) as Boolean {
        var box = _view.eventBox;
        if (box == null || !(Toybox has :Complications) || !(Complications has :exitTo)) {
            return false;
        }
        var xy = evt.getCoordinates();
        var x = xy[0];
        var y = xy[1];
        if (x < box[0] || x > box[0] + box[2] || y < box[1] || y > box[1] + box[3]) {
            return false;
        }
        try {
            Complications.exitTo(new Complications.Id(Complications.COMPLICATION_TYPE_CALENDAR_EVENTS));
            return true;
        } catch (e) {
            return false;
        }
    }
}
