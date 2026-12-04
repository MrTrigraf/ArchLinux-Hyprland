// Главный бар: пилюля сверху по центру.
// При открытии окна обоев и тем бар сам разворачивается в окно:
// ширина, высота и скругление анимируются. Верхняя точка не смещается,
// место сверху резервируется постоянно.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services.desktop
import qs.surfaces.applauncher
import qs.surfaces.bar.sections
import qs.surfaces.calendarlauncher
import qs.surfaces.controlcenter
import qs.surfaces.themelauncher
import qs.theme

PanelWindow {
    id: root

    required property ShellScreen targetScreen

    // Аварийное включение: таймер в shell.qml не получил данные за 12 попыток
    property bool forceVisible: false

    // Открыт любой из лаунчеров: обои/темы, приложения/файлы, календарь
    // или Control Center
    readonly property bool launcherOpened: ThemeLauncherState.opened
        || AppLauncherState.opened || CalendarLauncherState.opened
        || ControlCenterState.opened

    // Окно обоев и тем остаётся загруженным после закрытия.
    // Остальные лаунчеры выгружаются после анимации закрытия.
    property bool themeLauncherLoaded: false
    property bool appLauncherLoaded: false
    property bool calendarLauncherLoaded: false
    property bool controlCenterLoaded: false

    // Защита от простоя: отдельной поверхности нет, используется окно бара
    IdleInhibitor {
        window: root
        enabled: IdleInhibitState.enabled
    }

    // Выгрузка после анимации закрытия. Ждём длительность анимации,
    // иначе содержимое исчезает без плавного сжатия поверхности.
    // Окно обоев и тем остаётся загруженным по решению пользователя.
    Timer {
        id: appUnloadTimer

        interval: Style.animation(Style.animationClose) + 20
        onTriggered: {
            if (!AppLauncherState.opened && !GameModeState.enabled)
                root.appLauncherLoaded = false;
        }
    }

    Timer {
        id: calendarUnloadTimer

        interval: Style.animation(Style.animationClose) + 20
        onTriggered: {
            if (!CalendarLauncherState.opened && !GameModeState.enabled)
                root.calendarLauncherLoaded = false;
        }
    }

    Timer {
        id: controlCenterUnloadTimer

        interval: Style.animation(Style.animationClose) + 20
        onTriggered: {
            if (!ControlCenterState.opened && !GameModeState.enabled)
                root.controlCenterLoaded = false;
        }
    }

    Connections {
        target: ThemeLauncherState
        function onOpenedChanged() {
            if (ThemeLauncherState.opened)
                root.themeLauncherLoaded = true;
            else if (GameModeState.enabled)
                root.themeLauncherLoaded = false;
        }
    }

    Connections {
        target: AppLauncherState
        function onOpenedChanged() {
            if (AppLauncherState.opened) {
                root.appLauncherLoaded = true;
                appUnloadTimer.stop();
                return;
            }
            if (GameModeState.enabled) {
                root.appLauncherLoaded = false;
                return;
            }
            appUnloadTimer.restart();
        }
    }

    Connections {
        target: CalendarLauncherState
        function onOpenedChanged() {
            if (CalendarLauncherState.opened) {
                root.calendarLauncherLoaded = true;
                calendarUnloadTimer.stop();
                return;
            }
            if (GameModeState.enabled) {
                root.calendarLauncherLoaded = false;
                return;
            }
            calendarUnloadTimer.restart();
        }
    }

    Connections {
        target: ControlCenterState
        function onOpenedChanged() {
            if (ControlCenterState.opened) {
                root.controlCenterLoaded = true;
                controlCenterUnloadTimer.stop();
                return;
            }
            if (GameModeState.enabled) {
                root.controlCenterLoaded = false;
                return;
            }
            controlCenterUnloadTimer.restart();
        }
    }

    // В игровом режиме закрываем окна и выгружаем их содержимое
    Connections {
        target: GameModeState
        function onEnabledChanged() {
            if (!GameModeState.enabled)
                return;
            ThemeLauncherState.close();
            AppLauncherState.close();
            CalendarLauncherState.close();
            ControlCenterState.close();
            appUnloadTimer.stop();
            calendarUnloadTimer.stop();
            controlCenterUnloadTimer.stop();
            root.themeLauncherLoaded = false;
            root.appLauncherLoaded = false;
            root.calendarLauncherLoaded = false;
            root.controlCenterLoaded = false;
        }
    }

    screen: root.targetScreen

    // До готовности данных Hyprland бар скрыт. Аварийный случай — forceVisible.
    visible: metrics.dataReady || root.forceVisible

    MainBarConfig {
        id: config
    }

    // Календарь имеет собственные размеры окна и оформление
    CalendarLauncherConfig {
        id: calendarConfig
    }

    // Control Center: своё скругление окна, размеры — общие из Style
    ControlCenterConfig {
        id: controlCenterConfig
    }

    // Окно панели остаётся не меньше общего окна лаунчеров:
    // поверхность в нём анимируется, клики ограничивает маска
    readonly property int windowWidthDesign: Math.max(Style.windowWidth, calendarConfig.width)
    readonly property int windowHeightDesign: Math.max(Style.windowHeight, calendarConfig.height)

    // Открыт именно календарь: поверхность берёт его размеры и прозрачность
    readonly property bool calendarMode: CalendarLauncherState.opened

    // Открыт именно Control Center: своё скругление окна
    readonly property bool controlCenterMode: ControlCenterState.opened

    // Три якоря: верх, лево, право.
    // Противоположные якоря left+right принудительно задают ширину окна,
    // а одинаковые боковые отступы центрируют пилюлю.
    anchors {
        top: true
        left: true
        right: true
    }

    // Размеры окна задаёт LauncherSurface: бар или развёрнутое окно
    margins {
        top: metrics.px(Style.topMargin)
        left: Math.max(0, Math.round((root.targetScreen.width - metrics.px(root.windowWidthDesign)) / 2))
        right: Math.max(0, Math.round((root.targetScreen.width - metrics.px(root.windowWidthDesign)) / 2))
        bottom: 0
    }

    // Окно постоянно размера развёрнутого вида: меняется только поверхность
    // внутри, поэтому анимация не дёргает композитор. Кликабельна только
    // сама поверхность — остальное проходит сквозь окно.
    implicitHeight: metrics.px(root.windowHeightDesign)
    // Кликабельна только сама поверхность
    mask: Region { item: surface }

    // Окно прозрачное: форму рисует Rectangle ниже
    color: "transparent"
    // Верхнее место резервирует только полоса бара, независимо от высоты окна
    exclusiveZone: metrics.px(Style.topMargin + config.height)

    aboveWindows: true
    WlrLayershell.layer: WlrLayer.Overlay
    // Клавиатурный фокус сразу при открытии, без движения мыши
    // Фокус держится до конца анимации: смена на None сразу обрывает её
    WlrLayershell.keyboardFocus: (root.launcherOpened || surface.active)
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    Metrics {
        id: metrics
        screen: root.targetScreen
    }

    LauncherSurface {
        id: surface
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top

        opened: root.launcherOpened
        closedWidth: metrics.px(config.width)
        closedHeight: metrics.px(config.height)
        closedRadius: Style.barRadius
        closedOpacity: config.opacity
        closedColor: Theme.selectionBackground
        openWidth: metrics.px(root.calendarMode ? calendarConfig.width : Style.windowWidth)
        openHeight: metrics.px(root.calendarMode ? calendarConfig.height : Style.windowHeight)
        openRadius: root.calendarMode
            ? calendarConfig.radius
            : (root.controlCenterMode ? controlCenterConfig.windowRadius : Style.windowRadius)
        openOpacity: root.calendarMode ? calendarConfig.opacity : Style.windowOpacity
        openColor: Theme.background
        borderWidthPx: metrics.px(Style.borderWidth)
        borderColor: Theme.accent
        borderAlpha: Style.borderOpacity

        LeftSection {
            visible: !root.launcherOpened
            anchors.left: parent.left
            anchors.leftMargin: metrics.px(config.padding)
            anchors.verticalCenter: parent.verticalCenter
            factor: metrics.factor
            firstWorkspace: config.workspaceFirst
            lastWorkspace: config.workspaceLast
            contentGap: config.contentGap
            onArchClicked: ThemeLauncherState.toggle()
        }

        CenterSection {
            visible: !root.launcherOpened
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            factor: metrics.factor
            onClockClicked: CalendarLauncherState.toggle()
        }

        RightSection {
            visible: !root.launcherOpened
            anchors.right: parent.right
            anchors.rightMargin: metrics.px(config.padding)
            anchors.verticalCenter: parent.verticalCenter
            factor: metrics.factor
            contentGap: config.rightContentGap
            controlCenterGlyph: config.controlCenterGlyph
            onControlCenterClicked: ControlCenterState.toggle()
        }

        // Контент создаётся при первом открытии, дальше остаётся загруженным
        Loader {
            id: themeLauncherLoader
            anchors.fill: parent
            active: ThemeLauncherState.opened
                || (root.themeLauncherLoaded && !GameModeState.enabled)
            opacity: ThemeLauncherState.opened ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Style.animation(ThemeLauncherState.opened
                        ? Style.animationOpen : Style.animationClose)
                    easing.type: Easing.OutCubic
                }
            }

            sourceComponent: Component {
                ThemeLauncherContent {
                    anchors.fill: parent
                    factor: metrics.factor
                }
            }
        }

        Loader {
            id: appLauncherLoader
            anchors.fill: parent
            active: AppLauncherState.opened
                || (root.appLauncherLoaded && !GameModeState.enabled)
            opacity: AppLauncherState.opened ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Style.animation(AppLauncherState.opened
                        ? Style.animationOpen : Style.animationClose)
                    easing.type: Easing.OutCubic
                }
            }

            sourceComponent: Component {
                AppLauncherContent {
                    anchors.fill: parent
                    factor: metrics.factor
                }
            }
        }

        Loader {
            id: calendarLauncherLoader
            anchors.fill: parent
            active: CalendarLauncherState.opened
                || (root.calendarLauncherLoaded && !GameModeState.enabled)
            opacity: CalendarLauncherState.opened ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Style.animation(CalendarLauncherState.opened
                        ? Style.animationOpen : Style.animationClose)
                    easing.type: Easing.OutCubic
                }
            }

            sourceComponent: Component {
                CalendarLauncherContent {
                    anchors.fill: parent
                    factor: metrics.factor
                }
            }
        }

        Loader {
            id: controlCenterLoader
            anchors.fill: parent
            active: ControlCenterState.opened
                || (root.controlCenterLoaded && !GameModeState.enabled)
            opacity: ControlCenterState.opened ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Style.animation(ControlCenterState.opened
                        ? Style.animationOpen : Style.animationClose)
                    easing.type: Easing.OutCubic
                }
            }

            sourceComponent: Component {
                ControlCenterContent {
                    anchors.fill: parent
                    factor: metrics.factor
                    panelWindow: root
                }
            }
        }
    }
}
