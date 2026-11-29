// Главный бар: пилюля сверху по центру.
// При открытии окна обоев и тем бар сам разворачивается в окно:
// ширина, высота и скругление анимируются. Верхняя точка не смещается,
// место сверху резервируется постоянно.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services.desktop
import qs.surfaces.bar.sections
import qs.surfaces.launcher
import qs.theme

PanelWindow {
    id: root

    required property ShellScreen targetScreen

    // Аварийное включение: таймер в shell.qml не получил данные за 12 попыток
    property bool forceVisible: false

    screen: root.targetScreen

    // До готовности данных Hyprland бар скрыт. Аварийный случай — forceVisible.
    visible: metrics.dataReady || root.forceVisible

    MainBarConfig {
        id: config
    }

    LauncherConfig {
        id: launcher
    }

    // Три якоря: верх, лево, право.
    // Противоположные якоря left+right принудительно задают ширину окна,
    // а одинаковые боковые отступы центрируют пилюлю.
    anchors {
        top: true
        left: true
        right: true
    }

    // Размеры окна: бар или развёрнутое окно.
    // Behavior анимирует каждое изменение, включая смену ширины через отступы.
    property int panelWidth: metrics.px(LauncherState.opened ? launcher.width : config.width)
    property int panelHeight: metrics.px(LauncherState.opened ? launcher.height : config.height)
    property int panelRadius: metrics.px(LauncherState.opened ? launcher.radius : config.radius)
    property real panelOpacity: LauncherState.opened ? launcher.opacity : config.opacity

    Behavior on panelWidth {
        NumberAnimation {
            duration: launcher ? (LauncherState.opened ? launcher.openDuration : launcher.closeDuration) : 200
            easing.type: LauncherState.opened ? Easing.OutCubic : Easing.InCubic
        }
    }

    Behavior on panelHeight {
        NumberAnimation {
            duration: launcher ? (LauncherState.opened ? launcher.openDuration : launcher.closeDuration) : 200
            easing.type: LauncherState.opened ? Easing.OutCubic : Easing.InCubic
        }
    }

    Behavior on panelRadius {
        NumberAnimation {
            duration: launcher ? (LauncherState.opened ? launcher.openDuration : launcher.closeDuration) : 200
            easing.type: Easing.OutCubic
        }
    }

    Behavior on panelOpacity {
        NumberAnimation {
            duration: launcher ? (LauncherState.opened ? launcher.openDuration : launcher.closeDuration) : 200
            easing.type: Easing.OutCubic
        }
    }

    margins {
        top: metrics.px(config.topMargin)
        left: Math.max(0, Math.round((root.targetScreen.width - metrics.px(launcher.width)) / 2))
        right: Math.max(0, Math.round((root.targetScreen.width - metrics.px(launcher.width)) / 2))
        bottom: 0
    }

    // Окно постоянно размера развёрнутого вида: меняется только поверхность
    // внутри, поэтому анимация не дёргает композитор. Кликабельна только
    // сама поверхность — остальное проходит сквозь окно.
    implicitHeight: metrics.px(launcher.height)
    mask: Region { item: surface }

    // Окно прозрачное: форму рисует Rectangle ниже
    color: "transparent"
    // Верхнее место резервирует только полоса бара, независимо от высоты окна
    exclusiveZone: metrics.px(config.topMargin + config.height)

    aboveWindows: true
    WlrLayershell.layer: WlrLayer.Overlay
    // Клавиатурный фокус сразу при открытии, без движения мыши
    WlrLayershell.keyboardFocus: LauncherState.opened
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    Metrics {
        id: metrics
        screen: root.targetScreen
    }

    Rectangle {
        id: surface
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.panelWidth
        height: root.panelHeight
        radius: root.panelRadius
        color: Qt.rgba(
            LauncherState.opened ? Theme.background.r : Theme.selectionBackground.r,
            LauncherState.opened ? Theme.background.g : Theme.selectionBackground.g,
            LauncherState.opened ? Theme.background.b : Theme.selectionBackground.b,
            root.panelOpacity)
        // Обводка скопирована с бара: те же толщина и прозрачность
        border.width: metrics.px(config.borderWidth)
        border.color: Qt.rgba(
            Theme.accent.r,
            Theme.accent.g,
            Theme.accent.b,
            config.borderOpacity)
        clip: true

        LeftSection {
            visible: !LauncherState.opened
            anchors.left: parent.left
            anchors.leftMargin: metrics.px(config.padding)
            anchors.verticalCenter: parent.verticalCenter
            factor: metrics.factor
            firstWorkspace: config.workspaceFirst
            lastWorkspace: config.workspaceLast
            contentGap: config.contentGap
            onArchClicked: LauncherState.toggle()
        }

        CenterSection {
            visible: !LauncherState.opened
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            factor: metrics.factor
        }

        RightSection {
            visible: !LauncherState.opened
            anchors.right: parent.right
            anchors.rightMargin: metrics.px(config.padding)
            anchors.verticalCenter: parent.verticalCenter
            factor: metrics.factor
            contentGap: config.rightContentGap
            controlCenterGlyph: config.controlCenterGlyph
        }

        LauncherContent {
            id: launcherContent
            anchors.fill: parent
            factor: metrics.factor
            opacity: LauncherState.opened ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: launcher
                        ? (LauncherState.opened ? launcher.openDuration : launcher.closeDuration)
                        : 200
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
