// Блок ночного режима в попапе Display.
// Справа в заголовке кнопка включения, ниже ползунок температуры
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
        config.displayNightPadding * root.factor)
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
        anchors.right: nightButton.left
        anchors.top: parent.top
        anchors.leftMargin: root.padding
        anchors.rightMargin: Math.round(4 * root.factor)
        anchors.topMargin: root.padding
        height: root.titleHeight
        text: "Night mode"
        color: Theme.foreground
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        font.family: Style.fontFamily
        font.pixelSize: Math.round(
            config.displayNightTitleFontSize * root.factor)
    }

    // Кнопка ночного режима: акцентная подложка, пока режим включён
    ControlCenterIconButton {
        id: nightButton

        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: root.padding
        anchors.rightMargin: root.padding
        factor: root.factor
        glyph: "bedtime"
        iconSize: config.displayNightButtonIconSize
        buttonSize: config.displayNightButtonSize
        checked: NightMode.enabled
        enabled: NightMode.available
        opacity: NightMode.available ? 1 : 0.45
        onClicked: NightMode.setEnabled(!NightMode.enabled)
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

        ControlCenterSlider {
            id: temperatureSlider

            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - temperatureValue.width
                - parent.spacing)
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
