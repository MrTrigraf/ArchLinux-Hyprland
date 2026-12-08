// Защита от простоя: пока включена, hypridle не получает событий простоя.
// Состояние только в памяти: перезапуск оболочки выключает защиту.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property bool enabled: false

    function setEnabled(value) {
        root.enabled = value;
    }

    function toggle() {
        root.enabled = !root.enabled;
    }
}
