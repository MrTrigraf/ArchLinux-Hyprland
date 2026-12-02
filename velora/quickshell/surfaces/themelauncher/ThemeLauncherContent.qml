// Содержимое окна обоев и тем внутри бара.
import QtQuick
import qs.components
import qs.services.desktop
import qs.theme

Item {
    id: root

    property real factor: 1

    // Активная вкладка: 0 — Walls, 1 — Themes
    property int activeTab: 0
    // Активная панель: 0 — вкладки, 1 — содержимое
    property int activePane: 1
    property int tabCursor: 0
    property int selectedWall: 0
    property int selectedTheme: 0

    property string searchText: search.input.text

    readonly property var filteredWalls: WallpaperList.items.filter(
        p => p.toLowerCase().indexOf(root.searchText.toLowerCase()) !== -1)

    readonly property var filteredThemes: ThemeList.items.filter(
        t => t.name.toLowerCase().indexOf(root.searchText.toLowerCase()) !== -1)

    ThemeLauncherConfig {
        id: config
    }

    // Escape закрывает окно независимо от того, где фокус,
    // в том числе когда курсор над строкой поиска
    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: ThemeLauncherState.opened
        onActivated: ThemeLauncherState.close()
    }

    // Tab прокручивает сетку на ряд вниз, Shift+Tab — на ряд вверх
    Shortcut {
        sequence: "Tab"
        context: Qt.WindowShortcut
        enabled: ThemeLauncherState.opened
        onActivated: root.scrollRows(1)
    }

    Shortcut {
        sequence: "Backtab"
        context: Qt.WindowShortcut
        enabled: ThemeLauncherState.opened
        onActivated: root.scrollRows(-1)
    }

    // Ctrl+Tab переключает меню обоев и тем
    Shortcut {
        sequence: "Ctrl+Tab"
        context: Qt.WindowShortcut
        enabled: ThemeLauncherState.opened
        onActivated: root.switchTab()
    }

    Shortcut {
        sequence: "Return"
        context: Qt.WindowShortcut
        enabled: ThemeLauncherState.opened
        onActivated: root.activateSelection()
    }

    Shortcut {
        sequence: "Enter"
        context: Qt.WindowShortcut
        enabled: ThemeLauncherState.opened
        onActivated: root.activateSelection()
    }

    enabled: ThemeLauncherState.opened

    onSearchTextChanged: {
        root.selectedWall = 0;
        root.selectedTheme = 0;
    }

    function applyWall(index) {
        const path = root.filteredWalls[index];
        if (!path)
            return;
        WallpaperList.apply(path);
        WallpaperList.remember(Theme.themeName, path);
        ThemeLauncherState.close();
    }

    function applyTheme(index) {
        const item = root.filteredThemes[index];
        if (!item)
            return;
        ThemeList.apply(item.name);
        ThemeLauncherState.close();
    }

    // Смещение выбора на один ряд; после последнего пункта обход идёт на первый
    function scrollRows(direction) {
        const wallMode = root.activeTab === 0;
        const n = wallMode ? root.filteredWalls.length : root.filteredThemes.length;
        if (n === 0)
            return;
        const view = wallMode ? walls : themes;
        // GridView.columns не задан при flow LeftToRight, ряд считаем сами
        const perRow = Math.max(1, Math.floor(view.width / view.cellWidth));
        const step = perRow * direction;
        root.activePane = 1;
        if (wallMode)
            root.selectedWall = ((root.selectedWall + step) % n + n) % n;
        else
            root.selectedTheme = ((root.selectedTheme + step) % n + n) % n;
    }

    function switchTab() {
        root.activeTab = root.activeTab === 0 ? 1 : 0;
        root.tabCursor = root.activeTab;
        root.activePane = 1;
    }

    function activateSelection() {
        if (root.activePane === 0) {
            root.activeTab = root.tabCursor;
            root.activePane = 1;
        } else if (root.activeTab === 0) {
            root.applyWall(root.selectedWall);
        } else {
            root.applyTheme(root.selectedTheme);
        }
    }

    Component.onCompleted: {
        if (ThemeLauncherState.opened) {
            WallpaperList.refresh();
            ThemeList.refresh();
        }
    }

    Connections {
        target: ThemeLauncherState

        function onOpenedChanged() {
            if (!ThemeLauncherState.opened)
                return;
            root.activePane = 1;
            root.selectedWall = 0;
            root.selectedTheme = 0;
            search.input.text = "";
            WallpaperList.refresh();
            ThemeList.refresh();
        }
    }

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
        }

        Row {
            width: parent.width
            height: parent.height - search.height - parent.spacing
            spacing: Math.round(Style.windowGap * root.factor)

            // Левая панель без своего фона: фон общий с окном обоев и тем
            Item {
                id: tabsPane
                width: Math.round(Style.tabsWidth * root.factor)
                height: parent.height

                TabsColumn {
                    id: tabs
                    anchors.fill: parent
                    anchors.margins: Math.round(4 * root.factor)
                    factor: root.factor
                    iconSize: Style.tabIconSize
                    fontSize: Style.tabFontSize
                    tabGap: Style.tabGap
                    radius: Style.tabRadius
                    activeTab: root.activeTab
                    cursorTab: root.activePane === 0 ? root.tabCursor : -1
                    paneActive: root.activePane === 0
                    onTabClicked: (index) => {
                        root.activeTab = index;
                        root.tabCursor = index;
                        root.activePane = 0;
                    }
                }
            }

            Item {
                width: parent.width - tabsPane.width - parent.spacing
                height: parent.height

                WallpaperGrid {
                    id: walls
                    anchors.fill: parent
                    visible: root.activeTab === 0
                    factor: root.factor
                    cardWidth: config.cardWidth
                    cardHeight: config.cardHeight
                    cardGap: config.cardGap
                    cardRadius: config.cardRadius
                    labelHeight: config.labelHeight
                    labelGap: config.labelGap
                    model: root.filteredWalls
                    selectedIndex: root.selectedWall
                    paneActive: root.activePane === 1
                    onSelectedIndexChanged: positionViewAtIndex(selectedIndex, GridView.Contain)

                    onItemClicked: (index) => {
                        root.activePane = 1;
                        if (root.selectedWall === index)
                            root.applyWall(index);
                        else
                            root.selectedWall = index;
                    }
                    onItemActivated: (index) => root.applyWall(index)
                }

                ThemesGrid {
                    id: themes
                    anchors.fill: parent
                    visible: root.activeTab === 1
                    factor: root.factor
                    cardWidth: config.cardWidth
                    cardHeight: config.cardHeight
                    cardGap: config.cardGap
                    cardRadius: config.cardRadius
                    model: root.filteredThemes
                    selectedIndex: root.selectedTheme
                    paneActive: root.activePane === 1
                    onSelectedIndexChanged: positionViewAtIndex(selectedIndex, GridView.Contain)

                    onItemClicked: (index) => {
                        root.activePane = 1;
                        if (root.selectedTheme === index)
                            root.applyTheme(index);
                        else
                            root.selectedTheme = index;
                    }
                    onItemActivated: (index) => root.applyTheme(index)
                }

                Text {
                    anchors.centerIn: parent
                    visible: (root.activeTab === 0 && root.filteredWalls.length === 0)
                        || (root.activeTab === 1 && root.filteredThemes.length === 0)
                    text: "Nothing found"
                    color: Theme.selectionForeground
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(14 * root.factor)
                }
            }
        }
    }
}
