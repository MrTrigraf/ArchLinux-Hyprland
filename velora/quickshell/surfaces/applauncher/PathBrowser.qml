// Браузер папки: список подпапок и файлов.
// Enter на папке — вход внутрь, Enter на файле — открыть.
// Shift+Enter или кнопка значка — закрепить.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.lib
import qs.theme

Item {
    id: root

    property real factor: 1
    property int selectedIndex: 0
    // Фильтр по имени и пути
    property string query: ""

    // Текущая папка браузера
    property string dir: Quickshell.env("HOME")
    // [{ path, name, dir }]
    property var entries: []

    // История спуска: [{ dir, path }] — куда возвращаться и что выбрать
    property var backStack: []
    property string pendingSelect: ""

    readonly property var rows: {
        const list = [];
        for (let i = 0; i < root.entries.length; i++) {
            const entry = root.entries[i];
            if (root.query !== ""
                && !Fuzzy.match(entry.name, root.query)
                && !Fuzzy.match(entry.path, root.query))
                continue;
            list.push({
                kind: entry.dir ? "dir" : "file",
                path: entry.path,
                name: entry.name,
                dir: entry.dir
            });
        }
        return list;
    }

    signal pinned(string path, bool isDir)
    signal fileActivated(string path)
    signal upRequested()
    signal exited()

    function parentOf(path) {
        if (!path || path === "/")
            return "/";
        const index = path.lastIndexOf("/");
        if (index <= 0)
            return "/";
        return path.slice(0, index);
    }

    function displayPath(path) {
        const home = Quickshell.env("HOME");
        if (home && path.indexOf(home) === 0)
            return "~" + path.slice(home.length);
        return path;
    }

    function reset() {
        root.backStack = [];
        root.pendingSelect = "";
        root.selectedIndex = 0;
        const home = Quickshell.env("HOME");
        if (root.dir === home)
            root.reload();
        else
            root.dir = home;
    }

    function openAt(path) {
        root.backStack = [];
        root.pendingSelect = "";
        root.selectedIndex = 0;
        if (root.dir === path)
            root.reload();
        else
            root.dir = path;
    }

    function canGoUp() {
        return root.backStack.length > 0;
    }

    // Шаг назад по истории; выбор возвращается на папку, из которой спустились
    function up() {
        if (root.backStack.length === 0)
            return false;

        const last = root.backStack[root.backStack.length - 1];
        root.backStack = root.backStack.slice(0, -1);
        root.pendingSelect = last.path;
        root.dir = last.dir;
        return true;
    }

    function move(delta) {
        const count = root.rows.length;
        if (count === 0)
            return;
        root.selectedIndex = (root.selectedIndex + delta + count) % count;
    }

    function activate() {
        const row = root.rows[root.selectedIndex];
        if (!row)
            return;

        if (row.kind === "dir") {
            root.backStack = root.backStack.concat([{ dir: root.dir, path: row.path }]);
            root.dir = row.path;
        } else if (row.kind === "file") {
            root.fileActivated(row.path);
        }
    }

    function pin(index) {
        const row = root.rows[index];
        if (!row)
            return;
        root.pinned(row.path, row.dir === true);
    }

    function pinSelected() {
        root.pin(root.selectedIndex);
    }

    function parse(text) {
        const lines = text.split("\n");
        const dirs = [];
        const files = [];

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (!line)
                continue;
            const tab = line.indexOf("\t");
            if (tab < 0)
                continue;

            const type = line.slice(0, tab);
            const path = line.slice(tab + 1);
            if (!path)
                continue;

            const name = path.slice(path.lastIndexOf("/") + 1);
            if (!name)
                continue;

            const item = { path: path, name: name, dir: type === "d" };
            if (item.dir)
                dirs.push(item);
            else
                files.push(item);
        }

        dirs.sort((a, b) => a.name.localeCompare(b.name));
        files.sort((a, b) => a.name.localeCompare(b.name));
        root.entries = dirs.concat(files);

        // Вернуть выбор на папку, из которой пришли
        if (root.pendingSelect) {
            if (root.query === "") {
                const all = root.entries;
                for (let i = 0; i < all.length; i++) {
                    if (all[i].path === root.pendingSelect) {
                        root.selectedIndex = i;
                        break;
                    }
                }
            }
            root.pendingSelect = "";
        }
    }

    function reload() {
        scan.exec(["find", root.dir,
            "-mindepth", "1",
            "-maxdepth", "1",
            "-printf", "%Y\t%p\n"]);
    }

    onDirChanged: {
        root.selectedIndex = 0;
        root.reload();
    }

    onRowsChanged: {
        if (root.selectedIndex >= root.rows.length)
            root.selectedIndex = Math.max(0, root.rows.length - 1);
    }

    onSelectedIndexChanged: Qt.callLater(function () {
        if (root.selectedIndex >= 0 && root.selectedIndex < list.count)
            list.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    })

    Process {
        id: scan
        command: []

        stdout: StdioCollector {
            onStreamFinished: root.parse(this.text)
        }
    }

    Item {
        id: backButton
        anchors.left: parent.left
        anchors.top: parent.top
        width: Math.round(20 * root.factor)
        height: Math.round(20 * root.factor)

        Text {
            anchors.centerIn: parent
            text: "arrow_back"
            color: backHover.hovered ? Theme.accent : Theme.selectionForeground
            font.family: Style.iconFamily
            font.pixelSize: Math.round(14 * root.factor)
            font.variableAxes: ({ "FILL": 0, "wght": 400, "GRAD": 0, "opsz": 24 })
        }

        HoverHandler {
            id: backHover
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.upRequested()
        }
    }

    Text {
        id: header
        anchors.left: backButton.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: Math.round(6 * root.factor)
        height: Math.round(20 * root.factor)
        verticalAlignment: Text.AlignVCenter
        text: root.displayPath(root.dir)
        color: Theme.selectionForeground
        font.family: Style.fontFamily
        font.pixelSize: Math.round(11 * root.factor)
        elide: Text.ElideMiddle
    }

    ListView {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        clip: true
        cacheBuffer: 0
        model: root.rows
        spacing: Math.round(2 * root.factor)

        onCountChanged: {
            if (root.selectedIndex >= count)
                root.selectedIndex = Math.max(0, count - 1);
        }

        delegate: Item {
            id: cell

            required property int index
            required property var modelData

            width: ListView.view.width
            height: Math.round(24 * root.factor)

            Rectangle {
                anchors.fill: parent
                radius: Math.round(4 * root.factor)
                color: cell.index === root.selectedIndex
                    ? Theme.selectionBackground
                    : "transparent"
            }

            IconImage {
                id: rowIcon
                anchors.left: parent.left
                anchors.leftMargin: Math.round(6 * root.factor)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(15 * root.factor)
                height: width
                source: cell.modelData.dir
                    ? Quickshell.iconPath("folder", "folder")
                    : Quickshell.iconPath("text-x-generic", "text-x-generic")
                asynchronous: true
            }

            Text {
                anchors.left: rowIcon.right
                anchors.leftMargin: Math.round(8 * root.factor)
                anchors.right: parent.right
                anchors.rightMargin: Math.round(8 * root.factor)
                anchors.verticalCenter: parent.verticalCenter
                text: cell.modelData.name
                color: cell.index === root.selectedIndex
                    ? Theme.accent
                    : Theme.foreground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(13 * root.factor)
                elide: Text.ElideRight
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.selectedIndex = cell.index;
                    root.activate();
                }
            }
        }
    }
}
