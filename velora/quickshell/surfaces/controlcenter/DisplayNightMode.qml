// Блок ночного режима в попапе Display.
// Последний блок списка: переключатель, ползунок температуры
// и значение в кельвинах.
import QtQuick
import qs.services.system
import qs.theme

Rectangle {
    id: root

    property real factor: 1

    ControlCenterConfig {
        id: config
    }

    readonly property int padding: Math.round(
        config.displayCardPadding * root.factor)
    readonly property int titleHeight: Math.round(
        config.displayNightTitleHeight * root.factor)
    readonly property int rowHeight: Math.round(
        config.displayNightRowHeight * root.factor)
    readonly property int rowGap: Math.round(
        config.displayNightGap * root.factor)

    implicitHeight: root.padding * 2 + root.titleHeight
        + root.rowGap + root.rowHeight
    radius: 5
    color: Theme.selectionBackground

    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: root.padding
        anchors.topMargin: root.padding
        height: root.titleHeight
        text: "Night mode"
        color: Theme.foreground
        verticalAlignment: Text.AlignVCenter
        font.family: Style.fontFamily
        font.pixelSize: Math.round(
            config.displayNightTitleFontSize * root.factor)
    }

    Row {
        id: contentRow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        anchors.top: parent.top
        anchors.topMargin: root.padding + root.titleHeight + root.rowGap
        height: root.rowHeight
        spacing: Math.round(6 * root.factor)
        opacity: NightMode.available ? 1 : 0.45

        Item {
            id: toggleArea

            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(config.displayNightToggleWidth * root.factor)
            height: Math.round(config.displayNightToggleHeight * root.factor)

            ControlCenterToggle {
                anchors.fill: parent
                factor: root.factor
                on: NightMode.enabled
            }

            MouseArea {
                anchors.fill: parent
                enabled: NightMode.available
                cursorShape: NightMode.available
                    ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: NightMode.setEnabled(!NightMode.enabled)
            }
        }

        ControlCenterSlider {
            id: temperatureSlider

            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - toggleArea.width
                - temperatureValue.width - parent.spacing * 2)
            height: parent.height
            factor: root.factor
            value: NightMode.fractionForTemperature(NightMode.temperature)
            interactive: NightMode.available
            trackHeight: config.displayNightSliderTrackHeight
            knobSize: config.displayNightSliderKnobSize
            onMoved: (value) => NightMode.setTemperature(
                NightMode.temperatureForFraction(value))
        }

        Text {
            id: temperatureValue

            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(
                config.displayNightValueWidth * root.factor)
            text: NightMode.temperature + " K"
            color: Theme.foreground
            horizontalAlignment: Text.AlignRight
            font.family: Style.fontFamily
            font.pixelSize: Math.round(
                config.displayNightValueFontSize * root.factor)
        }
    }
}
