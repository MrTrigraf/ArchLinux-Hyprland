// Закреплённые файлы и папки лаунчера.
// Хранится в JSON в каталоге состояния Quickshell.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // [{ path, dir }]
    readonly property var items: state.items

    // Счётчик для пересчёта биндингов после записи списка
    property int revision: 0

    function add(path, isDir) {
        if (!path || path === "/")
            return;

        const list = state.items.slice();
        for (let i = 0; i < list.length; i++)
            if (list[i].path === path)
                return;

        list.push({ path: path, dir: isDir === true });
        state.items = list;
        root.revision += 1;
    }

    function remove(path) {
        const list = state.items.filter(item => item.path !== path);
        if (list.length === state.items.length)
            return;

        state.items = list;
        root.revision += 1;
    }

    function has(path) {
        const list = state.items;
        for (let i = 0; i < list.length; i++)
            if (list[i].path === path)
                return true;
        return false;
    }

    FileView {
        path: Quickshell.statePath("pinned-files.json")
        watchChanges: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: state
            property var items: []
        }
    }
}
