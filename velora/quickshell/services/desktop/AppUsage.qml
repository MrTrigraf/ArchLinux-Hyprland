// Счётчик запусков приложений: частые поднимаются выше в списке.
// Хранится в JSON в каталоге состояния Quickshell.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // { id: количество запусков }
    readonly property var counts: state.counts
    property int revision: 0

    function countOf(id) {
        const counts = state.counts || ({});
        const value = counts[id];
        return value === undefined ? 0 : value;
    }

    function bump(id) {
        if (!id)
            return;
        const counts = state.counts || ({});
        const next = Object.assign({}, counts);
        next[id] = root.countOf(id) + 1;
        state.counts = next;
        root.revision += 1;
    }

    FileView {
        path: Quickshell.statePath("app-usage.json")
        watchChanges: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: state
            property var counts: ({})
        }
    }
}
