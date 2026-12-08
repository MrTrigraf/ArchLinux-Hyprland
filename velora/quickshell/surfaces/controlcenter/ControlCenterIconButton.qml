// Маленькая кнопка со значком для строки заголовка блока.
// Подложка проявляется при наведении; значок при этом меняет цвет.
// Круглая форма не используется: скругление совпадает с остальными
// кнопками интерфейса.
import QtQuick
import qs.theme

Item {
    id: root

    property real factor: 1
    property string glyph: ""
    property int iconSize: 14

    // Размер кнопки, а не значка: область нажатия всегда не меньше этого
    property int buttonSize: 16

    // Постоянное включённое состояние: подложка акцентная
    property bool checked: false

    signal clicked()

    implicitWidth: Math.round(root.buttonSize * root.factor)
    implicitHeight: implicitWidth

    Rectangle {
        anchors.fill: parent
        radius: 5
        color: root.checked
            ? Theme.accent
            : (pointer.pressed
                ? Qt.darker(Theme.accent, 1.15)
                : (pointer.containsMouse ? Theme.accent : "transparent"))
        scale: pointer.pressed ? 0.94 : 1

        Behavior on color {
            ColorAnimation { duration: Style.animation(110) }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Style.animation(90)
                easing.type: Easing.OutCubic
            }
        }
    }

    Text {
        anchors.centerIn: parent
        text: root.glyph
        color: root.checked || pointer.containsMouse || pointer.pressed
            ? Theme.background : Theme.selectionForeground
        font.family: Style.iconFamily
        font.pixelSize: Math.round(root.iconSize * root.factor)
        font.variableAxes: ({
            "FILL": 0,
            "wght": 400,
            "GRAD": 0,
            "opsz": 24
        })

        Behavior on color {
            ColorAnimation { duration: Style.animation(110) }
        }
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
