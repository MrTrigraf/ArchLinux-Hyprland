// Содержимое окна лаунчера: поиск, вкладки Apps и Files, списки.
import QtQuick
import Quickshell
import qs.lib
import qs.services.desktop
import qs.components
import qs.theme

Item {
    id: root

    // Ловит ввод, если строка поиска потеряла фокус
    focus: AppLauncherState.opened

    property real factor: 1

    // Активная вкладка: 0 — Apps, 1 — Files
    property int activeTab: 0
    // Активная панель: 0 — вкладки, 1 — содержимое
    property int activePane: 1
    property int tabCursor: 0
    property int selectedApps: 0
    property int selectedFiles: 0

    // Браузер путей для + Add и для входа в закреплённую папку
    property bool browsing: false
    property string browseMode: "add"
    property string browseRoot: ""

    readonly property string searchText: search.input.text

    // Ввод работает, даже если строка поиска не в фокусе
    Keys.onPressed: (event) => {
        if (search.input.activeFocus)
            return;
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier | Qt.ShiftModifier))
            return;
        if (event.key === Qt.Key_Backspace) {
            if (search.input.text.length > 0) {
                search.input.text = search.input.text.slice(0, -1);
                event.accepted = true;
            }
            return;
        }
        if (event.text && event.text.length === 1) {
            const code = event.text.charCodeAt(0);
            if (code >= 32 && code !== 127) {
                search.input.text += event.text;
                event.accepted = true;
            }
        }
    }

    readonly property var appRows: {
        const revision = AppIndex.revision;
        const pinnedRevision = PinnedApps.revision;
        const usageRevision = AppUsage.revision;
        const query = root.searchText.trim();
        const queryLower = query.toLowerCase();
        const all = AppIndex.entries;
        const list = [];

        if (query !== "") {
            const matches = [];
            for (let i = 0; i < all.length; i++)
                if (Fuzzy.matchLower(all[i].nameLower, queryLower))
                    matches.push(all[i]);

            matches.sort((a, b) => {
                const rankA = root.appRank(a, queryLower);
                const rankB = root.appRank(b, queryLower);
                if (rankA !== rankB)
                    return rankA - rankB;
                const countA = AppUsage.countOf(a.id);
                const countB = AppUsage.countOf(b.id);
                if (countA !== countB)
                    return countB - countA;
                return a.nameLower.localeCompare(b.nameLower);
            });

            for (let i = 0; i < matches.length; i++)
                list.push({ kind: "app", item: matches[i] });
            return list;
        }

        // Закреплённые сверху, в порядке закрепления
        const pinned = PinnedApps.ids;
        const pinnedSet = {};
        for (let i = 0; i < pinned.length; i++) {
            pinnedSet[pinned[i]] = true;
            const item = AppIndex.byId(pinned[i]);
            if (item)
                list.push({ kind: "app", item: item, pinned: true });
        }

        // Остальные: частые выше, затем по алфавиту
        const rest = [];
        for (let i = 0; i < all.length; i++)
            if (!pinnedSet[all[i].id])
                rest.push(all[i]);

        rest.sort((a, b) => {
            const countA = AppUsage.countOf(a.id);
            const countB = AppUsage.countOf(b.id);
            if (countA !== countB)
                return countB - countA;
            return a.nameLower.localeCompare(b.nameLower);
        });

        if (list.length > 0 && rest.length > 0)
            list.push({ kind: "sep" });

        for (let i = 0; i < rest.length; i++)
            list.push({ kind: "app", item: rest[i] });

        return list;
    }

    // 0 — имя начинается с запроса, 1 — запрос внутри, 2 — нечёткое совпадение
    function appRank(item, queryLower) {
        if (item.nameLower.startsWith(queryLower))
            return 0;
        if (item.nameLower.indexOf(queryLower) > 0)
            return 1;
        return 2;
    }

    readonly property var fileRows: {
        const revision = PinnedFiles.revision;
        const query = root.searchText.trim();
        const items = PinnedFiles.items;
        const list = [];

        for (let i = 0; i < items.length; i++) {
            const item = items[i];
            const name = root.baseName(item.path);
            if (query !== "" && !Fuzzy.match(name, query) && !Fuzzy.match(item.path, query))
                continue;
            list.push({
                kind: "file",
                path: item.path,
                name: name,
                dir: item.dir === true
            });
        }

        if (!root.browsing)
            list.push({ kind: "add" });

        return list;
    }

    AppLauncherConfig {
        id: config
    }

    function baseName(path) {
        if (!path)
            return "";
        const index = path.lastIndexOf("/");
        return index === -1 ? path : path.slice(index + 1);
    }

    function resetForOpen() {
        root.activeTab = AppLauncherState.mode === "files" ? 1 : 0;
        root.tabCursor = root.activeTab;
        root.activePane = 1;
        root.browsing = false;
        root.browseMode = "add";
        root.browseRoot = "";
        root.selectedApps = 0;
        root.selectedFiles = 0;
        search.input.text = "";
        Qt.callLater(function () {
            search.input.forceActiveFocus();
        });
    }

    function switchTab(delta) {
        root.activeTab = (root.activeTab + delta + 2) % 2;
        root.tabCursor = root.activeTab;
        root.activePane = 1;
        root.browsing = false;
        root.browseMode = "add";
        root.browseRoot = "";
        root.selectedApps = 0;
        root.selectedFiles = 0;
        root.focusSearch();
    }

    function focusSearch() {
        Qt.callLater(function () {
            search.input.forceActiveFocus();
        });
    }

    function moveApps(delta) {
        const rows = root.appRows;
        const count = rows.length;
        if (count === 0)
            return;

        let index = root.selectedApps;
        for (let step = 0; step < count; step++) {
            index = (index + delta + count) % count;
            if (rows[index].kind === "app") {
                root.selectedApps = index;
                return;
            }
        }
    }

    function moveFiles(delta) {
        const count = root.fileRows.length;
        if (count === 0)
            return;
        root.selectedFiles = (root.selectedFiles + delta + count) % count;
        // Список мог перестроиться после + Add: прокручиваем после раскладки
        Qt.callLater(function () {
            if (root.selectedFiles < files.count)
                files.positionViewAtIndex(root.selectedFiles, ListView.Contain);
        });
    }

    function moveSelection(delta) {
        root.activePane = 1;
        if (root.activeTab === 0) {
            root.moveApps(delta);
        } else if (root.browsing) {
            browser.move(delta);
        } else {
            root.moveFiles(delta);
        }
    }

    function launchApp(row) {
        if (!row || row.kind !== "app")
            return;
        AppIndex.launch(row.item);
        AppLauncherState.close();
    }

    function openFile(path) {
        if (!path)
            return;
        Quickshell.execDetached(["fish",
            Quickshell.shellDir + "/scripts/open.fish", path]);
        AppLauncherState.close();
    }

    function startBrowse() {
        root.browseMode = "add";
        root.browseRoot = "";
        root.browsing = true;
        browser.reset();
        root.focusSearch();
    }

    // Вход в закреплённую папку без файлового менеджера
    function openFolder(path) {
        root.browseMode = "browse";
        root.browseRoot = path;
        root.browsing = true;
        browser.openAt(path);
        root.focusSearch();
    }

    function activateFileRow(row) {
        if (!row)
            return;
        if (row.kind === "add")
            root.startBrowse();
        else if (row.kind === "file") {
            if (row.dir)
                root.openFolder(row.path);
            else
                root.openFile(row.path);
        }
    }

    function removeSelected() {
        if (root.browsing)
            return;

        if (root.activeTab === 0) {
            const appRow = root.appRows[root.selectedApps];
            if (appRow && appRow.kind === "app" && appRow.pinned)
                PinnedApps.remove(appRow.item.id);
            return;
        }

        const row = root.fileRows[root.selectedFiles];
        if (!row || row.kind !== "file")
            return;
        PinnedFiles.remove(row.path);
    }

    // Shift+Enter: закрепить приложение или строку браузера
    function pinSelection() {
        if (root.browsing) {
            browser.pinSelected();
            return;
        }
        if (root.activeTab === 0) {
            const row = root.appRows[root.selectedApps];
            if (row && row.kind === "app")
                PinnedApps.add(row.item.id);
        }
    }

    function activateSelection() {
        if (root.activePane === 0) {
            root.activeTab = root.tabCursor;
            root.activePane = 1;
            root.selectedApps = 0;
            root.selectedFiles = 0;
            return;
        }

        if (root.activeTab === 0) {
            root.launchApp(root.appRows[root.selectedApps]);
            return;
        }

        if (root.browsing) {
            browser.activate();
            return;
        }

        const row = root.fileRows[root.selectedFiles];
        if (!row)
            return;
        root.activateFileRow(row);
    }

    function handleEscape() {
        if (!root.browsing) {
            AppLauncherState.close();
            return;
        }

        // Шаг назад по истории папок; на старте — выход из браузера
        if (browser.canGoUp()) {
            browser.up();
            return;
        }

        if (root.browseMode === "browse")
            root.selectPinned(root.browseRoot);
        root.browsing = false;
        root.focusSearch();
    }

    // Вернуть выбор на закреплённую строку, из которой открывали папку
    function selectPinned(path) {
        const rows = root.fileRows;
        for (let i = 0; i < rows.length; i++) {
            if (rows[i].path === path) {
                root.selectedFiles = i;
                return;
            }
        }
    }

    onSearchTextChanged: {
        root.selectedApps = 0;
        root.selectedFiles = 0;
    }

    onAppRowsChanged: {
        if (root.selectedApps >= root.appRows.length)
            root.selectedApps = Math.max(0, root.appRows.length - 1);
    }

    onFileRowsChanged: {
        if (root.selectedFiles >= root.fileRows.length)
            root.selectedFiles = Math.max(0, root.fileRows.length - 1);
    }

    Component.onCompleted: {
        AppIndex.ensure();
        if (AppLauncherState.opened)
            root.resetForOpen();
    }

    Connections {
        target: AppLauncherState

        function onOpenedChanged() {
            if (AppLauncherState.opened)
                root.resetForOpen();
        }

        function onModeChanged() {
            if (AppLauncherState.opened)
                root.resetForOpen();
        }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: AppLauncherState.opened
        onActivated: root.handleEscape()
    }

    // Tab листает список, Shift+Tab — назад
    Shortcut {
        sequence: "Tab"
        context: Qt.WindowShortcut
        enabled: AppLauncherState.opened
        onActivated: root.moveSelection(1)
    }

    Shortcut {
        sequence: "Backtab"
        context: Qt.WindowShortcut
        enabled: AppLauncherState.opened
        onActivated: root.moveSelection(-1)
    }

    // Ctrl+Tab переключает Apps и Files
    Shortcut {
        sequence: "Ctrl+Tab"
        context: Qt.WindowShortcut
        enabled: AppLauncherState.opened
        onActivated: root.switchTab(1)
    }

    Shortcut {
        sequence: "Return"
        context: Qt.WindowShortcut
        enabled: AppLauncherState.opened
        onActivated: root.activateSelection()
    }

    Shortcut {
        sequence: "Enter"
        context: Qt.WindowShortcut
        enabled: AppLauncherState.opened
        onActivated: root.activateSelection()
    }

    Shortcut {
        sequence: "Shift+Return"
        context: Qt.WindowShortcut
        enabled: AppLauncherState.opened
        onActivated: root.pinSelection()
    }

    Shortcut {
        sequence: "Shift+Enter"
        context: Qt.WindowShortcut
        enabled: AppLauncherState.opened
        onActivated: root.pinSelection()
    }

    Shortcut {
        sequence: "Delete"
        context: Qt.WindowShortcut
        enabled: AppLauncherState.opened
        onActivated: root.removeSelected()
    }

    enabled: AppLauncherState.opened

    Column {
        anchors.fill: parent
        anchors.margins: Math.round(Style.windowPadding * root.factor)
        spacing: Math.round(Style.windowGap * root.factor)

        SearchField {
            id: search
            width: parent.width
            height: Math.round(Style.searchHeight * root.factor)
            factor: root.factor
            iconSize: Style.searchIconSize
            fontSize: Style.searchFontSize
            cornerRadius: Style.windowRadius
            placeholder: root.activeTab === 0 ? "Search apps" : "Search files"
        }

        Row {
            width: parent.width
            height: parent.height - search.height - parent.spacing
            spacing: Math.round(Style.windowGap * root.factor)

            Item {
                id: tabsPane
                width: Math.round(Style.tabsWidth * root.factor)
                height: parent.height

                TabsColumn {
                    anchors.fill: parent
                    anchors.margins: Math.round(4 * root.factor)
                    factor: root.factor
                    iconSize: Style.tabIconSize
                    fontSize: Style.tabFontSize
                    tabGap: Style.tabGap
                    radius: Style.tabRadius
                    tabs: [
                        { icon: "apps", label: "Apps" },
                        { icon: "folder", label: "Files" }
                    ]
                    activeTab: root.activeTab
                    cursorTab: root.activePane === 0 ? root.tabCursor : -1
                    paneActive: root.activePane === 0
                    onTabClicked: (index) => {
                        root.activeTab = index;
                        root.tabCursor = index;
                        root.activePane = 1;
                        root.browsing = false;
                        root.selectedApps = 0;
                        root.selectedFiles = 0;
                    }
                }
            }

            Item {
                id: stack
                width: parent.width - tabsPane.width - parent.spacing
                height: parent.height

                AppsList {
                    id: apps
                    anchors.fill: parent
                    visible: root.activeTab === 0
                    factor: root.factor
                    rows: root.appRows
                    selectedIndex: root.selectedApps
                    paneActive: root.activePane === 1 && root.activeTab === 0
                    rowHeight: config.rowHeight
                    rowGap: config.rowGap
                    rowRadius: config.rowRadius
                    rowIconSize: config.rowIconSize
                    rowFontSize: config.rowFontSize
                    separatorHeight: config.separatorHeight

                    onItemClicked: (index) => {
                        root.selectedApps = index;
                        root.launchApp(root.appRows[index]);
                    }
                }

                FilesList {
                    id: files
                    anchors.fill: parent
                    visible: root.activeTab === 1 && !root.browsing
                    factor: root.factor
                    rows: root.fileRows
                    selectedIndex: root.selectedFiles
                    paneActive: root.activePane === 1 && root.activeTab === 1
                    rowHeight: config.rowHeight
                    rowGap: config.rowGap
                    rowRadius: config.rowRadius
                    rowIconSize: config.rowIconSize
                    rowFontSize: config.rowFontSize
                    addIconSize: config.addIconSize

                    onItemClicked: (index) => {
                        root.selectedFiles = index;
                        root.activateFileRow(root.fileRows[index]);
                    }

                    onAddRequested: root.startBrowse()

                }

                PathBrowser {
                    id: browser
                    anchors.fill: parent
                    visible: root.activeTab === 1 && root.browsing
                    factor: root.factor
                    query: root.searchText

                    onPinned: (path, isDir) => {
                        PinnedFiles.add(path, isDir);
                        if (root.browseMode === "add")
                            root.browsing = false;
                        root.focusSearch();
                    }

                    onFileActivated: (path) => root.openFile(path)

                    onUpRequested: root.handleEscape()

                    onExited: root.browsing = false
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.activeTab === 0 && root.appRows.length === 0
                    text: "Nothing found"
                    color: Theme.selectionForeground
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(14 * root.factor)
                }
            }
        }
    }
}
