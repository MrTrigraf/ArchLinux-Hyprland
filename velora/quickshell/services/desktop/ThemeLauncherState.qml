// Состояние окна обоев и тем.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    property bool opened: false

    function open() {
        AppLauncherState.close();
        CalendarLauncherState.close();
        ControlCenterState.close();
        NotificationLauncherState.close();
        opened = true;
    }

    function close() {
        opened = false;
    }

    function toggle() {
        if (opened)
            close();
        else
            open();
    }
}
