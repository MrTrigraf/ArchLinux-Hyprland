// Состояние окна календаря.
// Открытие закрывает окно обоев и тем и лаунчер приложений, и наоборот.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property bool opened: false

    function open() {
        ThemeLauncherState.close();
        AppLauncherState.close();
        ControlCenterState.close();
        NotificationLauncherState.close();
        root.opened = true;
    }

    function close() {
        root.opened = false;
    }

    function toggle() {
        if (root.opened)
            root.close();
        else
            root.open();
    }
}
