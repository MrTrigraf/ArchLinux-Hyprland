// Кнопка со значком Material Symbols.
// Глиф задаётся снаружи, чтобы менять значок без правки виджета.
import QtQuick
import qs.theme

Item {
    id: root

    // Множитель размера экрана
    property real factor: 1

    // Имя глифа Material Symbols, например "settings"
    property string glyph: ""

    // Размер значка в design-пикселях при 96 PPI
    property int iconSize: 16

    // Заливка глифа
    property bool filled: false

    signal clicked()

    implicitWidth: Math.round(iconSize * factor)
    implicitHeight: Math.round(iconSize * factor)

    Text {
        anchors.centerIn: parent
        text: root.glyph
        font.family: Style.iconFamily
        font.pixelSize: Math.round(root.iconSize * root.factor)
        font.variableAxes: ({
            "FILL": root.filled ? 1 : 0,
            "wght": 400,
            "GRAD": 0,
            "opsz": 24
        })
        color: hover.hovered ? Theme.accent : Theme.foreground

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
