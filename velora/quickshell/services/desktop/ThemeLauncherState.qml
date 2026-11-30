// Состояние окна обоев и тем.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    property bool opened: false

    function open() {
        AppLauncherState.close();
        opened = true;
    }

    function close() {
        opened = false;
    }

    function toggle() {
        opened = !opened;
    }
}
