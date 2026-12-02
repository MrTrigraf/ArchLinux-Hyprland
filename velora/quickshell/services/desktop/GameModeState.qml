// Состояние игрового режима.
// Включается из game-mode.fish через IPC gamemode.
pragma Singleton

import QtQuick
import Quickshell
import qs.theme

Singleton {
    id: root

    property bool enabled: false

    onEnabledChanged: Style.animationsEnabled = !root.enabled

    function enable() {
        root.enabled = true;
    }

    function disable() {
        root.enabled = false;
    }

    function toggle() {
        root.enabled = !root.enabled;
    }
}
