// Закреплённые приложения лаунчера.
// Хранится в JSON в каталоге состояния Quickshell.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // id desktop-записей в порядке закрепления
    readonly property list<string> ids: state.ids
    property int revision: 0

    function add(id) {
        if (!id)
            return;
        const list = state.ids.slice();
        if (list.indexOf(id) !== -1)
            return;
        list.push(id);
        state.ids = list;
        root.revision += 1;
    }

    function remove(id) {
        const list = state.ids.filter(item => item !== id);
        if (list.length === state.ids.length)
            return;
        state.ids = list;
        root.revision += 1;
    }

    function has(id) {
        return state.ids.indexOf(id) !== -1;
    }

    FileView {
        path: Quickshell.statePath("pinned-apps.json")
        watchChanges: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: state
            property list<string> ids: []
        }
    }
}
