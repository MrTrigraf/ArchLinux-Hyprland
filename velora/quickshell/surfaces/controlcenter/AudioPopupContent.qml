// Содержимое попапа Audio по образцу Wi-Fi и Bluetooth:
// верхняя карточка состояния, секции с подписями, строки без карточек.
import QtQuick
import Quickshell
import qs.services.system
import qs.theme

Item {
    id: root

    property real factor: 1

    // Показывается ли попап: при закрытии сворачиваем списки устройств
    property bool active: false

    property bool outputExpanded: false
    property bool inputExpanded: false

    onActiveChanged: {
        if (!root.active) {
            root.outputExpanded = false;
            root.inputExpanded = false;
        }
    }

    readonly property int gap: Math.round(config.audioGap * root.factor)
    readonly property int outputHeight: Math.round((root.outputExpanded
        ? config.audioSectionExpandedHeight : config.audioSectionHeight) * root.factor)
    readonly property int inputHeight: Math.round((root.inputExpanded
        ? config.audioSectionExpandedHeight : config.audioSectionHeight) * root.factor)
    readonly property int deviceRowHeight:
        Math.round(config.audioDeviceRowHeight * root.factor)
    readonly property int appRowHeight: Math.round(config.audioAppRowHeight * root.factor)
    readonly property int iconSize: Math.round(config.audioIconSize * root.factor)

    ControlCenterConfig {
        id: config
    }

    function nodeName(node) {
        if (!node)
            return "";
        return node.description || node.name || "";
    }

    readonly property string outputTitle: AudioStatus.sink
        ? root.nodeName(AudioStatus.sink) : "Нет устройства вывода"

    readonly property string outputSubtitle: {
        if (!AudioStatus.sink)
            return "Устройство не найдено";
        if (AudioStatus.muted)
            return "Выключено";
        return "Громкость · " + Math.round(AudioStatus.volume * 100) + "%";
    }

    // ==== Текущее устройство вывода ====
    Rectangle {
        id: topBlock

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(config.audioTopHeight * root.factor)
        radius: Math.round(10 * root.factor)
        color: Theme.selectionBackground

        Text {
            id: topIcon

            anchors.left: parent.left
            anchors.leftMargin: Math.round(10 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            text: AudioStatus.muted ? "volume_off" : "volume_up"
            color: AudioStatus.muted ? Theme.selectionForeground : Theme.accent
            font.family: Style.iconFamily
            font.pixelSize: Math.round(config.audioTopIconSize * root.factor)
            font.variableAxes: ({
                "FILL": 0,
                "wght": 400,
                "GRAD": 0,
                "opsz": 24
            })
        }

        Column {
            anchors.left: topIcon.right
            anchors.leftMargin: Math.round(8 * root.factor)
            anchors.right: topMute.left
            anchors.rightMargin: Math.round(8 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(1 * root.factor)

            Text {
                width: parent.width
                text: root.outputTitle
                color: Theme.foreground
                elide: Text.ElideRight
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.audioTopTitleFontSize * root.factor)
            }

            Text {
                width: parent.width
                text: root.outputSubtitle
                color: Theme.selectionForeground
                elide: Text.ElideRight
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.audioTopSubtitleFontSize * root.factor)
            }
        }

        ControlCenterIconButton {
            id: topMute

            anchors.right: parent.right
            anchors.rightMargin: Math.round(10 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            factor: root.factor
            glyph: AudioStatus.muted ? "volume_off" : "volume_up"
            iconSize: config.audioTopIconSize
            onClicked: AudioStatus.toggleMute()
        }
    }

    // ==== Output ====
    Item {
        id: outputSection

        anchors.top: topBlock.bottom
        anchors.topMargin: root.gap
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.outputHeight

        Item {
            id: outputHeader

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(config.audioHeaderHeight * root.factor)

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Output"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.audioTitleFontSize * root.factor)
            }

            ControlCenterIconButton {
                id: outputMute

                anchors.right: outputChevron.left
                anchors.rightMargin: Math.round(8 * root.factor)
                anchors.verticalCenter: parent.verticalCenter
                factor: root.factor
                glyph: AudioStatus.muted ? "volume_off" : "volume_up"
                iconSize: config.audioIconSize
                onClicked: AudioStatus.toggleMute()
            }

            ControlCenterIconButton {
                id: outputChevron

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                factor: root.factor
                glyph: root.outputExpanded ? "expand_less" : "expand_more"
                iconSize: config.audioIconSize
                onClicked: root.outputExpanded = !root.outputExpanded
            }
        }

        ControlCenterSlider {
            id: outputSlider

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: outputHeader.bottom
            anchors.topMargin: Math.round(config.audioSectionGap * root.factor)
            height: Math.round(config.audioSliderHeight * root.factor)
            factor: root.factor
            value: AudioStatus.volume
            trackHeight: 8
            knobSize: 12
            onMoved: (value) => AudioStatus.setVolume(value)
        }

        ListView {
            id: outputDevices

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: outputSlider.bottom
            anchors.topMargin: Math.round(config.audioSectionGap * root.factor)
            height: root.outputExpanded ? root.deviceRowHeight * 2 : 0
            visible: root.outputExpanded
            clip: true
            interactive: contentHeight > height
            model: AudioStatus.sinks

            delegate: Rectangle {
                id: sinkRow
                required property var modelData

                readonly property bool current:
                    AudioStatus.sink && AudioStatus.sink.id === sinkRow.modelData.id

                width: ListView.view.width
                height: root.deviceRowHeight
                radius: Math.round(4 * root.factor)
                color: sinkHover.hovered
                    ? Qt.lighter(Theme.selectionBackground, 1.15)
                    : "transparent"

                Text {
                    id: sinkIcon

                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(2 * root.factor)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "speaker"
                    color: sinkRow.current ? Theme.accent : Theme.selectionForeground
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(config.audioIconSize * root.factor)
                    font.variableAxes: ({
                        "FILL": 0,
                        "wght": 400,
                        "GRAD": 0,
                        "opsz": 24
                    })
                }

                Text {
                    anchors.left: sinkIcon.right
                    anchors.leftMargin: Math.round(6 * root.factor)
                    anchors.right: sinkCheck.left
                    anchors.rightMargin: Math.round(4 * root.factor)
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.nodeName(sinkRow.modelData)
                    color: sinkRow.current ? Theme.foreground : Theme.selectionForeground
                    elide: Text.ElideRight
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.audioMetaFontSize * root.factor)
                }

                Text {
                    id: sinkCheck

                    anchors.right: parent.right
                    anchors.rightMargin: Math.round(2 * root.factor)
                    anchors.verticalCenter: parent.verticalCenter
                    text: sinkRow.current ? "check" : ""
                    color: Theme.accent
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(config.audioIconSize * root.factor)
                    font.variableAxes: ({
                        "FILL": 0,
                        "wght": 400,
                        "GRAD": 0,
                        "opsz": 24
                    })
                }

                HoverHandler {
                    id: sinkHover
                    cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AudioStatus.setDefaultSink(sinkRow.modelData)
                }
            }
        }
    }

    // ==== Input ====
    Item {
        id: inputSection

        anchors.top: outputSection.bottom
        anchors.topMargin: root.gap
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.inputHeight

        Item {
            id: inputHeader

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(config.audioHeaderHeight * root.factor)

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Input"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.audioTitleFontSize * root.factor)
            }

            ControlCenterIconButton {
                id: inputMute

                anchors.right: inputChevron.left
                anchors.rightMargin: Math.round(8 * root.factor)
                anchors.verticalCenter: parent.verticalCenter
                factor: root.factor
                glyph: AudioStatus.inputMuted ? "mic_off" : "mic"
                iconSize: config.audioIconSize
                onClicked: AudioStatus.toggleInputMute()
            }

            ControlCenterIconButton {
                id: inputChevron

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                factor: root.factor
                glyph: root.inputExpanded ? "expand_less" : "expand_more"
                iconSize: config.audioIconSize
                onClicked: root.inputExpanded = !root.inputExpanded
            }
        }

        ControlCenterSlider {
            id: inputSlider

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: inputHeader.bottom
            anchors.topMargin: Math.round(config.audioSectionGap * root.factor)
            height: Math.round(config.audioSliderHeight * root.factor)
            factor: root.factor
            value: AudioStatus.inputVolume
            trackHeight: 8
            knobSize: 12
            onMoved: (value) => AudioStatus.setInputVolume(value)
        }

        ListView {
            id: inputDevices

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: inputSlider.bottom
            anchors.topMargin: Math.round(config.audioSectionGap * root.factor)
            height: root.inputExpanded ? root.deviceRowHeight * 2 : 0
            visible: root.inputExpanded
            clip: true
            interactive: contentHeight > height
            model: AudioStatus.sources

            delegate: Rectangle {
                id: sourceRow
                required property var modelData

                readonly property bool current:
                    AudioStatus.source && AudioStatus.source.id === sourceRow.modelData.id

                width: ListView.view.width
                height: root.deviceRowHeight
                radius: Math.round(4 * root.factor)
                color: sourceHover.hovered
                    ? Qt.lighter(Theme.selectionBackground, 1.15)
                    : "transparent"

                Text {
                    id: sourceIcon

                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(2 * root.factor)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "mic"
                    color: sourceRow.current ? Theme.accent : Theme.selectionForeground
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(config.audioIconSize * root.factor)
                    font.variableAxes: ({
                        "FILL": 0,
                        "wght": 400,
                        "GRAD": 0,
                        "opsz": 24
                    })
                }

                Text {
                    anchors.left: sourceIcon.right
                    anchors.leftMargin: Math.round(6 * root.factor)
                    anchors.right: sourceCheck.left
                    anchors.rightMargin: Math.round(4 * root.factor)
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.nodeName(sourceRow.modelData)
                    color: sourceRow.current ? Theme.foreground : Theme.selectionForeground
                    elide: Text.ElideRight
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.audioMetaFontSize * root.factor)
                }

                Text {
                    id: sourceCheck

                    anchors.right: parent.right
                    anchors.rightMargin: Math.round(2 * root.factor)
                    anchors.verticalCenter: parent.verticalCenter
                    text: sourceRow.current ? "check" : ""
                    color: Theme.accent
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(config.audioIconSize * root.factor)
                    font.variableAxes: ({
                        "FILL": 0,
                        "wght": 400,
                        "GRAD": 0,
                        "opsz": 24
                    })
                }

                HoverHandler {
                    id: sourceHover
                    cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AudioStatus.setDefaultSource(sourceRow.modelData)
                }
            }
        }
    }

    // ==== Apps ====
    Item {
        id: appsSection

        anchors.top: inputSection.bottom
        anchors.topMargin: root.gap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        Text {
            id: appsHeader

            anchors.left: parent.left
            anchors.top: parent.top
            text: "Apps"
            color: Theme.selectionForeground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.audioTitleFontSize * root.factor)
        }

        Text {
            anchors.centerIn: parent
            visible: AudioStatus.appGroups.length === 0
            text: "Нет активных приложений"
            color: Theme.selectionForeground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.audioMetaFontSize * root.factor)
        }

        ListView {
            id: appsList

            anchors.top: appsHeader.bottom
            anchors.topMargin: Math.round(config.audioSectionGap * root.factor)
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            visible: AudioStatus.appGroups.length > 0
            clip: true
            interactive: contentHeight > height
            model: AudioStatus.appGroups

            delegate: Item {
                id: appRow
                required property var modelData

                readonly property bool groupMuted:
                    AudioStatus.groupMuted(appRow.modelData.nodes)

                width: ListView.view.width
                height: root.appRowHeight

                Text {
                    id: appIcon

                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(2 * root.factor)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "apps"
                    color: appRow.groupMuted
                        ? Theme.selectionForeground : Theme.accent
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(config.audioIconSize * root.factor)
                    font.variableAxes: ({
                        "FILL": 0,
                        "wght": 400,
                        "GRAD": 0,
                        "opsz": 24
                    })
                }

                Text {
                    id: appName

                    anchors.left: appIcon.right
                    anchors.leftMargin: Math.round(6 * root.factor)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(80 * root.factor)
                    text: appRow.modelData.name
                    color: Theme.foreground
                    elide: Text.ElideRight
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.audioMetaFontSize * root.factor)
                }

                ControlCenterIconButton {
                    id: appMute

                    anchors.right: parent.right
                    anchors.rightMargin: Math.round(2 * root.factor)
                    anchors.verticalCenter: parent.verticalCenter
                    factor: root.factor
                    glyph: appRow.groupMuted ? "volume_off" : "volume_up"
                    iconSize: config.audioIconSize
                    onClicked: AudioStatus.toggleGroupMute(appRow.modelData.nodes)
                }

                ControlCenterSlider {
                    anchors.left: appName.right
                    anchors.leftMargin: Math.round(6 * root.factor)
                    anchors.right: appMute.left
                    anchors.rightMargin: Math.round(6 * root.factor)
                    anchors.verticalCenter: parent.verticalCenter
                    height: Math.round(14 * root.factor)
                    factor: root.factor
                    value: AudioStatus.groupVolume(appRow.modelData.nodes)
                    trackHeight: 5
                    knobSize: 8
                    onMoved: (value) =>
                        AudioStatus.setGroupVolume(appRow.modelData.nodes, value)
                }
            }
        }
    }
}
