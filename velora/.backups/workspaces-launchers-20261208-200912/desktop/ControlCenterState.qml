// Состояние окна Control Center.
// Открытие закрывает остальные лаунчеры, и наоборот.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property bool opened: false

    // Заявка из лаунчера уведомлений: открыть попап этого уведомления.
    // Control Center забирает заявку при открытии.
    property var pendingNotification: null

    function openNotification(item) {
        root.pendingNotification = item;
        root.open();
    }

    function open() {
        ThemeLauncherState.close();
        AppLauncherState.close();
        CalendarLauncherState.close();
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
