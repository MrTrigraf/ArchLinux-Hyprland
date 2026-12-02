// Содержимое попапа Bluetooth: текущее устройство, список, настройки.
// Оформление окна — в ControlCenterPopup.
import QtQuick
import Quickshell
import qs.services.desktop
import qs.services.system
import qs.theme

Item {
    id: root

    property real factor: 1

    readonly property int gap: Math.round(config.bluetoothGap * root.factor)
    readonly property int rowHeight: Math.round(config.bluetoothRowHeight * root.factor)
    readonly property int rowRadius: Math.round(config.bluetoothRowRadius * root.factor)

    ControlCenterConfig {
        id: config
    }

    readonly property string topGlyph: {
        if (!BluetoothStatus.available)
            return "bluetooth_disabled";
        if (!BluetoothStatus.enabled)
            return "bluetooth_disabled";
        if (BluetoothStatus.connectedDevice)
            return BluetoothStatus.deviceGlyph(BluetoothStatus.connectedDevice);
        return "bluetooth";
    }

    readonly property string topTitle: BluetoothStatus.connectedDevice
        ? (BluetoothStatus.connectedDevice.deviceName
            || BluetoothStatus.connectedDevice.name || "Устройство")
        : "Bluetooth"

    readonly property string topSubtitle: {
        if (!BluetoothStatus.available)
            return "Недоступен";
        if (BluetoothStatus.blocked)
            return "Заблокирован rfkill";
        if (!BluetoothStatus.enabled)
            return "Bluetooth выключен";
        if (BluetoothStatus.connectedDevice)
            return "Подключено";
        return "Нет подключений";
    }

    function openSettings() {
        ControlCenterState.close();
        BluetoothStatus.openSettings();
    }

    // ==== Текущее устройство ====
    Rectangle {
        id: topBlock

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(config.bluetoothTopHeight * root.factor)
        radius: Math.round(10 * root.factor)
        color: Theme.selectionBackground

        Text {
            id: topIcon

            anchors.left: parent.left
            anchors.leftMargin: Math.round(10 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            text: root.topGlyph
            color: BluetoothStatus.enabled ? Theme.accent : Theme.selectionForeground
            font.family: Style.iconFamily
            font.pixelSize: Math.round(config.bluetoothTopIconSize * root.factor)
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
            anchors.right: settingsButton.left
            anchors.rightMargin: Math.round(8 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(1 * root.factor)

            Text {
                width: parent.width
                text: root.topTitle
                color: Theme.foreground
                elide: Text.ElideRight
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.bluetoothTopTitleFontSize * root.factor)
            }

            Text {
                width: parent.width
                text: root.topSubtitle
                color: Theme.selectionForeground
                elide: Text.ElideRight
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.bluetoothTopSubtitleFontSize * root.factor)
            }
        }

        ControlCenterIconButton {
            id: settingsButton

            anchors.right: parent.right
            anchors.rightMargin: Math.round(10 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            factor: root.factor
            glyph: "settings"
            iconSize: config.bluetoothTopIconSize
            onClicked: root.openSettings()
        }
    }

    // ==== Устройства ====
    Item {
        id: middleBlock

        anchors.top: topBlock.bottom
        anchors.topMargin: root.gap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: settingsBlock.top
        anchors.bottomMargin: root.gap

        Item {
            id: middleHeader

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(18 * root.factor)

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Bluetooth"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.bluetoothSectionFontSize * root.factor)
            }

            ControlCenterIconButton {
                anchors.right: toggle.left
                anchors.rightMargin: Math.round(8 * root.factor)
                anchors.verticalCenter: parent.verticalCenter
                factor: root.factor
                glyph: BluetoothStatus.discovering ? "sync" : "refresh"
                iconSize: config.bluetoothIconSize
                onClicked: BluetoothStatus.toggleDiscovery()
            }

            Item {
                id: toggle

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(20 * root.factor)
                height: Math.round(10 * root.factor)

                ControlCenterToggle {
                    anchors.fill: parent
                    factor: root.factor
                    on: BluetoothStatus.enabled
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: BluetoothStatus.available
                    cursorShape: BluetoothStatus.available
                        ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: BluetoothStatus.togglePower()
                }
            }
        }

        Item {
            id: devicesArea

            anchors.top: middleHeader.bottom
            anchors.topMargin: Math.round(4 * root.factor)
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            Text {
                anchors.centerIn: parent
                visible: !BluetoothStatus.available
                text: "Bluetooth-модуль отсутствует"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.bluetoothMetaFontSize * root.factor)
            }

            Text {
                anchors.centerIn: parent
                visible: BluetoothStatus.available && !BluetoothStatus.enabled
                text: "Включите Bluetooth, чтобы увидеть устройства"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.bluetoothMetaFontSize * root.factor)
            }

            Text {
                anchors.centerIn: parent
                visible: BluetoothStatus.enabled && BluetoothStatus.devices.length === 0
                text: BluetoothStatus.discovering
                    ? "Поиск устройств..." : "Нет устройств — нажмите обновление"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.bluetoothMetaFontSize * root.factor)
            }

            ListView {
                anchors.fill: parent
                visible: BluetoothStatus.enabled && BluetoothStatus.devices.length > 0
                clip: true
                spacing: 0
                model: BluetoothStatus.sortedDevices
                interactive: contentHeight > height

                delegate: Rectangle {
                    id: deviceRow
                    required property var modelData

                    readonly property bool isConnected: deviceRow.modelData.connected
                    readonly property bool isPaired: deviceRow.modelData.paired
                    readonly property bool isPairing: deviceRow.modelData.pairing

                    width: ListView.view.width
                    height: root.rowHeight
                    radius: root.rowRadius
                    color: deviceHover.hovered
                        ? Qt.lighter(Theme.selectionBackground, 1.15)
                        : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Style.animation(100) }
                    }

                    Text {
                        id: deviceIcon

                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        text: BluetoothStatus.deviceGlyph(deviceRow.modelData)
                        color: deviceRow.isConnected
                            ? Theme.accent : Theme.selectionForeground
                        font.family: Style.iconFamily
                        font.pixelSize: Math.round(config.bluetoothIconSize * root.factor)
                        font.variableAxes: ({
                            "FILL": 0,
                            "wght": 400,
                            "GRAD": 0,
                            "opsz": 24
                        })
                    }

                    Text {
                        anchors.left: deviceIcon.right
                        anchors.leftMargin: Math.round(6 * root.factor)
                        anchors.right: deviceState.left
                        anchors.rightMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        text: deviceRow.modelData.name
                            || deviceRow.modelData.deviceName || "Без имени"
                        color: deviceRow.isConnected || deviceRow.isPaired
                            ? Theme.foreground : Theme.selectionForeground
                        elide: Text.ElideRight
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(config.bluetoothRowFontSize * root.factor)
                    }

                    Text {
                        id: deviceState

                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        text: deviceRow.isPairing
                            ? "сопряжение..."
                            : (deviceRow.isConnected
                                ? "подключено"
                                : (deviceRow.isPaired ? "сопряжено" : "найдено"))
                        color: deviceRow.isConnected
                            ? Theme.accent : Theme.selectionForeground
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(config.bluetoothMetaFontSize * root.factor)
                    }

                    HoverHandler {
                        id: deviceHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        enabled: !deviceRow.isPairing
                        onClicked: {
                            const device = deviceRow.modelData;
                            if (device.connected)
                                BluetoothStatus.disconnectDevice(device);
                            else if (device.paired)
                                BluetoothStatus.connectDevice(device);
                            else
                                BluetoothStatus.pairDevice(device);
                        }
                    }
                }
            }
        }
    }

    // ==== Настройки Bluetooth ====
    Rectangle {
        id: settingsBlock

        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(config.bluetoothBottomHeight * root.factor)
        radius: Math.round(config.bluetoothRowRadius * root.factor)
        color: settingsHover.hovered
            ? Qt.lighter(Theme.selectionBackground, 1.15)
            : Theme.selectionBackground

        Behavior on color {
            ColorAnimation { duration: Style.animation(100) }
        }

        Text {
            id: settingsIcon

            anchors.left: parent.left
            anchors.leftMargin: Math.round(10 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            text: "settings"
            color: Theme.selectionForeground
            font.family: Style.iconFamily
            font.pixelSize: Math.round(config.bluetoothIconSize * root.factor)
            font.variableAxes: ({
                "FILL": 0,
                "wght": 400,
                "GRAD": 0,
                "opsz": 24
            })
        }

        Text {
            anchors.left: settingsIcon.right
            anchors.leftMargin: Math.round(8 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            text: "Настройки Bluetooth"
            color: Theme.foreground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.bluetoothRowFontSize * root.factor)
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: Math.round(10 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            text: "chevron_right"
            color: Theme.selectionForeground
            font.family: Style.iconFamily
            font.pixelSize: Math.round(config.bluetoothIconSize * root.factor)
            font.variableAxes: ({
                "FILL": 0,
                "wght": 400,
                "GRAD": 0,
                "opsz": 24
            })
        }

        HoverHandler {
            id: settingsHover
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openSettings()
        }
    }
}
