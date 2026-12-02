// Состояние окна Control Center.
// Открытие закрывает остальные лаунчеры, и наоборот.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property bool opened: false

    function open() {
        ThemeLauncherState.close();
        AppLauncherState.close();
        CalendarLauncherState.close();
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
