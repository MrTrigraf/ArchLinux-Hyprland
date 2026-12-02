// Прозрачный слой на весь экран: клик по свободной области закрывает
// любой лаунчер — обои/темы, приложения/файлы, календарь или Control Center.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services.desktop

PanelWindow {
    id: root

    required property ShellScreen targetScreen

    screen: root.targetScreen
    visible: ThemeLauncherState.opened || AppLauncherState.opened
        || CalendarLauncherState.opened || ControlCenterState.opened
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
        onClicked: {
            ThemeLauncherState.close();
            AppLauncherState.close();
            CalendarLauncherState.close();
            ControlCenterState.close();
        }
    }
}
