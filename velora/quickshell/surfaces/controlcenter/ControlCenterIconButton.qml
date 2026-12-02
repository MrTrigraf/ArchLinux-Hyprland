// Маленькая кнопка со значком для строки заголовка блока.
// Пока только внешний вид: сигнал clicked есть, действий нет.
import QtQuick
import qs.theme

Item {
    id: root

    property real factor: 1
    property string glyph: ""
    property int iconSize: 14

    signal clicked()

    implicitWidth: Math.round(root.iconSize * root.factor)
    implicitHeight: implicitWidth

    Text {
        anchors.centerIn: parent
        text: root.glyph
        color: hover.hovered ? Theme.accent : Theme.selectionForeground
        font.family: Style.iconFamily
        font.pixelSize: Math.round(root.iconSize * root.factor)
        font.variableAxes: ({
            "FILL": 0,
            "wght": 400,
            "GRAD": 0,
            "opsz": 24
        })

        Behavior on color {
            ColorAnimation { duration: Style.animation(120) }
        }
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
