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
import qs.surfaces.notificationlauncher
import qs.surfaces.themelauncher
import qs.theme

PanelWindow {
    id: root

    required property ShellScreen targetScreen

    // Аварийное включение: таймер в shell.qml не получил данные за 12 попыток
    property bool forceVisible: false

    // Главный монитор: уведомления показываются только на нём
    property bool mainScreen: false

    // Лаунчеры открываются только на мониторе, где активное окно
    readonly property bool launcherHost: root.targetScreen !== null
        && LauncherHost.monitor === root.targetScreen.name

    // На этом экране есть развёрнутое на весь экран окно.
    // У HyprlandToplevel нет свойства fullscreen: полный экран считается
    // по активному workspace монитора — HyprlandWorkspace.hasFullscreen.
    readonly property bool fullscreenOnScreen: {
        const monitor = Hyprland.monitorFor(root.targetScreen);
        if (!monitor)
            return false;
        const workspace = monitor.activeWorkspace;
        return workspace ? workspace.hasFullscreen : false;
    }

    // Диапазон workspace этого бара: главный 1–5, второй 6–10
    property int workspaceFirst: 1
    property int workspaceLast: 5

    // Открыт интерактивный лаунчер: обои/темы, приложения/файлы,
    // календарь или Control Center. Только они забирают клавиатуру.
    readonly property bool interactiveOpened: root.launcherHost && (
        ThemeLauncherState.opened
        || AppLauncherState.opened || CalendarLauncherState.opened
        || ControlCenterState.opened)

    // Лаунчер уведомлений показывается только на главном мониторе
    readonly property bool notificationShown: NotificationLauncherState.opened
        && root.mainScreen

    // Открыт любой из лаунчеров
    readonly property bool launcherOpened: root.interactiveOpened
        || root.notificationShown

    // Окно обоев и тем остаётся загруженным после закрытия.
    // Остальные лаунчеры выгружаются после анимации закрытия.
    property bool themeLauncherLoaded: false
    property bool appLauncherLoaded: false
    property bool calendarLauncherLoaded: false
    property bool controlCenterLoaded: false
    property bool notificationLauncherLoaded: false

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

    Timer {
        id: notificationUnloadTimer

        interval: Style.animation(Style.animationClose) + 20
        onTriggered: {
            if (!NotificationLauncherState.opened && !GameModeState.enabled)
                root.notificationLauncherLoaded = false;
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

    Connections {
        target: NotificationLauncherState
        function onOpenedChanged() {
            if (NotificationLauncherState.opened) {
                if (root.mainScreen)
                    root.notificationLauncherLoaded = true;
                notificationUnloadTimer.stop();
                return;
            }
            if (GameModeState.enabled) {
                root.notificationLauncherLoaded = false;
                return;
            }
            notificationUnloadTimer.restart();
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
            NotificationLauncherState.close();
            appUnloadTimer.stop();
            calendarUnloadTimer.stop();
            controlCenterUnloadTimer.stop();
            notificationUnloadTimer.stop();
            root.themeLauncherLoaded = false;
            root.appLauncherLoaded = false;
            root.calendarLauncherLoaded = false;
            root.controlCenterLoaded = false;
            root.notificationLauncherLoaded = false;
        }
    }

    screen: root.targetScreen

    // До готовности данных Hyprland бар скрыт. Аварийный случай — forceVisible.
    // На fullscreen активного окна бар тоже скрывается. Если в fullscreen
    // открыт лаунчер или уведомление, окно возвращается без резерва места:
    // содержимое рисуется поверх приложения.
    visible: (metrics.dataReady || root.forceVisible)
        && (!root.fullscreenOnScreen || root.launcherOpened || surface.active)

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

    // Лаунчер уведомлений: свои ширина, высота и время показа
    NotificationLauncherConfig {
        id: notificationConfig
    }

    // Окно панели остаётся не меньше общего окна лаунчеров:
    // поверхность в нём анимируется, клики ограничивает маска
    readonly property int windowWidthDesign: Math.max(Style.windowWidth,
        calendarConfig.width, notificationConfig.width)
    readonly property int windowHeightDesign: Math.max(Style.windowHeight,
        calendarConfig.height, notificationConfig.maxHeight)

    // Открыт именно календарь: поверхность берёт его размеры и прозрачность
    readonly property bool calendarMode: CalendarLauncherState.opened

    // Открыт именно Control Center: своё скругление окна
    readonly property bool controlCenterMode: ControlCenterState.opened

    // Открыт именно лаунчер уведомлений: свои размеры и прозрачность
    readonly property bool notificationMode: root.notificationShown

    readonly property int openWidthDesign: root.calendarMode
        ? calendarConfig.width
        : (root.notificationMode ? notificationConfig.width : Style.windowWidth)
    readonly property int openHeightDesign: root.calendarMode
        ? calendarConfig.height
        : (root.notificationMode
            ? notificationConfig.maxHeight : Style.windowHeight)
    readonly property int openRadiusDesign: root.calendarMode
        ? calendarConfig.radius
        : (root.controlCenterMode ? controlCenterConfig.windowRadius
        : (root.notificationMode ? notificationConfig.radius : Style.windowRadius))
    readonly property real openOpacityDesign: root.calendarMode
        ? calendarConfig.opacity
        : (root.notificationMode ? notificationConfig.opacity : Style.windowOpacity)

    // Высота уведомления по содержимому, в пределах minHeight..maxHeight
    readonly property int notificationHeightPx: {
        const item = notificationLauncherLoader.item;
        if (!item)
            return metrics.px(notificationConfig.minHeight);
        return Math.max(metrics.px(notificationConfig.minHeight),
            Math.min(metrics.px(notificationConfig.maxHeight),
                item.implicitHeight));
    }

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
        left: Math.max(0, Math.round(((root.targetScreen ? root.targetScreen.width : 0)
            - metrics.px(root.windowWidthDesign)) / 2))
        right: Math.max(0, Math.round(((root.targetScreen ? root.targetScreen.width : 0)
            - metrics.px(root.windowWidthDesign)) / 2))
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
    // Верхнее место резервирует только полоса бара, независимо от высоты окна.
    // В fullscreen место не резервируется: окно лаунчера рисуется поверх.
    exclusiveZone: root.fullscreenOnScreen
        ? 0 : metrics.px(Style.topMargin + config.height)

    aboveWindows: true
    WlrLayershell.layer: WlrLayer.Overlay
    // Клавиатурный фокус сразу при открытии, без движения мыши
    // Фокус держится до конца анимации: смена на None сразу обрывает её.
    // Лаунчер уведомлений фокус не забирает: управление только мышью.
    WlrLayershell.keyboardFocus: (root.interactiveOpened
        || (surface.active && !root.notificationLauncherLoaded))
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
        openWidth: metrics.px(root.openWidthDesign)
        openHeight: root.notificationMode
            ? root.notificationHeightPx : metrics.px(root.openHeightDesign)
        openRadius: root.openRadiusDesign
        openOpacity: root.openOpacityDesign
        openColor: Theme.background
        borderWidthPx: metrics.px(Style.borderWidth)
        borderColor: root.notificationMode
            ? Notifications.currentColor : Theme.accent
        borderAlpha: Style.borderOpacity

        LeftSection {
            visible: !root.launcherOpened
            anchors.left: parent.left
            anchors.leftMargin: metrics.px(config.padding)
            anchors.verticalCenter: parent.verticalCenter
            factor: metrics.factor
            firstWorkspace: root.workspaceFirst
            lastWorkspace: root.workspaceLast
            contentGap: config.contentGap
            onArchClicked: {
                LauncherHost.beginForScreen(root.targetScreen
                    ? root.targetScreen.name : "");
                ThemeLauncherState.toggle();
            }
        }

        CenterSection {
            visible: !root.launcherOpened
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            factor: metrics.factor
            onClockClicked: {
                LauncherHost.beginForScreen(root.targetScreen
                    ? root.targetScreen.name : "");
                CalendarLauncherState.toggle();
            }
        }

        RightSection {
            visible: !root.launcherOpened
            anchors.right: parent.right
            anchors.rightMargin: metrics.px(config.padding)
            anchors.verticalCenter: parent.verticalCenter
            factor: metrics.factor
            contentGap: config.rightContentGap
            controlCenterGlyph: config.controlCenterGlyph
            onControlCenterClicked: {
                LauncherHost.beginForScreen(root.targetScreen
                    ? root.targetScreen.name : "");
                ControlCenterState.toggle();
            }
        }

        // Контент создаётся при первом открытии, дальше остаётся загруженным
        Loader {
            id: themeLauncherLoader
            anchors.fill: parent
            active: root.launcherHost && (ThemeLauncherState.opened
                || (root.themeLauncherLoaded && !GameModeState.enabled))
            opacity: root.launcherHost && ThemeLauncherState.opened ? 1 : 0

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
            active: root.launcherHost && (AppLauncherState.opened
                || (root.appLauncherLoaded && !GameModeState.enabled))
            opacity: root.launcherHost && AppLauncherState.opened ? 1 : 0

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
            active: root.launcherHost && (CalendarLauncherState.opened
                || (root.calendarLauncherLoaded && !GameModeState.enabled))
            opacity: root.launcherHost && CalendarLauncherState.opened ? 1 : 0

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
            active: root.launcherHost && (ControlCenterState.opened
                || (root.controlCenterLoaded && !GameModeState.enabled))
            opacity: root.launcherHost && ControlCenterState.opened ? 1 : 0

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

        // Лаунчер уведомлений: только на главном мониторе
        Loader {
            id: notificationLauncherLoader
            anchors.fill: parent
            active: root.notificationShown
                || (root.notificationLauncherLoaded && !GameModeState.enabled)
            opacity: root.notificationShown ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Style.animation(root.notificationShown
                        ? Style.animationOpen : Style.animationClose)
                    easing.type: Easing.OutCubic
                }
            }

            sourceComponent: Component {
                NotificationLauncherContent {
                    anchors.fill: parent
                    factor: metrics.factor
                }
            }
        }
    }
}
