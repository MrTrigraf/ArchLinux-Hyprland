// Workspaces монитора в виде вертикальных пилюль.
// Пустой workspace — тёмный, с окнами — светлый, активный — акцент и крупнее.
import QtQuick
import Quickshell.Hyprland
import qs.theme

Row {
    id: root

    // Множитель размера экрана, передаёт секция
    property real factor: 1

    // Диапазон workspace задаёт бар: главный 1–5, второй 6–10
    property int first: 1
    property int last: 5

    // Размеры в design-пикселях при 96 PPI
    readonly property int pillWidth: 4
    readonly property int pillHeight: 10
    readonly property int activeWidth: 6
    readonly property int activeHeight: 16
    readonly property int gap: 4

    spacing: Math.round(gap * factor)

    Repeater {
        model: root.last - root.first + 1

        Item {
            id: cell
            required property int index

            readonly property int wsId: root.first + index

            readonly property var ws: {
                const list = Hyprland.workspaces.values;
                for (let i = 0; i < list.length; i++) {
                    if (list[i].id === wsId)
                        return list[i];
                }
                return null;
            }

            readonly property bool occupied: ws ? ws.toplevels.values.length > 0 : false
            readonly property bool active: ws ? ws.active : false

            implicitWidth: Math.round((active ? root.activeWidth : root.pillWidth) * root.factor)
            implicitHeight: Math.round(root.activeHeight * root.factor)

            Rectangle {
                anchors.centerIn: parent
                width: cell.implicitWidth
                height: Math.round((cell.active ? root.activeHeight : root.pillHeight) * root.factor)
                radius: width / 2
                color: cell.active
                    ? Theme.accent
                    : (cell.occupied ? Theme.selectionForeground : Theme.background)
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (cell.ws)
                        cell.ws.activate();
                }
            }
        }
    }
}
