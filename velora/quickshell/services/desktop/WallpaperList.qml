// Список обоев активной темы, установка обоев и запоминание
// последней выбранной обои в theme.conf текущей темы.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // velora/ — родитель папки quickshell
    readonly property string veloraDir: Quickshell.shellDir.slice(0, Quickshell.shellDir.lastIndexOf("/"))
    readonly property string wallpapersDir: veloraDir + "/themes/current/wallpapers"

    property var items: []
    property string pendingTheme: ""
    property string pendingWallpaper: ""

    function refresh() {
        proc.running = false;
        proc.running = true;
    }

    function apply(path) {
        // Короткая анимация fade: 0.4 с вместо 3 с по умолчанию
        Quickshell.execDetached(["awww", "img", "--transition-type", "fade",
            "--transition-duration", "0.4", "--transition-fps", "60", path]);
    }

    // Запоминает обои в theme.conf темы: ключ ## wallpaper
    function remember(themeName, path) {
        if (!themeName || !path)
            return;
        pendingTheme = themeName;
        pendingWallpaper = path.slice(path.lastIndexOf("/") + 1);
        const conf = root.veloraDir + "/themes/" + themeName + "/theme.conf";
        if (meta.loaded && meta.path === conf)
            writeMeta();
        else
            meta.path = conf;
    }

    function writeMeta() {
        if (!root.pendingWallpaper)
            return;
        let text = meta.text();
        text = text.replace(/^##\s*wallpaper\s*=.*$/m,
            "## wallpaper = " + root.pendingWallpaper);
        meta.setText(text);
        root.pendingWallpaper = "";
    }

    Process {
        id: proc
        command: ["find", root.wallpapersDir, "-maxdepth", "1", "-type", "f"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const list = this.text.split("\n")
                    .filter(s => /\.(png|jpe?g|webp)$/i.test(s));
                list.sort();
                root.items = list;
            }
        }
    }

    FileView {
        id: meta
        path: ""
        onLoaded: {
            if (root.pendingWallpaper)
                root.writeMeta();
        }
    }
}
