// Содержимое попапа Wi-Fi: текущее подключение, сети, VPN.
// Оформление окна — в ControlCenterPopup.
import QtQuick
import Quickshell
import Quickshell.Networking
import qs.services.desktop
import qs.services.system
import qs.theme

Item {
    id: root

    property real factor: 1

    // Сеть, для которой запрашивается пароль
    property var pendingNetwork: null

    readonly property int gap: Math.round(config.wifiGap * root.factor)
    readonly property int rowHeight: Math.round(config.wifiRowHeight * root.factor)
    readonly property int rowRadius: Math.round(config.wifiRowRadius * root.factor)

    ControlCenterConfig {
        id: config
    }

    function signalGlyph(net) {
        const s = net ? (net.signalStrength || 0) : 0;
        if (s >= 0.75)
            return "signal_wifi_4_bar";
        if (s >= 0.50)
            return "network_wifi_3_bar";
        if (s >= 0.25)
            return "network_wifi_2_bar";
        return "network_wifi_1_bar";
    }

    readonly property string topGlyph: NetworkStatus.wiredPrimary
        ? "lan"
        : (NetworkStatus.wifiPrimary ? "wifi" : "wifi_off")

    readonly property string topTitle: NetworkStatus.wiredPrimary
        ? "Ethernet"
        : (NetworkStatus.wifiPrimary
            ? NetworkStatus.connectedNetwork.name
            : "Wi-Fi")

    readonly property string topSubtitle: {
        if (NetworkStatus.wiredPrimary)
            return "Подключено";
        if (NetworkStatus.wifiPrimary)
            return "Подключено · " + Math.round(NetworkStatus.signalStrength * 100) + "%";
        if (!NetworkStatus.available)
            return "Wi-Fi недоступен";
        if (!NetworkStatus.enabled)
            return "Wi-Fi выключен";
        return "Нет подключения";
    }

    function closePassword() {
        root.pendingNetwork = null;
    }

    // Настройки подключения: сначала закрываем попап и Control Center
    function openSettings() {
        ControlCenterState.close();
        VpnStatus.openEditor();
    }

    // ==== Текущее подключение ====
    Rectangle {
        id: topBlock

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(config.wifiTopHeight * root.factor)
        radius: Math.round(10 * root.factor)
        color: Theme.selectionBackground

        Text {
            id: topIcon

            anchors.left: parent.left
            anchors.leftMargin: Math.round(10 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            text: root.topGlyph
            color: NetworkStatus.linkUp ? Theme.accent : Theme.selectionForeground
            font.family: Style.iconFamily
            font.pixelSize: Math.round(config.wifiTopIconSize * root.factor)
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
                font.pixelSize: Math.round(config.wifiTopTitleFontSize * root.factor)
            }

            Text {
                width: parent.width
                text: root.topSubtitle
                color: Theme.selectionForeground
                elide: Text.ElideRight
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.wifiTopSubtitleFontSize * root.factor)
            }
        }

        // Настройки подключения
        ControlCenterIconButton {
            id: settingsButton

            anchors.right: parent.right
            anchors.rightMargin: Math.round(10 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            factor: root.factor
            glyph: "settings"
            iconSize: config.wifiTopIconSize
            onClicked: root.openSettings()
        }
    }

    // ==== Сети Wi-Fi ====
    Item {
        id: middleBlock

        anchors.top: topBlock.bottom
        anchors.topMargin: root.gap
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(config.wifiMiddleHeight * root.factor)

        Item {
            id: middleHeader

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(18 * root.factor)

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Wi-Fi"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.wifiSectionFontSize * root.factor)
            }

            ControlCenterIconButton {
                id: refreshButton

                anchors.right: toggle.left
                anchors.rightMargin: Math.round(8 * root.factor)
                anchors.verticalCenter: parent.verticalCenter
                factor: root.factor
                glyph: "refresh"
                iconSize: config.wifiIconSize
                onClicked: {
                    NetworkStatus.setScanning(false);
                    NetworkStatus.setScanning(true);
                }
            }

            // Переключатель Wi-Fi
            Item {
                id: toggle

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(20 * root.factor)
                height: Math.round(10 * root.factor)

                ControlCenterToggle {
                    anchors.fill: parent
                    factor: root.factor
                    on: NetworkStatus.enabled
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: NetworkStatus.available
                    cursorShape: NetworkStatus.available
                        ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: NetworkStatus.toggleWifi()
                }
            }
        }

        Item {
            id: networksArea

            anchors.top: middleHeader.bottom
            anchors.topMargin: Math.round(4 * root.factor)
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            Text {
                anchors.centerIn: parent
                visible: !NetworkStatus.available
                text: "Wi-Fi-модуль отсутствует"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.wifiMetaFontSize * root.factor)
            }

            Text {
                anchors.centerIn: parent
                visible: NetworkStatus.available && !NetworkStatus.enabled
                text: "Включите Wi-Fi, чтобы увидеть сети"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.wifiMetaFontSize * root.factor)
            }

            Text {
                anchors.centerIn: parent
                visible: NetworkStatus.available && NetworkStatus.enabled
                    && NetworkStatus.sortedNetworks.length === 0
                text: "Поиск сетей..."
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.wifiMetaFontSize * root.factor)
            }

            ListView {
                id: networksList

                anchors.fill: parent
                visible: NetworkStatus.enabled && NetworkStatus.sortedNetworks.length > 0
                clip: true
                spacing: 0
                model: NetworkStatus.sortedNetworks
                interactive: contentHeight > height

                delegate: Rectangle {
                    id: networkRow
                    required property var modelData

                    readonly property bool isConnected: networkRow.modelData.connected
                    readonly property bool isKnown: networkRow.modelData.known
                    readonly property bool isSecured:
                        networkRow.modelData.security !== WifiSecurityType.Open

                    width: ListView.view.width
                    height: root.rowHeight
                    radius: root.rowRadius
                    color: rowHover.hovered
                        ? Qt.lighter(Theme.selectionBackground, 1.15)
                        : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Style.animation(100) }
                    }

                    Text {
                        id: signalIcon

                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.signalGlyph(networkRow.modelData)
                        color: networkRow.isConnected
                            ? Theme.accent : Theme.selectionForeground
                        font.family: Style.iconFamily
                        font.pixelSize: Math.round(config.wifiIconSize * root.factor)
                        font.variableAxes: ({
                            "FILL": 0,
                            "wght": 400,
                            "GRAD": 0,
                            "opsz": 24
                        })
                    }

                    Text {
                        anchors.left: signalIcon.right
                        anchors.leftMargin: Math.round(6 * root.factor)
                        anchors.right: rowState.left
                        anchors.rightMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        text: networkRow.modelData.name
                        color: networkRow.isConnected || networkRow.isKnown
                            ? Theme.foreground : Theme.selectionForeground
                        elide: Text.ElideRight
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(config.wifiRowFontSize * root.factor)
                    }

                    Text {
                        id: rowState

                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        text: networkRow.isConnected
                            ? "check"
                            : (networkRow.isSecured ? "lock" : "")
                        color: networkRow.isConnected
                            ? Theme.accent : Theme.selectionForeground
                        font.family: Style.iconFamily
                        font.pixelSize: Math.round(config.wifiIconSize * root.factor)
                        font.variableAxes: ({
                            "FILL": 0,
                            "wght": 400,
                            "GRAD": 0,
                            "opsz": 24
                        })
                    }

                    HoverHandler {
                        id: rowHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const net = networkRow.modelData;
                            if (net.connected) {
                                NetworkStatus.disconnectWifi();
                            } else if (!networkRow.isSecured || net.known) {
                                NetworkStatus.connectNetwork(net);
                            } else {
                                root.pendingNetwork = net;
                            }
                        }
                    }
                }
            }

            // Ввод пароля поверх нижней части списка
            Rectangle {
                id: passwordForm

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Math.round(config.wifiPasswordHeight * root.factor)
                visible: root.pendingNetwork !== null
                radius: Math.round(8 * root.factor)
                color: Qt.darker(Theme.background, 1.2)
                border.width: Math.round(root.factor)
                border.color: Theme.accent

                onVisibleChanged: {
                    if (visible)
                        pskInput.forceActiveFocus();
                }

                // Клики по пустому месту формы не уходят в список
                MouseArea {
                    anchors.fill: parent
                    onClicked: {}
                }

                Text {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.leftMargin: Math.round(8 * root.factor)
                    anchors.topMargin: Math.round(6 * root.factor)
                    text: root.pendingNetwork
                        ? "Пароль · " + root.pendingNetwork.name : "Пароль"
                    color: Theme.selectionForeground
                    elide: Text.ElideRight
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.wifiMetaFontSize * root.factor)
                }

                Rectangle {
                    id: pskField

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Math.round(8 * root.factor)
                    anchors.rightMargin: Math.round(8 * root.factor)
                    anchors.top: parent.top
                    anchors.topMargin: Math.round(18 * root.factor)
                    height: Math.round(18 * root.factor)
                    radius: Math.round(5 * root.factor)
                    color: Theme.background

                    TextInput {
                        id: pskInput

                        anchors.fill: parent
                        anchors.leftMargin: Math.round(6 * root.factor)
                        anchors.rightMargin: Math.round(6 * root.factor)
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.foreground
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.background
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(config.wifiRowFontSize * root.factor)
                        onAccepted: {
                            if (text.length > 0 && root.pendingNetwork) {
                                NetworkStatus.connectWithPsk(root.pendingNetwork, text);
                                text = "";
                                root.closePassword();
                            }
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: Math.round(8 * root.factor)
                    anchors.bottomMargin: Math.round(4 * root.factor)
                    spacing: Math.round(4 * root.factor)

                    Rectangle {
                        width: Math.round(46 * root.factor)
                        height: Math.round(16 * root.factor)
                        radius: Math.round(4 * root.factor)
                        color: cancelHover.hovered
                            ? Qt.lighter(Theme.selectionBackground, 1.15)
                            : "transparent"
                        border.width: Math.round(root.factor)
                        border.color: Theme.selectionForeground

                        Text {
                            anchors.centerIn: parent
                            text: "Отмена"
                            color: Theme.selectionForeground
                            font.family: Style.fontFamily
                            font.pixelSize: Math.round(config.wifiMetaFontSize * root.factor)
                        }

                        HoverHandler {
                            id: cancelHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                pskInput.text = "";
                                root.closePassword();
                            }
                        }
                    }

                    Rectangle {
                        width: Math.round(64 * root.factor)
                        height: Math.round(16 * root.factor)
                        radius: Math.round(4 * root.factor)
                        color: connectHover.hovered
                            ? Qt.lighter(Theme.accent, 1.1)
                            : Theme.accent

                        Text {
                            anchors.centerIn: parent
                            text: "Подключиться"
                            color: Theme.background
                            font.family: Style.fontFamily
                            font.pixelSize: Math.round(config.wifiMetaFontSize * root.factor)
                        }

                        HoverHandler {
                            id: connectHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (pskInput.text.length > 0 && root.pendingNetwork) {
                                    NetworkStatus.connectWithPsk(root.pendingNetwork, pskInput.text);
                                    pskInput.text = "";
                                    root.closePassword();
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ==== VPN ====
    Item {
        id: vpnBlock

        anchors.top: middleBlock.bottom
        anchors.topMargin: root.gap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        Item {
            id: vpnHeader

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(16 * root.factor)

            Text {
                id: vpnIcon

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "shield_lock"
                color: VpnStatus.anyActive ? Theme.accent : Theme.selectionForeground
                font.family: Style.iconFamily
                font.pixelSize: Math.round(config.wifiIconSize * root.factor)
                font.variableAxes: ({
                    "FILL": 0,
                    "wght": 400,
                    "GRAD": 0,
                    "opsz": 24
                })
            }

            Text {
                anchors.left: vpnIcon.right
                anchors.leftMargin: Math.round(6 * root.factor)
                anchors.verticalCenter: parent.verticalCenter
                text: "VPN"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.wifiSectionFontSize * root.factor)
            }

            ControlCenterIconButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                factor: root.factor
                glyph: "more_horiz"
                iconSize: config.wifiIconSize
                onClicked: root.openSettings()
            }
        }

        Item {
            id: vpnArea

            anchors.top: vpnHeader.bottom
            anchors.topMargin: Math.round(4 * root.factor)
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            Text {
                anchors.centerIn: parent
                visible: VpnStatus.profiles.length === 0
                text: "Нет VPN-профилей"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.wifiMetaFontSize * root.factor)
            }

            ListView {
                id: vpnList

                anchors.fill: parent
                visible: VpnStatus.profiles.length > 0
                clip: true
                spacing: 0
                model: VpnStatus.profiles
                interactive: contentHeight > height

                delegate: Rectangle {
                    id: vpnRow
                    required property var modelData

                    readonly property bool isActive: vpnRow.modelData.active

                    width: ListView.view.width
                    height: root.rowHeight
                    radius: root.rowRadius
                    color: vpnHover.hovered
                        ? Qt.lighter(Theme.selectionBackground, 1.15)
                        : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Style.animation(100) }
                    }

                    Rectangle {
                        id: vpnDot

                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(7 * root.factor)
                        height: width
                        radius: width / 2
                        color: vpnRow.isActive ? Theme.accent : "transparent"
                        border.width: vpnRow.isActive ? 0 : Math.round(root.factor)
                        border.color: Theme.selectionForeground
                    }

                    Text {
                        anchors.left: vpnDot.right
                        anchors.leftMargin: Math.round(6 * root.factor)
                        anchors.right: vpnType.left
                        anchors.rightMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        text: vpnRow.modelData.name
                        color: vpnRow.isActive ? Theme.foreground : Theme.selectionForeground
                        elide: Text.ElideRight
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(config.wifiRowFontSize * root.factor)
                    }

                    Text {
                        id: vpnType

                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        text: vpnRow.modelData.type
                        color: Theme.selectionForeground
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(config.wifiMetaFontSize * root.factor)
                    }

                    HoverHandler {
                        id: vpnHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const profile = vpnRow.modelData;
                            if (profile.active)
                                VpnStatus.disconnectProfile(profile.uuid);
                            else
                                VpnStatus.connectProfile(profile.uuid);
                        }
                    }
                }
            }
        }
    }
}
