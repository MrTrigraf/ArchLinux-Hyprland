// Содержимое попапа Power: состояние батареи, профиль энергопотребления
// и яркость экрана. Профиль и яркость показываются только при наличии
// соответствующих инструментов в системе.
import QtQuick
import qs.services.system
import qs.theme

Item {
    id: root

    property real factor: 1

    // Показывается ли попап Power: каждое открытие обновляет данные
    property bool active: false

    ControlCenterConfig {
        id: config
    }

    readonly property int gap: Math.round(config.powerSectionGap * root.factor)
    readonly property int labelHeight: Math.round(config.powerLabelHeight * root.factor)
    readonly property int profileHeight:
        Math.round(config.powerProfileHeight * root.factor)
    readonly property int profileGap:
        Math.round(config.powerProfileGap * root.factor)

    // Обновить данные при открытии попапа. Visible не подходит:
    // после закрытия попапа он остаётся true, пока открыт последний раздел.
    onActiveChanged: {
        if (root.active)
            PowerStatus.refresh();
    }

    // Время в секундах в вид «2 ч 14 мин»
    function formatDuration(seconds) {
        if (!seconds || seconds <= 0)
            return "";
        const total = Math.round(seconds / 60);
        const hours = Math.floor(total / 60);
        const minutes = total % 60;
        if (hours <= 0)
            return minutes + " мин";
        return hours + " ч " + minutes + " мин";
    }

    readonly property string batterySubtitle: {
        if (!BatteryStatus.available)
            return "";
        if (BatteryStatus.charging) {
            const left = root.formatDuration(BatteryStatus.timeToFull);
            return left !== "" ? "Зарядка · " + left : "Зарядка";
        }
        const left = root.formatDuration(BatteryStatus.timeToEmpty);
        return left !== "" ? "Осталось · " + left : "От батареи";
    }

    Column {
        anchors.fill: parent
        spacing: root.gap

        // ==== Состояние батареи ====
        Rectangle {
            visible: BatteryStatus.available
            width: parent.width
            height: Math.round(config.powerTopHeight * root.factor)
            radius: 5
            color: Theme.selectionBackground

            Row {
                anchors.left: parent.left
                anchors.leftMargin: Math.round(10 * root.factor)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.round(10 * root.factor)

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: BatteryStatus.glyph
                    rotation: 90
                    color: Theme.accent
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(config.powerTopIconSize * root.factor)
                    font.variableAxes: ({
                        "FILL": 0,
                        "wght": 400,
                        "GRAD": 0,
                        "opsz": 24
                    })
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(1 * root.factor)

                    Text {
                        text: BatteryStatus.percentage + "%"
                        color: Theme.foreground
                        font.family: Style.fontFamily
                        font.pixelSize:
                            Math.round(config.powerPercentFontSize * root.factor)
                    }

                    Text {
                        text: root.batterySubtitle
                        color: Theme.selectionForeground
                        font.family: Style.fontFamily
                        font.pixelSize:
                            Math.round(config.powerSubtitleFontSize * root.factor)
                    }
                }
            }
        }

        // ==== Профиль энергопотребления ====
        Column {
            visible: PowerStatus.profileAvailable
            width: parent.width
            spacing: Math.round(4 * root.factor)

            Text {
                height: root.labelHeight
                text: "Power profile"
                color: Theme.selectionForeground
                verticalAlignment: Text.AlignVCenter
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.powerLabelFontSize * root.factor)
            }

            Row {
                width: parent.width
                height: root.profileHeight
                spacing: root.profileGap

                Repeater {
                    model: PowerStatus.profiles

                    Rectangle {
                        id: profileButton

                        required property var modelData

                        readonly property bool current:
                            PowerStatus.profile === modelData.id

                        width: (parent.width - root.profileGap * 2) / 3
                        height: root.profileHeight
                        radius: config.powerProfileRadius
                        color: profileButton.current
                            ? Theme.accent
                            : (profileHover.hovered
                                ? Qt.lighter(Theme.selectionBackground, 1.25)
                                : Theme.selectionBackground)

                        Behavior on color {
                            ColorAnimation { duration: Style.animation(120) }
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: Math.round(2 * root.factor)

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: profileButton.modelData.glyph
                                color: profileButton.current
                                    ? Theme.background : Theme.foreground
                                font.family: Style.iconFamily
                                font.pixelSize: Math.round(
                                    config.powerProfileIconSize * root.factor)
                                font.variableAxes: ({
                                    "FILL": 0,
                                    "wght": 400,
                                    "GRAD": 0,
                                    "opsz": 24
                                })
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: profileButton.modelData.label
                                color: profileButton.current
                                    ? Theme.background : Theme.selectionForeground
                                font.family: Style.fontFamily
                                font.pixelSize: Math.round(
                                    config.powerProfileFontSize * root.factor)
                            }
                        }

                        HoverHandler {
                            id: profileHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: PowerStatus.setProfile(
                                profileButton.modelData.id)
                        }
                    }
                }
            }
        }

        // ==== Яркость экрана ====
        Column {
            visible: PowerStatus.brightnessAvailable
            width: parent.width
            spacing: Math.round(4 * root.factor)

            Text {
                height: root.labelHeight
                text: "Brightness"
                color: Theme.selectionForeground
                verticalAlignment: Text.AlignVCenter
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.powerLabelFontSize * root.factor)
            }

            Row {
                width: parent.width
                height: Math.round(config.powerSliderHeight * root.factor)
                spacing: Math.round(6 * root.factor)

                Text {
                    id: brightnessIcon

                    anchors.verticalCenter: parent.verticalCenter
                    text: PowerStatus.brightness < 0.34
                        ? "brightness_low"
                        : (PowerStatus.brightness < 0.67
                            ? "brightness_medium" : "brightness_high")
                    color: Theme.accent
                    font.family: Style.iconFamily
                    font.pixelSize:
                        Math.round(config.powerSliderIconSize * root.factor)
                    font.variableAxes: ({
                        "FILL": 0,
                        "wght": 400,
                        "GRAD": 0,
                        "opsz": 24
                    })
                }

                ControlCenterSlider {
                    id: brightnessSlider

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - brightnessIcon.width
                        - brightnessValue.width - parent.spacing * 2
                    height: parent.height
                    factor: root.factor
                    value: PowerStatus.brightness
                    trackHeight: config.sliderTrackHeight
                    knobSize: config.sliderKnobSize
                    onMoved: (value) => PowerStatus.setBrightness(value)
                }

                Text {
                    id: brightnessValue

                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(config.powerValueWidth * root.factor)
                    text: Math.round(PowerStatus.brightness * 100) + "%"
                    color: Theme.foreground
                    horizontalAlignment: Text.AlignRight
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.powerValueFontSize * root.factor)
                }
            }
        }

        // ==== Источник питания и здоровье батареи ====
        Rectangle {
            id: powerInfo

            visible: BatteryStatus.available
            width: parent.width
            height: infoColumn.implicitHeight
                + Math.round(2 * config.blockPadding * root.factor)
            radius: config.powerProfileRadius
            color: Theme.selectionBackground

            Column {
                id: infoColumn

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Math.round(config.blockPadding * root.factor)
                spacing: Math.round(4 * root.factor)

                Row {
                    width: parent.width

                    Text {
                        width: parent.width - sourceValue.width
                        text: "Source"
                        color: Theme.selectionForeground
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(
                            config.powerLabelFontSize * root.factor)
                    }

                    Text {
                        id: sourceValue

                        text: BatteryStatus.onBattery ? "Battery" : "AC"
                        color: Theme.foreground
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(
                            config.powerLabelFontSize * root.factor)
                    }
                }

                Row {
                    visible: BatteryStatus.healthSupported
                    width: parent.width

                    Text {
                        width: parent.width - healthValue.width
                        text: "Health"
                        color: Theme.selectionForeground
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(
                            config.powerLabelFontSize * root.factor)
                    }

                    Text {
                        id: healthValue

                        text: BatteryStatus.health + "%"
                        color: Theme.foreground
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(
                            config.powerLabelFontSize * root.factor)
                    }
                }
            }
        }
    }
}
