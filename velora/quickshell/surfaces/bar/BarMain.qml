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
import qs.surfaces.themelauncher
import qs.theme

PanelWindow {
    id: root

    required property ShellScreen targetScreen

    // Аварийное включение: таймер в shell.qml не получил данные за 12 попыток
    property bool forceVisible: false

    // Открыт любой из лаунчеров: обои/темы или приложения/файлы
    readonly property bool launcherOpened: ThemeLauncherState.opened || AppLauncherState.opened

    screen: root.targetScreen

    // До готовности данных Hyprland бар скрыт. Аварийный случай — forceVisible.
    visible: metrics.dataReady || root.forceVisible

    MainBarConfig {
        id: config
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
        left: Math.max(0, Math.round((root.targetScreen.width - metrics.px(Style.windowWidth)) / 2))
        right: Math.max(0, Math.round((root.targetScreen.width - metrics.px(Style.windowWidth)) / 2))
        bottom: 0
    }

    // Окно постоянно размера развёрнутого вида: меняется только поверхность
    // внутри, поэтому анимация не дёргает композитор. Кликабельна только
    // сама поверхность — остальное проходит сквозь окно.
    implicitHeight: metrics.px(Style.windowHeight)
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
        closedRadius: metrics.px(Style.barRadius)
        closedOpacity: config.opacity
        closedColor: Theme.selectionBackground
        openWidth: metrics.px(Style.windowWidth)
        openHeight: metrics.px(Style.windowHeight)
        openRadius: metrics.px(Style.windowRadius)
        openOpacity: Style.windowOpacity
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
        }

        RightSection {
            visible: !root.launcherOpened
            anchors.right: parent.right
            anchors.rightMargin: metrics.px(config.padding)
            anchors.verticalCenter: parent.verticalCenter
            factor: metrics.factor
            contentGap: config.rightContentGap
            controlCenterGlyph: config.controlCenterGlyph
        }

        ThemeLauncherContent {
            id: launcherContent
            anchors.fill: parent
            factor: metrics.factor
            opacity: ThemeLauncherState.opened ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: ThemeLauncherState.opened ? Style.animationOpen : Style.animationClose
                    easing.type: Easing.OutCubic
                }
            }
        }

        AppLauncherContent {
            id: appLauncherContent
            anchors.fill: parent
            factor: metrics.factor
            opacity: AppLauncherState.opened ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: AppLauncherState.opened ? Style.animationOpen : Style.animationClose
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
