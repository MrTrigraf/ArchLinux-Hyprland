// Главный монитор оболочки.
// Хранится в JSON в каталоге состояния Quickshell.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string name: state.name

    function setMonitor(monitorName) {
        if (!monitorName || state.name === monitorName)
            return;
        state.name = monitorName;
    }

    FileView {
        path: Quickshell.statePath("main-monitor.json")
        watchChanges: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: state
            property string name: ""
        }
    }
}
