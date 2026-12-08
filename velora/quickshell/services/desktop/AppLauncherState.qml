// Состояние окна лаунчера приложений и файлов.
// Открытие лаунчера закрывает окно обоев и тем, и наоборот.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property bool opened: false

    // Режим: "apps" или "files"
    property string mode: "apps"

    function open(mode) {
        if (mode === "apps" || mode === "files")
            root.mode = mode;
        ThemeLauncherState.close();
        CalendarLauncherState.close();
        ControlCenterState.close();
        NotificationLauncherState.close();
        root.opened = true;
    }

    function close() {
        root.opened = false;
    }

    function toggle(mode) {
        if (root.opened && root.mode === mode)
            root.close();
        else
            root.open(mode);
    }
}
