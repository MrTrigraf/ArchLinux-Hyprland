// Окно Control Center внутри бара.
// Только внешний вид: кнопки показывают состояние, но действий не выполняют.
// Внешние размеры окна берутся из theme/Style.qml, внутренние — из
// ControlCenterConfig.qml рядом.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.services.desktop
import qs.services.system
import qs.theme

Item {
    id: root

    // Множитель размера экрана, передаёт BarMain
    property real factor: 1

    // Окно бара: нужно QsMenuAnchor для показа меню трея
    property var panelWindow: null

    // Открыт попап Display поверх Control Center
    property bool displayOpened: false

    // Открыт попап Wi-Fi поверх Control Center
    property bool wifiOpened: false

    // Открыт попап Bluetooth поверх Control Center
    property bool bluetoothOpened: false

    // Открыт попап Audio поверх Control Center
    property bool audioOpened: false

    // ==== Общий попап: один экземпляр на все разделы ====
    property string lastPopupName: ""
    readonly property bool anyPopupOpened: root.displayOpened
        || root.wifiOpened || root.bluetoothOpened || root.audioOpened
    readonly property string activePopupName: root.displayOpened ? "display"
        : (root.wifiOpened ? "wifi"
        : (root.bluetoothOpened ? "bluetooth"
        : (root.audioOpened ? "audio" : root.lastPopupName)))
    readonly property string popupTitle: root.activePopupName === "display" ? "Display"
        : (root.activePopupName === "wifi" ? "Wi-Fi"
        : (root.activePopupName === "bluetooth" ? "Bluetooth"
        : (root.activePopupName === "audio" ? "Audio" : "")))

    function closePopups() {
        root.displayOpened = false;
        root.wifiOpened = false;
        root.bluetoothOpened = false;
        root.audioOpened = false;
    }

    onDisplayOpenedChanged: {
        if (root.displayOpened)
            root.lastPopupName = "display";
    }
    onWifiOpenedChanged: {
        if (root.wifiOpened)
            root.lastPopupName = "wifi";
        NetworkStatus.setScanning(root.wifiOpened);
    }
    onBluetoothOpenedChanged: {
        if (root.bluetoothOpened)
            root.lastPopupName = "bluetooth";
        if (!root.bluetoothOpened && BluetoothStatus.discovering)
            BluetoothStatus.setDiscovery(false);
    }
    onAudioOpenedChanged: {
        if (root.audioOpened)
            root.lastPopupName = "audio";
    }

    // Неактивный контент не должен ловить ввод
    enabled: ControlCenterState.opened

    ControlCenterConfig {
        id: config
    }

    readonly property int padding: Math.round(Style.windowPadding * root.factor)
    readonly property int topInset: Math.round(config.topInset * root.factor)
    readonly property int sectionGap: Math.round(config.sectionGap * root.factor)
    readonly property int topRowGap: Math.round(config.topRowGap * root.factor)
    readonly property int blockHeight: Math.round(config.blockHeight * root.factor)
    readonly property int blockGap: Math.round(config.blockGap * root.factor)
    readonly property int circleSize: Math.round(config.circleSize * root.factor)
    readonly property int circleGap: Math.round(config.circleGap * root.factor)
    readonly property int rightColumnWidth: Math.round(config.rightColumnWidth * root.factor)
    readonly property int soundHeight: Math.round(config.soundHeight * root.factor)

    // Глиф заряда: заполненность иконки по проценту
    readonly property string batteryGlyph: {
        if (BatteryStatus.charging)
            return "battery_charging_full";
        const p = BatteryStatus.percentage;
        if (p >= 95)
            return "battery_full";
        if (p >= 80)
            return "battery_6_bar";
        if (p >= 65)
            return "battery_5_bar";
        if (p >= 50)
            return "battery_4_bar";
        if (p >= 35)
            return "battery_3_bar";
        if (p >= 20)
            return "battery_2_bar";
        return "battery_1_bar";
    }

    // Сеть: значок по типу подключения, подпись под Wi-Fi
    readonly property string networkGlyph: NetworkStatus.wiredPrimary
        ? "lan"
        : (NetworkStatus.wifiPrimary ? "wifi" : "wifi_off")

    readonly property string networkSubtitle: {
        if (NetworkStatus.wiredPrimary)
            return "Ethernet";
        if (!NetworkStatus.available)
            return "Недоступно";
        if (!NetworkStatus.enabled)
            return "Выключен";
        if (NetworkStatus.wifiPrimary)
            return NetworkStatus.connectedNetwork.name;
        return "Нет подключения";
    }

    // Акцентная подложка значка = включено или подключено
    readonly property bool networkActive: NetworkStatus.linkUp
    readonly property bool bluetoothActive: BluetoothStatus.enabled

    readonly property string bluetoothSubtitle: !BluetoothStatus.available
        ? "Недоступен"
        : (BluetoothStatus.blocked
            ? "Заблокирован"
            : (!BluetoothStatus.enabled
                ? "Выключен"
                : (BluetoothStatus.deviceName !== ""
                    ? BluetoothStatus.deviceName
                    : "Нет устройства")))

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: ControlCenterState.opened
        onActivated: {
            if (root.displayOpened)
                root.displayOpened = false;
            else if (root.wifiOpened)
                root.wifiOpened = false;
            else if (root.bluetoothOpened)
                root.bluetoothOpened = false;
            else if (root.audioOpened)
                root.audioOpened = false;
            else
                ControlCenterState.close();
        }
    }

    Connections {
        target: ControlCenterState
        function onOpenedChanged() {
            if (!ControlCenterState.opened) {
                root.displayOpened = false;
                root.wifiOpened = false;
                root.bluetoothOpened = false;
                root.audioOpened = false;
            }
        }
    }

    // Меню трея: используется и для правого клика, и для приложений onlyMenu.
    // anchor.window обязателен: без окна платформенное меню не открывается.
    QsMenuAnchor {
        id: trayMenu
        anchor.window: root.panelWindow
    }

    // ==== Верхняя строка: батарея слева, лоток справа ====
    Item {
        id: topRow

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: root.topInset
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        height: Math.round(config.topRowHeight * root.factor)

        // Батарея только при наличии аккумулятора
        Row {
            visible: BatteryStatus.available
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(config.batteryGap * root.factor)

            // Горизонтальная батарея: значок повёрнут на 90 градусов
            Text {
                text: root.batteryGlyph
                rotation: 90
                color: Theme.foreground
                font.family: Style.iconFamily
                font.pixelSize: Math.round(config.batteryIconSize * root.factor)
                font.variableAxes: ({
                    "FILL": 0,
                    "wght": 400,
                    "GRAD": 0,
                    "opsz": 24
                })
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: BatteryStatus.percentage + "%"
                color: Theme.selectionForeground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.batteryFontSize * root.factor)
            }
        }

        // Лоток: настоящие иконки системного трея
        Row {
            visible: TrayItems.count > 0
            anchors.right: parent.right
            anchors.rightMargin: Math.round(config.trayRightOffset * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(config.trayGap * root.factor)

            Repeater {
                model: TrayItems.items

                Item {
                    id: trayEntry
                    required property var modelData

                    width: Math.round(config.trayIconSize * root.factor)
                    height: width

                    IconImage {
                        anchors.fill: parent
                        source: trayEntry.modelData.icon
                        asynchronous: true
                    }

                    // Левая кнопка: обычный запуск. Если приложение умеет
                    // только меню — открываем меню.
                    TapHandler {
                        acceptedButtons: Qt.LeftButton
                        onTapped: {
                            const item = trayEntry.modelData;
                            if (item.onlyMenu) {
                                if (item.hasMenu && item.menu) {
                                    trayMenu.anchor.item = trayEntry;
                                    trayMenu.menu = item.menu;
                                    trayMenu.open();
                                }
                            } else {
                                ControlCenterState.close();
                                item.activate();
                            }
                        }
                    }

                    // Правая кнопка: контекстное меню, если оно есть
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: {
                            const item = trayEntry.modelData;
                            if (item.hasMenu && item.menu) {
                                trayMenu.anchor.item = trayEntry;
                                trayMenu.menu = item.menu;
                                trayMenu.open();
                            }
                        }
                    }

                    // Средняя кнопка: вторичное действие приложения
                    TapHandler {
                        acceptedButtons: Qt.MiddleButton
                        onTapped: {
                            ControlCenterState.close();
                            trayEntry.modelData.secondaryActivate();
                        }
                    }

                    // Колесо: регулировки приложения (громкость и подобное)
                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: (event) => {
                            const delta = event.angleDelta.y !== 0
                                ? event.angleDelta.y
                                : event.angleDelta.x;
                            const horizontal = event.angleDelta.y === 0;
                            trayEntry.modelData.scroll(delta, horizontal);
                        }
                    }

                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }
                }
            }
        }

        // Пустой лоток: тихая подпись, чтобы зона была видна
        Text {
            visible: TrayItems.count === 0
            anchors.right: parent.right
            anchors.rightMargin: Math.round(config.trayRightOffset * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            text: "TRAY"
            color: Theme.selectionForeground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.batteryFontSize * root.factor)
        }
    }

    // ==== Основная область: блоки и круги действий ====
    Item {
        id: mainArea

        anchors.top: topRow.bottom
        anchors.topMargin: root.topRowGap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        height: root.blockHeight * 2 + root.blockGap

        // Ширина области блоков: всё, кроме колонки кругов
        readonly property int blocksWidth: width - root.circleSize - root.circleGap

        Column {
            id: leftColumn

            anchors.left: parent.left
            anchors.top: parent.top
            width: parent.blocksWidth - root.rightColumnWidth - root.blockGap
            spacing: root.blockGap

            // Сеть: Wi-Fi или кабель
            ControlCenterBlock {
                width: parent.width
                height: root.blockHeight
                factor: root.factor
                glyph: root.networkGlyph
                title: "Wi-Fi"
                subtitle: root.networkSubtitle
                badgeColor: root.networkActive ? Theme.accent : Theme.background
                badgeGlyphColor: root.networkActive ? Theme.background : Theme.foreground
                badgeOverlay: VpnStatus.anyActive
                radius: config.blockRadius
                padding: config.blockPadding
                badgeSize: config.blockBadgeSize
                iconSize: config.blockIconSize
                iconGap: config.blockIconGap
                titleFontSize: config.blockTitleFontSize
                subtitleFontSize: config.blockSubtitleFontSize
                disabledOpacity: config.disabledOpacity

                onClicked: {
                    root.displayOpened = false;
                    root.wifiOpened = !root.wifiOpened;
                    root.bluetoothOpened = false;
                    root.audioOpened = false;
                }
            }

            // Bluetooth: недоступен без адаптера
            ControlCenterBlock {
                width: parent.width
                height: root.blockHeight
                factor: root.factor
                glyph: "bluetooth"
                title: "Bluetooth"
                subtitle: root.bluetoothSubtitle
                available: BluetoothStatus.available
                badgeColor: root.bluetoothActive ? Theme.accent : Theme.background
                badgeGlyphColor: root.bluetoothActive ? Theme.background : Theme.foreground
                radius: config.blockRadius
                padding: config.blockPadding
                badgeSize: config.blockBadgeSize
                iconSize: config.blockIconSize
                iconGap: config.blockIconGap
                titleFontSize: config.blockTitleFontSize
                subtitleFontSize: config.blockSubtitleFontSize
                disabledOpacity: config.disabledOpacity

                onClicked: {
                    root.displayOpened = false;
                    root.wifiOpened = false;
                    root.bluetoothOpened = !root.bluetoothOpened;
                    root.audioOpened = false;
                }
            }
        }

        Column {
            id: rightColumn

            anchors.right: parent.right
            anchors.rightMargin: root.circleSize + root.circleGap
            anchors.top: parent.top
            width: root.rightColumnWidth
            spacing: root.blockGap

            // Display: откроет менеджер мониторов
            ControlCenterBlock {
                width: parent.width
                height: root.blockHeight
                factor: root.factor
                glyph: "monitor"
                title: "Display"
                badgeColor: Theme.background
                badgeGlyphColor: Theme.foreground
                radius: config.blockRadius
                padding: config.blockPadding
                badgeSize: config.blockBadgeSize
                iconSize: config.blockIconSize
                iconGap: config.blockIconGap
                titleFontSize: config.blockTitleFontSize
                subtitleFontSize: config.blockSubtitleFontSize
                disabledOpacity: config.disabledOpacity

                onClicked: {
                    if (!root.displayOpened)
                        Hyprland.refreshMonitors();
                    root.displayOpened = !root.displayOpened;
                    root.wifiOpened = false;
                    root.bluetoothOpened = false;
                    root.audioOpened = false;
                }
            }

            // Game Mode: кнопка включает и выключает игровой режим
            ControlCenterBlock {
                width: parent.width
                height: root.blockHeight
                factor: root.factor
                glyph: "sports_esports"
                title: "Game Mode"
                badgeColor: GameModeState.enabled ? Theme.accent : Theme.background
                badgeGlyphColor: GameModeState.enabled
                    ? Theme.background : Theme.foreground
                radius: config.blockRadius
                padding: config.blockPadding
                badgeSize: config.blockBadgeSize
                iconSize: config.blockIconSize
                iconGap: config.blockIconGap
                titleFontSize: config.blockTitleFontSize
                subtitleFontSize: config.blockSubtitleFontSize
                disabledOpacity: config.disabledOpacity

                onClicked: {
                    Quickshell.execDetached([
                        "fish",
                        Quickshell.env("HOME")
                            + "/.config/hypr/velora/gamemode/game-mode.fish",
                        GameModeState.enabled ? "off" : "on"
                    ]);
                }
            }
        }
    }

    // ==== Круглые кнопки действий: справа от блоков ====
    Column {
        id: actionsColumn

        anchors.top: mainArea.top
        anchors.right: mainArea.right
        width: root.circleSize
        height: mainArea.height
        spacing: Math.max(0, Math.round((height - root.circleSize * 4) / 3))

        ControlCenterCircle {
            width: parent.width
            height: width
            factor: root.factor
            glyph: "power_settings_new"
            iconSize: config.circleIconSize
            onClicked: {
                ControlCenterState.close();
                Quickshell.execDetached(["systemctl", "poweroff"]);
            }
        }

        ControlCenterCircle {
            width: parent.width
            height: width
            factor: root.factor
            glyph: "lock"
            iconSize: config.circleIconSize
            onClicked: {
                ControlCenterState.close();
                Quickshell.execDetached(["sh", "-c",
                    "pidof hyprlock || hyprlock --config \"$HOME/.config/hypr/velora/hyprlock/hyprlock.conf\""]);
            }
        }

        ControlCenterCircle {
            width: parent.width
            height: width
            factor: root.factor
            glyph: "restart_alt"
            iconSize: config.circleIconSize
            onClicked: {
                ControlCenterState.close();
                Quickshell.execDetached(["systemctl", "reboot"]);
            }
        }

        ControlCenterCircle {
            width: parent.width
            height: width
            factor: root.factor
            glyph: "bedtime"
            iconSize: config.circleIconSize
            onClicked: {
                ControlCenterState.close();
                Quickshell.execDetached(["systemctl", "suspend"]);
            }
        }
    }

    // ==== Sound: общая громкость ====
    Rectangle {
        id: soundBlock

        anchors.top: mainArea.bottom
        anchors.topMargin: root.sectionGap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        height: root.soundHeight
        radius: Math.round(config.blockRadius * root.factor)
        color: Theme.selectionBackground

        Text {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.topMargin: Math.round(config.blockPadding * root.factor)
            anchors.leftMargin: Math.round(config.blockPadding * root.factor)
            text: "Sound"
            color: Theme.foreground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.soundTitleFontSize * root.factor)
        }

        // Стрелка расширенных настроек звука
        ControlCenterIconButton {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: Math.round(config.blockPadding * root.factor)
            anchors.rightMargin: Math.round(config.blockPadding * root.factor)
            factor: root.factor
            glyph: "chevron_right"
            iconSize: config.notificationsIconSize
            onClicked: {
                root.displayOpened = false;
                root.wifiOpened = false;
                root.bluetoothOpened = false;
                root.audioOpened = true;
            }
        }

        Row {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Math.round(config.blockPadding * root.factor)
            anchors.rightMargin: Math.round(config.blockPadding * root.factor)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(config.blockPadding * root.factor)
            height: Math.round(Math.max(config.sliderTrackHeight, config.sliderKnobSize) * root.factor)
            spacing: Math.round(config.soundIconGap * root.factor)

            Text {
                id: soundIcon

                anchors.verticalCenter: parent.verticalCenter
                text: AudioStatus.muted ? "volume_off" : "volume_up"
                color: AudioStatus.muted
                    ? Theme.selectionForeground : Theme.accent
                font.family: Style.iconFamily
                font.pixelSize: Math.round(config.soundIconSize * root.factor)
                font.variableAxes: ({
                    "FILL": 0,
                    "wght": 400,
                    "GRAD": 0,
                    "opsz": 24
                })
            }

            ControlCenterSlider {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - soundIcon.width - parent.spacing
                height: parent.height
                factor: root.factor
                value: AudioStatus.volume
                trackHeight: config.sliderTrackHeight
                knobSize: config.sliderKnobSize
                onMoved: (value) => AudioStatus.setVolume(value)
            }
        }
    }

    // ==== Уведомления: заголовок с кнопками и пустое тело ====
    Rectangle {
        id: notificationsBlock

        anchors.top: soundBlock.bottom
        anchors.topMargin: root.sectionGap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        anchors.bottomMargin: root.padding
        radius: Math.round(config.blockRadius * root.factor)
        color: Theme.selectionBackground

        Text {
            id: notificationsTitle

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.topMargin: Math.round(config.notificationsPadding * root.factor)
            anchors.leftMargin: Math.round(config.notificationsPadding * root.factor)
            anchors.right: notificationsButtons.left
            anchors.rightMargin: Math.round(config.notificationsPadding * root.factor)
            text: "Notifications"
            color: Theme.selectionForeground
            elide: Text.ElideRight
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.notificationsHeaderFontSize * root.factor)
        }

        Row {
            id: notificationsButtons

            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: Math.round(config.notificationsPadding * root.factor)
            anchors.rightMargin: Math.round(config.notificationsPadding * root.factor)
            spacing: Math.round(config.notificationsIconGap * root.factor)

            // Тишина для звука уведомлений
            ControlCenterIconButton {
                factor: root.factor
                glyph: "volume_off"
                iconSize: config.notificationsIconSize
            }

            // Тишина для самих уведомлений
            ControlCenterIconButton {
                factor: root.factor
                glyph: "notifications_off"
                iconSize: config.notificationsIconSize
            }

            // Очистить список
            ControlCenterIconButton {
                factor: root.factor
                glyph: "delete"
                iconSize: config.notificationsIconSize
            }
        }

        Text {
            anchors.top: notificationsTitle.bottom
            anchors.topMargin: Math.round(4 * root.factor)
            anchors.left: parent.left
            anchors.leftMargin: Math.round(config.notificationsPadding * root.factor)
            text: "Нет уведомлений"
            color: Theme.selectionForeground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.notificationsEmptyFontSize * root.factor)
        }
    }

    // ==== Общий попап поверх Control Center ====
    Item {
        id: settingsOverlay

        anchors.fill: parent
        z: 10

        MouseArea {
            anchors.fill: parent
            enabled: root.anyPopupOpened
            onClicked: root.closePopups()
        }

        ControlCenterPopup {
            id: settingsPopup

            anchors.centerIn: parent
            factor: root.factor
            opened: root.anyPopupOpened
            title: root.popupTitle
            onCloseRequested: root.closePopups()

            DisplayPopupContent {
                visible: root.activePopupName === "display"
                anchors.fill: parent
                factor: root.factor
            }

            WifiPopupContent {
                visible: root.activePopupName === "wifi"
                anchors.fill: parent
                factor: root.factor
            }

            BluetoothPopupContent {
                visible: root.activePopupName === "bluetooth"
                anchors.fill: parent
                factor: root.factor
            }

            AudioPopupContent {
                visible: root.activePopupName === "audio"
                anchors.fill: parent
                factor: root.factor
                active: root.audioOpened
            }
        }
    }
}
