// Круглая кнопка Control Center: питание, блокировка, перезагрузка, сон.
// Пока только внешний вид: сигнал clicked есть, действий нет.
import QtQuick
import qs.theme

Item {
    id: root

    property real factor: 1
    property string glyph: ""
    property int iconSize: 12

    // Кнопка принимает мышь. Выключенная кнопка не ловит наведение
    // и нажатие, даже если лежит поверх других.
    property bool interactive: true

    // Включённое состояние: кнопка залита акцентом
    property bool checked: false

    signal clicked()

    implicitWidth: Math.round(20 * root.factor)
    implicitHeight: implicitWidth

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: (hover.hovered || root.checked)
            ? Theme.accent : Theme.selectionBackground

        Behavior on color {
            ColorAnimation { duration: Style.animation(120) }
        }
    }

    Text {
        anchors.centerIn: parent
        text: root.glyph
        color: (hover.hovered || root.checked)
            ? Theme.background : Theme.foreground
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

        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
