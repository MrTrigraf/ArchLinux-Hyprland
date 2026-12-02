// Индекс приложений: плоский отсортированный список desktop-записей.
// Запуск пишет приложение в счётчик частоты AppUsage.
// Индекс строится лениво при первом обращении.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // [{ id, name, nameLower, icon, entry }]
    property var entries: []
    property var indexById: ({})
    property bool built: false

    // Счётчик для пересчёта биндингов после перестройки списка
    property int revision: 0

    function ensure() {
        if (!root.built)
            root.rebuild();
    }

    function rebuild() {
        const source = DesktopEntries.applications.values;
        const list = [];
        const map = {};

        for (let i = 0; i < source.length; i++) {
            const entry = source[i];
            const nameLower = entry.name.toLowerCase();
            const item = {
                id: entry.id,
                name: entry.name,
                nameLower: nameLower,
                icon: entry.icon,
                entry: entry
            };
            list.push(item);
            map[entry.id] = item;
        }

        list.sort((a, b) => a.nameLower.localeCompare(b.nameLower));

        root.entries = list;
        root.indexById = map;
        root.built = true;
        root.revision += 1;
    }

    function byId(id) {
        const item = root.indexById[id];
        return item === undefined ? null : item;
    }

    function launch(item) {
        if (!item || !item.entry)
            return;

        const entry = item.entry;
        // execute() игнорирует Terminal=true; консольные приложения
        // запускаем в kitty, как консольный лаунчер.
        if (entry.runInTerminal) {
            Quickshell.execDetached({
                command: ["kitty", "--detach", "-e"].concat(entry.command),
                workingDirectory: entry.workingDirectory
            });
        } else {
            entry.execute();
        }

        AppUsage.bump(item.id);
    }

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            if (root.built)
                root.rebuild();
        }
    }
}
