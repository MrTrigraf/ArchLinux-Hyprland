// Переключатель-пилюля для игрового режима.
// Пока только внешний вид: состояние задаётся свойством on, нажатия нет.
import QtQuick
import qs.theme

Item {
    id: root

    property real factor: 1
    property bool on: false

    implicitWidth: Math.round(20 * root.factor)
    implicitHeight: Math.round(10 * root.factor)

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.on ? Theme.accent : "transparent"
        border.width: Math.round(root.factor)
        border.color: root.on ? Theme.accent : Theme.selectionForeground
    }

    Rectangle {
        width: Math.round(6 * root.factor)
        height: width
        radius: width / 2
        color: root.on ? Theme.background : Theme.selectionForeground
        anchors.verticalCenter: parent.verticalCenter
        x: root.on
            ? parent.width - width - Math.round(2 * root.factor)
            : Math.round(2 * root.factor)

        Behavior on x {
            NumberAnimation { duration: Style.animation(120) }
        }
    }
}
