// Содержимое попапа Display: карточки мониторов, масштаб, разрешение.
// Оформление окна — снаружи, в ControlCenterPopup.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import qs.services.system
import qs.theme

Item {
    id: root

    property real factor: 1

    readonly property int cardGap: Math.round(config.displayCardGap * root.factor)
    readonly property int cardHeight: Math.round(config.displayCardHeight * root.factor)
    readonly property var monitors: Hyprland.monitors.values

    ControlCenterConfig {
        id: config
    }

    // Главный монитор: сохранённый, иначе текущий в фокусе
    function ensureMain() {
        const list = root.monitors;
        if (list.length === 0)
            return;
        if (MainMonitor.name !== "") {
            for (let i = 0; i < list.length; i++) {
                if (list[i].name === MainMonitor.name)
                    return;
            }
        }
        let pick = list[0].name;
        for (let i = 0; i < list.length; i++) {
            if (list[i].focused) {
                pick = list[i].name;
                break;
            }
        }
        MainMonitor.setMonitor(pick);
    }

    Component.onCompleted: root.ensureMain()

    Timer {
        interval: 300
        running: true
        repeat: false
        onTriggered: root.ensureMain()
    }

    Column {
        id: column

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.cardGap

        Repeater {
            model: root.monitors

            Rectangle {
                id: card
                required property var modelData

                readonly property var ipc: card.modelData.lastIpcObject
                readonly property int refresh: card.ipc && card.ipc.refreshRate
                    ? Math.round(card.ipc.refreshRate) : 0
                readonly property bool isMain: MainMonitor.name === card.modelData.name

                readonly property string scaleText: {
                    const value = card.modelData.scale;
                    const rounded = Math.round(value * 100) / 100;
                    const text = rounded === Math.floor(rounded)
                        ? rounded.toFixed(1)
                        : rounded.toString();
                    return text + "x";
                }

                readonly property string metaText: card.modelData.width + "x"
                    + card.modelData.height + " · "
                    + (card.refresh > 0 ? card.refresh + " Hz" : "—")
                    + " · " + card.scaleText

                width: column.width
                height: root.cardHeight
                radius: Math.round(config.displayCardRadius * root.factor)
                color: Theme.selectionBackground

                // Клики внутри карточки не закрывают попап
                MouseArea {
                    anchors.fill: parent
                    onClicked: {}
                }

                Rectangle {
                    id: badge

                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.leftMargin: Math.round(config.displayCardPadding * root.factor)
                    anchors.topMargin: Math.round(config.displayCardPadding * root.factor)
                    width: Math.round(config.displayBadgeSize * root.factor)
                    height: width
                    radius: width / 2
                    color: Theme.background

                    Text {
                        anchors.centerIn: parent
                        text: "monitor"
                        color: Theme.foreground
                        font.family: Style.iconFamily
                        font.pixelSize: Math.round(config.displayIconSize * root.factor)
                        font.variableAxes: ({
                            "FILL": 0,
                            "wght": 400,
                            "GRAD": 0,
                            "opsz": 24
                        })
                    }
                }

                Text {
                    id: monitorName

                    anchors.left: badge.right
                    anchors.leftMargin: Math.round(config.displayCardPadding * root.factor)
                    anchors.right: mainButton.left
                    anchors.rightMargin: Math.round(config.displayCardPadding * root.factor)
                    anchors.top: parent.top
                    anchors.topMargin: Math.round(config.displayCardPadding * root.factor)
                    text: card.modelData.name
                    color: Theme.foreground
                    elide: Text.ElideRight
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.displayNameFontSize * root.factor)
                }

                Text {
                    anchors.left: monitorName.left
                    anchors.right: monitorName.right
                    anchors.top: monitorName.bottom
                    anchors.topMargin: Math.round(1 * root.factor)
                    text: card.metaText
                    color: Theme.selectionForeground
                    elide: Text.ElideRight
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.displayMetaFontSize * root.factor)
                }

                // Кнопка главного монитора
                Rectangle {
                    id: mainButton

                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.rightMargin: Math.round(config.displayCardPadding * root.factor)
                    anchors.topMargin: Math.round(config.displayCardPadding * root.factor)
                    width: Math.round(config.displayMainButtonSize * root.factor)
                    height: width
                    radius: Math.round(5 * root.factor)
                    color: card.isMain ? Theme.accent : Theme.background
                    border.width: card.isMain ? 0 : Math.round(root.factor)
                    border.color: Theme.selectionForeground

                    Text {
                        anchors.centerIn: parent
                        text: "desktop_windows"
                        color: card.isMain ? Theme.background : Theme.selectionForeground
                        font.family: Style.iconFamily
                        font.pixelSize: Math.round(11 * root.factor)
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
                        onClicked: MainMonitor.setMonitor(card.modelData.name)
                    }
                }

                // Масштаб: значения из Config.scaleValues
                Row {
                    id: scaleRow

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Math.round(config.displayCardPadding * root.factor)
                    anchors.rightMargin: Math.round(config.displayCardPadding * root.factor)
                    anchors.top: badge.bottom
                    anchors.topMargin: Math.round(config.displayRowGap * root.factor)
                    spacing: Math.round(config.displayScaleGap * root.factor)

                    Repeater {
                        model: Config.scaleValues

                        Rectangle {
                            required property var modelData

                            readonly property bool current:
                                Math.abs(card.modelData.scale - modelData) < 0.01

                            width: Math.max(0, Math.round(
                                (scaleRow.width - scaleRow.spacing * (Config.scaleValues.length - 1))
                                / Config.scaleValues.length))
                            height: Math.round(config.displayScaleHeight * root.factor)
                            radius: Math.round(4 * root.factor)
                            color: current ? Theme.accent : Theme.background
                            border.width: current ? 0 : Math.round(root.factor)
                            border.color: Theme.selectionForeground

                            Text {
                                anchors.centerIn: parent
                                text: modelData.toFixed(2).replace(/0$/, "") + "x"
                                color: current ? Theme.background : Theme.selectionForeground
                                font.family: Style.fontFamily
                                font.pixelSize: Math.round(config.displayScaleFontSize * root.factor)
                            }
                        }
                    }
                }

                // Разрешение и частота
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(config.displayCardPadding * root.factor)
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Math.round(config.displayCardPadding * root.factor)
                    text: "Resolution"
                    color: Theme.selectionForeground
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.displayLabelFontSize * root.factor)
                }

                Text {
                    anchors.right: resolutionArrow.left
                    anchors.rightMargin: Math.round(4 * root.factor)
                    anchors.verticalCenter: resolutionArrow.verticalCenter
                    text: card.modelData.width + "x" + card.modelData.height
                        + (card.refresh > 0 ? " @ " + card.refresh + " Hz" : "")
                    color: Theme.selectionForeground
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.displayLabelFontSize * root.factor)
                }

                Text {
                    id: resolutionArrow

                    anchors.right: parent.right
                    anchors.rightMargin: Math.round(config.displayCardPadding * root.factor)
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Math.round(config.displayCardPadding * root.factor)
                    text: "chevron_right"
                    color: Theme.selectionForeground
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(config.displayIconSize * root.factor)
                    font.variableAxes: ({
                        "FILL": 0,
                        "wght": 400,
                        "GRAD": 0,
                        "opsz": 24
                    })
                }
            }
        }
    }
}
