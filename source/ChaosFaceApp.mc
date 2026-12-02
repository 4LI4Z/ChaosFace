import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class ChaosFaceApp extends Application.AppBase {

    private var _view as ChaosFaceView?;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new ChaosFaceView();
        _view = view;
        return [ view, new ChaosFaceDelegate(view) ];
    }

    // color changed in Garmin Connect / Connect IQ app
    function onSettingsChanged() as Void {
        if (_view != null) {
            (_view as ChaosFaceView).loadColors();
        }
        WatchUi.requestUpdate();
    }
}

function getApp() as ChaosFaceApp {
    return Application.getApp() as ChaosFaceApp;
}
