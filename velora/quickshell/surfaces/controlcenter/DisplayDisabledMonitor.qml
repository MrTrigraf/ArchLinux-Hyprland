// Строка отключённого монитора в попапе Display.
// Кнопка справа возвращает монитор в работу.
import QtQuick
import qs.config
import qs.theme

Rectangle {
    id: root

    required property string name
    property real factor: 1

    signal enableRequested()

    ControlCenterConfig {
        id: config
    }

    height: Math.round(28 * root.factor)
    radius: 5
    color: Theme.selectionBackground

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Math.round(config.displayCardPadding * root.factor)
        anchors.right: enableButton.left
        anchors.rightMargin: Math.round(config.displayCardPadding * root.factor)
        anchors.verticalCenter: parent.verticalCenter
        text: root.name
        color: Theme.selectionForeground
        elide: Text.ElideRight
        font.family: Style.fontFamily
        font.pixelSize: Math.round(config.displayNameFontSize * root.factor)
    }

    Rectangle {
        id: enableButton

        anchors.right: parent.right
        anchors.rightMargin: Math.round(config.displayCardPadding * root.factor)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(config.displayMainButtonSize * root.factor)
        height: width
        radius: 5
        color: Theme.accent

        Text {
            anchors.centerIn: parent
            text: "power_settings_new"
            color: Theme.background
            font.family: Style.iconFamily
            font.pixelSize: Math.round(config.displayMainButtonIconSize * root.factor)
            font.variableAxes: ({
                "FILL": 0,
                "wght": 400,
                "GRAD": 0,
                "opsz": 24
            })
        }

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.enableRequested()
        }
    }
}
