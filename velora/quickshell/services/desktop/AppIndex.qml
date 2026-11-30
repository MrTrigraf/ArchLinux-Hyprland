// Индекс приложений: плоский отсортированный список desktop-записей.
// Запуск пишет приложение в счётчик частоты AppUsage.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // [{ id, name, icon, entry, key }]
    property var entries: []

    // Счётчик для пересчёта биндингов после перестройки списка
    property int revision: 0

    function rebuild() {
        const source = DesktopEntries.applications.values;
        const list = [];
        for (let i = 0; i < source.length; i++) {
            const entry = source[i];
            list.push({
                id: entry.id,
                name: entry.name,
                icon: entry.icon,
                entry: entry,
                key: entry.name.toLowerCase()
            });
        }
        list.sort((a, b) => a.key.localeCompare(b.key));

        root.entries = list;
        root.revision += 1;
    }

    function byId(id) {
        const list = root.entries;
        for (let i = 0; i < list.length; i++)
            if (list[i].id === id)
                return list[i];
        return null;
    }

    function launch(item) {
        if (!item || !item.entry)
            return;

        const entry = item.entry;
        // execute() игнорирует Terminal=true; консольные приложения
        // запускаем в kitty, как это делает rofi.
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

    Component.onCompleted: root.rebuild()

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            root.rebuild();
        }
    }
}
