// Поисковая строка: значок, подсказка Search, ввод текста.
// Ввод собран на Keys, без TextInput: это убирает предупреждения
// Qt Wayland text-input при скрытии слоя.
import QtQuick
import qs.theme

Rectangle {
    id: root

    property real factor: 1
    property int iconSize: 18
    property int fontSize: 15
    property int cornerRadius: 8
    property string placeholder: "Search"

    readonly property alias input: field

    color: "transparent"
    radius: Math.round(root.cornerRadius * factor)

    Text {
        id: icon
        anchors.left: parent.left
        anchors.leftMargin: Math.round(12 * root.factor)
        anchors.verticalCenter: parent.verticalCenter
        text: "search"
        color: Theme.selectionForeground
        font.family: Style.iconFamily
        font.pixelSize: Math.round(root.iconSize * root.factor)
        font.variableAxes: ({ "FILL": 0, "wght": 400, "GRAD": 0, "opsz": 24 })
    }

    FocusScope {
        id: field
        anchors.left: icon.right
        anchors.leftMargin: Math.round(10 * root.factor)
        anchors.right: parent.right
        anchors.rightMargin: Math.round(12 * root.factor)
        anchors.verticalCenter: parent.verticalCenter
        height: Math.round(root.fontSize * root.factor * 1.6)

        property string text: ""

        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Backspace) {
                if (field.text.length > 0)
                    field.text = field.text.slice(0, -1);
                event.accepted = true;
                return;
            }
            if (event.text && event.text.length > 0) {
                const code = event.text.charCodeAt(0);
                if (code >= 32 && code !== 127) {
                    field.text += event.text;
                    event.accepted = true;
                }
            }
        }

        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            text: field.text
            color: Theme.foreground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(root.fontSize * root.factor)
            elide: Text.ElideRight
        }
    }

    Text {
        anchors.left: field.left
        anchors.verticalCenter: parent.verticalCenter
        visible: field.text.length === 0
        text: root.placeholder
        color: Theme.selectionForeground
        font.family: Style.fontFamily
        font.pixelSize: Math.round(root.fontSize * root.factor)
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            if (!field.activeFocus)
                field.forceActiveFocus();
        }
    }
}
