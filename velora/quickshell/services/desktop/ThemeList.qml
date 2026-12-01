// Список тем и переключение темы.
// Обои темы устанавливает сам theme.fish: перезагрузка Quickshell
// не может прервать эту операцию.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string veloraDir: Quickshell.shellDir.slice(0, Quickshell.shellDir.lastIndexOf("/"))
    readonly property string themesDir: veloraDir + "/themes"

    // [{ name, dir }]
    property var items: []

    function refresh() {
        proc.running = false;
        proc.running = true;
    }

    function apply(name) {
        Quickshell.execDetached(["fish", root.veloraDir + "/appearance/theme.fish", "set", name]);
    }

    Process {
        id: proc
        command: ["find", root.themesDir, "-mindepth", "2", "-maxdepth", "2", "-name", "theme.conf"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const list = [];
                const lines = this.text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const conf = lines[i];
                    if (!conf || conf.indexOf("/current/") !== -1)
                        continue;
                    const dir = conf.slice(0, conf.lastIndexOf("/"));
                    const name = dir.slice(dir.lastIndexOf("/") + 1);
                    list.push({ name: name, dir: dir });
                }
                list.sort((a, b) => a.name.localeCompare(b.name));
                root.items = list;
            }
        }
    }
}
