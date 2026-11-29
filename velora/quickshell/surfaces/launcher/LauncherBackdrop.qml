// Прозрачный слой на весь экран: клик по свободной области закрывает окно.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services.desktop

PanelWindow {
    id: root

    required property ShellScreen targetScreen

    screen: root.targetScreen
    visible: LauncherState.opened
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    focusable: false
    aboveWindows: true
    WlrLayershell.layer: WlrLayer.Top

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    MouseArea {
        anchors.fill: parent
        onClicked: LauncherState.close()
    }
}
