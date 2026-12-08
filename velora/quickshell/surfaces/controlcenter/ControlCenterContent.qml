// Окно Control Center внутри бара.
// Только внешний вид: кнопки показывают состояние, но действий не выполняют.
// Внешние размеры окна берутся из theme/Style.qml, внутренние — из
// ControlCenterConfig.qml рядом.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications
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

    // Открыта страница Display внутри лаунчера
    property bool displayOpened: false

    // Открыта страница Wi-Fi
    property bool wifiOpened: false

    // Открыта страница Bluetooth
    property bool bluetoothOpened: false

    // Открыта страница Audio
    property bool audioOpened: false

    // Открыта страница Power
    property bool powerOpened: false

    // Открыт попап одного уведомления: полный текст
    property bool notificationOpened: false
    property var notificationItem: null

    // Кнопки питания развёрнуты из одной кнопки
    property bool powerExpanded: false

    // Открыта страница раздела: корень Control Center скрыт
    readonly property bool pageOpened: root.displayOpened
        || root.wifiOpened || root.bluetoothOpened || root.audioOpened
        || (root.powerOpened && root.powerAvailable)
    readonly property string pageName: root.displayOpened ? "display"
        : (root.wifiOpened ? "wifi"
        : (root.bluetoothOpened ? "bluetooth"
        : (root.audioOpened ? "audio"
        : (root.powerOpened && root.powerAvailable ? "power" : ""))))
    readonly property string pageTitle: root.pageName === "display" ? "Display"
        : (root.pageName === "wifi" ? "Wi-Fi"
        : (root.pageName === "bluetooth" ? "Bluetooth"
        : (root.pageName === "audio" ? "Audio"
        : (root.pageName === "power" ? "Power" : ""))))

    // Попап уведомления не показывается поверх страницы
    readonly property bool notificationPopupOpened:
        root.notificationOpened && !root.pageOpened

    // Попап Power существует только на машине с батареей
    readonly property bool powerAvailable: BatteryStatus.available

    function closePopups() {
        root.displayOpened = false;
        root.wifiOpened = false;
        root.bluetoothOpened = false;
        root.audioOpened = false;
        root.powerOpened = false;
        root.notificationOpened = false;
    }

    // Открыть страницу раздела, закрыв остальные
    function showPage(name) {
        root.powerExpanded = false;
        root.notificationOpened = false;
        root.displayOpened = name === "display";
        root.wifiOpened = name === "wifi";
        root.bluetoothOpened = name === "bluetooth";
        root.audioOpened = name === "audio";
        root.powerOpened = name === "power";
    }

    // Повторное нажатие на тот же блок закрывает страницу
    function togglePage(name) {
        if (root.pageName === name && root.pageOpened)
            root.closePopups();
        else
            root.showPage(name);
    }

    // Открыть попап одного уведомления, закрыв остальные
    function openNotification(item) {
        if (item === null || item === undefined)
            return;
        root.notificationItem = item;
        root.displayOpened = false;
        root.wifiOpened = false;
        root.bluetoothOpened = false;
        root.audioOpened = false;
        root.powerOpened = false;
        root.powerExpanded = false;
        root.notificationOpened = true;
    }

    // Заявка из лаунчера в баре: открыть попап при открытии Control Center
    function consumePendingNotification() {
        if (!ControlCenterState.opened)
            return;
        const pending = ControlCenterState.pendingNotification;
        if (pending === null || pending === undefined)
            return;
        ControlCenterState.pendingNotification = null;
        root.openNotification(pending);
    }

    Component.onCompleted: root.consumePendingNotification()

    onWifiOpenedChanged: NetworkStatus.setScanning(root.wifiOpened)
    onBluetoothOpenedChanged: {
        if (!root.bluetoothOpened && BluetoothStatus.discovering)
            BluetoothStatus.setDiscovery(false);
    }
    onPageOpenedChanged: {
        if (root.pageOpened)
            root.powerExpanded = false;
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
    readonly property int soundHeight: Math.round(config.soundHeight * root.factor)
    readonly property int topChipHeight: Math.round(config.topChipHeight * root.factor)
    readonly property int topChipRadius: config.topChipRadius
    readonly property int topChipPadding: Math.round(config.topChipPadding * root.factor)

    // Высота уведомлений в обычном состоянии: без плеера.
    // Плеер не сжимает блок, а уходит в прокрутку.
    readonly property int notificationsHeight: Math.max(0,
        root.height - root.padding
        - root.topInset - topRow.height
        - root.topRowGap - root.blockHeight
        - root.sectionGap - root.soundHeight
        - root.sectionGap)

    // Живые уведомления и сохранённые critical, без повторов.
    // Живые идут от новых к старым, история уже в этом порядке.
    readonly property var notificationItems: {
        const result = [];
        const live = Notifications.live;
        for (let i = live.length - 1; i >= 0; i--) {
            if (!live[i].transient)
                result.push({ live: true, item: live[i] });
        }
        const history = Notifications.history;
        for (let i = 0; i < history.length; i++) {
            if (!Notifications.isRecordLive(history[i].uid))
                result.push({ live: false, item: history[i] });
        }
        return result;
    }

    // Глиф заряда: заполненность иконки по проценту
    readonly property string batteryGlyph: BatteryStatus.glyph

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

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: ControlCenterState.opened
        onActivated: {
            if (root.pageOpened)
                root.closePopups();
            else if (root.notificationOpened)
                root.notificationOpened = false;
            else if (root.powerExpanded)
                root.powerExpanded = false;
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
                root.powerOpened = false;
                root.powerExpanded = false;
                root.notificationOpened = false;
            } else {
                root.consumePendingNotification();
            }
        }

        // Заявка пришла, когда Control Center уже открыт
        function onPendingNotificationChanged() {
            root.consumePendingNotification();
        }
    }

    // Батарея пропала (вынули, села): попап Power закрывается
    Connections {
        target: BatteryStatus
        function onAvailableChanged() {
            if (BatteryStatus.available)
                return;
            root.powerOpened = false;
        }
    }

    // Меню трея: используется и для правого клика, и для приложений onlyMenu.
    // anchor.window обязателен: без окна платформенное меню не открывается.
    QsMenuAnchor {
        id: trayMenu
        anchor.window: root.panelWindow
    }

    // Клик по пустому месту окна: сначала сворачивает питание,
    // затем закрывает Control Center. Элементы выше получают клик первыми.
    MouseArea {
        anchors.fill: parent
        onClicked: {
            if (root.powerExpanded)
                root.powerExpanded = false;
            else
                ControlCenterState.close();
        }
    }

    // ==== Верхняя строка: Bluetooth и батарея слева, лоток и питание справа ====
    Item {
        id: topRow

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: root.topInset
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        height: Math.round(config.topRowHeight * root.factor)

        // При открытой странице корень скрыт
        opacity: root.pageOpened ? 0 : 1
        enabled: !root.pageOpened

        Behavior on opacity {
            NumberAnimation { duration: Style.animation(120) }
        }

        // Слева: Bluetooth и батарея
        Row {
            id: leftGroup

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(config.topGroupGap * root.factor)

            // Bluetooth: только при наличии адаптера.
            // Нажатие открывает попап Bluetooth.
            Item {
                id: bluetoothButton

                visible: BluetoothStatus.available
                width: bluetoothGlyph.width
                    + Math.round(2 * root.topChipPadding)
                height: root.topChipHeight

                Rectangle {
                    anchors.fill: parent
                    radius: root.topChipRadius
                    color: bluetoothHover.hovered || root.bluetoothOpened
                        ? Theme.selectionBackground : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Style.animation(120) }
                    }
                }

                Text {
                    id: bluetoothGlyph

                    anchors.centerIn: parent
                    text: "bluetooth"
                    color: BluetoothStatus.enabled
                        ? Theme.accent : Theme.foreground
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(
                        config.batteryIconSize * root.factor)
                    font.variableAxes: ({
                        "FILL": 0,
                        "wght": 400,
                        "GRAD": 0,
                        "opsz": 24
                    })
                }

                HoverHandler {
                    id: bluetoothHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.togglePage("bluetooth")
                }
            }

            // Питание: только батарея. На машине без батареи кнопки нет:
            // попап Power без батареи не открывается.
            Item {
                id: powerButton

                visible: BatteryStatus.available
                width: powerRow.width
                    + Math.round(2 * root.topChipPadding)
                height: root.topChipHeight

                Rectangle {
                    anchors.fill: parent
                    radius: root.topChipRadius
                    color: powerHover.hovered || root.powerOpened
                        ? Theme.selectionBackground : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Style.animation(120) }
                    }
                }

                Row {
                    id: powerRow

                    anchors.centerIn: parent
                    spacing: Math.round(config.batteryGap * root.factor)

                    // Горизонтальная батарея: значок повёрнут на 90 градусов
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.batteryGlyph
                        rotation: 90
                        color: Theme.foreground
                        font.family: Style.iconFamily
                        font.pixelSize: Math.round(
                            config.batteryIconSize * root.factor)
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
                        font.pixelSize: Math.round(
                            config.batteryFontSize * root.factor)
                    }
                }

                HoverHandler {
                    id: powerHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.togglePage("power")
                }
            }
        }

        // Справа: лоток и питание.
        // Свёрнутое питание — одна кнопка; по нажатию она разворачивается
        // в четыре действия и защиту от простоя.
        // Лоток смещается влево от развёрнутого ряда.
        Item {
            id: actionsRow

            readonly property int step: root.circleSize + root.circleGap
            readonly property int spreadDuration: Style.animation(170)

            anchors.right: parent.right
            anchors.rightMargin: Math.round(config.trayRightOffset * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            width: root.powerExpanded
                ? root.circleSize * 5 + root.circleGap * 4
                : root.circleSize
            height: root.circleSize

            Behavior on width {
                NumberAnimation {
                    duration: actionsRow.spreadDuration
                    easing.type: Easing.OutCubic
                }
            }

            // Действия. В свёрнутом виде стоят стопкой у правого края,
            // погашены и не принимают мышь. Развёртывание — сдвиг и проявление.
            ControlCenterCircle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.powerExpanded ? 1 : 0
                enabled: root.powerExpanded
                interactive: root.powerExpanded
                factor: root.factor
                glyph: "power_settings_new"
                iconSize: config.circleIconSize

                transform: Translate {
                    x: 0

                    Behavior on x {
                        NumberAnimation {
                            duration: actionsRow.spreadDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: actionsRow.spreadDuration
                        easing.type: Easing.OutCubic
                    }
                }

                onClicked: {
                    ControlCenterState.close();
                    Quickshell.execDetached(["systemctl", "poweroff"]);
                }
            }

            ControlCenterCircle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.powerExpanded ? 1 : 0
                enabled: root.powerExpanded
                interactive: root.powerExpanded
                factor: root.factor
                glyph: "lock"
                iconSize: config.circleIconSize

                transform: Translate {
                    x: root.powerExpanded ? -actionsRow.step : 0

                    Behavior on x {
                        NumberAnimation {
                            duration: actionsRow.spreadDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: actionsRow.spreadDuration
                        easing.type: Easing.OutCubic
                    }
                }

                onClicked: {
                    ControlCenterState.close();
                    Quickshell.execDetached(["sh", "-c",
                        "pidof hyprlock || hyprlock --config \"$HOME/.config/hypr/velora/hyprlock/hyprlock.conf\""]);
                }
            }

            ControlCenterCircle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.powerExpanded ? 1 : 0
                enabled: root.powerExpanded
                interactive: root.powerExpanded
                factor: root.factor
                glyph: "restart_alt"
                iconSize: config.circleIconSize

                transform: Translate {
                    x: root.powerExpanded ? -actionsRow.step * 2 : 0

                    Behavior on x {
                        NumberAnimation {
                            duration: actionsRow.spreadDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: actionsRow.spreadDuration
                        easing.type: Easing.OutCubic
                    }
                }

                onClicked: {
                    ControlCenterState.close();
                    Quickshell.execDetached(["systemctl", "reboot"]);
                }
            }

            // Защита от простоя: блокирует автоматическую блокировку,
            // выключение монитора и сон. Ручные действия не блокирует.
            ControlCenterCircle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.powerExpanded ? 1 : 0
                enabled: root.powerExpanded
                interactive: root.powerExpanded
                factor: root.factor
                glyph: "lock_clock"
                checked: IdleInhibitState.enabled
                iconSize: config.circleIconSize

                transform: Translate {
                    x: root.powerExpanded ? -actionsRow.step * 4 : 0

                    Behavior on x {
                        NumberAnimation {
                            duration: actionsRow.spreadDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: actionsRow.spreadDuration
                        easing.type: Easing.OutCubic
                    }
                }

                onClicked: {
                    IdleInhibitState.toggle();
                    // После переключения ряд питания сворачивается обратно
                    root.powerExpanded = false;
                }
            }

            ControlCenterCircle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.powerExpanded ? 1 : 0
                enabled: root.powerExpanded
                interactive: root.powerExpanded
                factor: root.factor
                glyph: "bedtime"
                iconSize: config.circleIconSize

                transform: Translate {
                    x: root.powerExpanded ? -actionsRow.step * 3 : 0

                    Behavior on x {
                        NumberAnimation {
                            duration: actionsRow.spreadDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: actionsRow.spreadDuration
                        easing.type: Easing.OutCubic
                    }
                }

                onClicked: {
                    ControlCenterState.close();
                    Quickshell.execDetached(["systemctl", "suspend"]);
                }
            }

            // Свёрнутая кнопка: разворачивает ряд действий
            ControlCenterCircle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.powerExpanded ? 0 : 1
                enabled: !root.powerExpanded
                interactive: !root.powerExpanded
                factor: root.factor
                glyph: "power_settings_new"
                iconSize: config.circleIconSize

                Behavior on opacity {
                    NumberAnimation {
                        duration: actionsRow.spreadDuration
                        easing.type: Easing.OutCubic
                    }
                }

                onClicked: root.powerExpanded = true
            }
        }

        // Лоток: настоящие иконки системного трея
        Row {
            visible: TrayItems.count > 0
            anchors.right: actionsRow.left
            anchors.rightMargin: Math.round(config.trayGap * root.factor)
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
                            root.powerExpanded = false;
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
                            root.powerExpanded = false;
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
                            root.powerExpanded = false;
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
    }

    // ==== Прокручиваемая область под верхней строкой ====
    // Высота окна неизменна; при появлении плеера содержимое растёт
    // и включается вертикальная прокрутка.
    Flickable {
        id: contentScroll

        anchors.top: topRow.bottom
        anchors.topMargin: root.topRowGap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.padding
        contentWidth: width
        contentHeight: contentColumn.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        // При открытой странице корень скрыт
        opacity: root.pageOpened ? 0 : 1
        enabled: !root.pageOpened

        Behavior on opacity {
            NumberAnimation { duration: Style.animation(120) }
        }

        Item {
            id: contentColumn

            width: contentScroll.width
            height: notificationsBlock.y + notificationsBlock.height

    // ==== Основная область: два блока в один ряд ====
    Item {
        id: mainArea

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        height: root.blockHeight

        Row {
            id: blocksRow

            anchors.fill: parent
            spacing: root.blockGap

            // Сеть: Wi-Fi или кабель
            ControlCenterBlock {
                width: Math.round((blocksRow.width - blocksRow.spacing) / 2)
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

                onClicked: root.togglePage("wifi")
            }

            // Display: откроет менеджер мониторов
            ControlCenterBlock {
                width: Math.round((blocksRow.width - blocksRow.spacing) / 2)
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
                    root.togglePage("display");
                }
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
        radius: config.blockRadius
        color: Theme.selectionBackground

        Text {
            id: soundTitle

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.topMargin: Math.round(config.blockPadding * root.factor)
            anchors.leftMargin: Math.round(config.blockPadding * root.factor)
            height: Math.round(config.blockHeaderSize * root.factor)
            text: "Sound"
            color: Theme.foreground
            verticalAlignment: Text.AlignVCenter
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.soundTitleFontSize * root.factor)
        }

        // Стрелка расширенных настроек звука
        ControlCenterIconButton {
            anchors.verticalCenter: soundTitle.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: Math.round(config.blockPadding * root.factor)
            factor: root.factor
            glyph: "chevron_right"
            iconSize: config.notificationsIconSize
            onClicked: root.showPage("audio")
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

    // ==== Плеер MPRIS: появляется, пока открыт трек ====
    PlayerBlock {
        id: playerBlock

        anchors.top: soundBlock.bottom
        anchors.topMargin: root.sectionGap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        height: PlayerStatus.available
            ? Math.round(config.playerHeight * root.factor) : 0
        visible: PlayerStatus.available
        factor: root.factor
    }

    // ==== Уведомления: живые и сохранённые critical ====
    Rectangle {
        id: notificationsBlock

        anchors.top: PlayerStatus.available
            ? playerBlock.bottom : soundBlock.bottom
        anchors.topMargin: root.sectionGap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        // Размер блока постоянный: при большом числе уведомлений
        // прокручивается список внутри, а не весь Control Center
        height: root.notificationsHeight
        radius: config.blockRadius
        color: Theme.selectionBackground

        Text {
            id: notificationsTitle

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.topMargin: Math.round(config.notificationsPadding * root.factor)
            anchors.leftMargin: Math.round(config.notificationsPadding * root.factor)
            anchors.right: notificationsButtons.left
            anchors.rightMargin: Math.round(config.notificationsPadding * root.factor)
            height: Math.round(config.blockHeaderSize * root.factor)
            text: "Notifications"
            color: Theme.selectionForeground
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.notificationsHeaderFontSize * root.factor)
        }

        Row {
            id: notificationsButtons

            anchors.verticalCenter: notificationsTitle.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: Math.round(config.notificationsPadding * root.factor)
            spacing: Math.round(config.notificationsIconGap * root.factor)

            // Тишина для звука уведомлений, состояние в JSON
            ControlCenterIconButton {
                factor: root.factor
                glyph: Notifications.soundMuted ? "volume_off" : "volume_up"
                iconSize: config.notificationsIconSize
                onClicked: Notifications.toggleSoundMuted()
            }

            // Не беспокоить: обычные уведомления не раскрывают бар
            ControlCenterIconButton {
                factor: root.factor
                glyph: Notifications.doNotDisturb
                    ? "notifications_off" : "notifications"
                iconSize: config.notificationsIconSize
                onClicked: Notifications.toggleDoNotDisturb()
            }

            // Очистить список: живые и историю
            ControlCenterIconButton {
                factor: root.factor
                glyph: "delete"
                iconSize: config.notificationsIconSize
                onClicked: Notifications.clearAll()
            }
        }

        Text {
            id: notificationsEmpty

            visible: root.notificationItems.length === 0
            anchors.top: notificationsTitle.bottom
            anchors.topMargin: Math.round(4 * root.factor)
            anchors.left: parent.left
            anchors.leftMargin: Math.round(config.notificationsPadding * root.factor)
            text: "Нет уведомлений"
            color: Theme.selectionForeground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.notificationsEmptyFontSize * root.factor)
        }

        Flickable {
            id: notificationsScroll

            visible: root.notificationItems.length > 0
            anchors.top: notificationsTitle.bottom
            anchors.topMargin: Math.round(4 * root.factor)
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Math.round(config.notificationsPadding * root.factor)
            anchors.rightMargin: Math.round(config.notificationsPadding * root.factor)
            anchors.bottomMargin: Math.round(config.notificationsPadding * root.factor)
            contentWidth: width
            contentHeight: notificationsList.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            Column {
                id: notificationsList

                width: notificationsScroll.width
                spacing: Math.round(config.notificationsRowGap * root.factor)

            Repeater {
                model: root.notificationItems

                Rectangle {
                    id: notificationRow

                    required property var modelData

                    readonly property bool live: notificationRow.modelData.live
                    readonly property var entry: notificationRow.modelData.item
                    readonly property bool critical: notificationRow.live
                        && notificationRow.entry.urgency === NotificationUrgency.Critical
                    readonly property int group: Notifications.groupFor(
                        notificationRow.entry)

                    width: notificationsList.width
                    height: Math.round(config.notificationsRowHeight * root.factor)
                    radius: 5
                    color: rowHover.hovered
                        ? Qt.lighter(Theme.selectionBackground, 1.15)
                        : "transparent"

                    // Цветная полоска группы слева: приложения, система, critical
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.topMargin: Math.round(4 * root.factor)
                        anchors.bottomMargin: Math.round(4 * root.factor)
                        width: Math.max(2, Math.round(2 * root.factor))
                        radius: 5
                        color: Notifications.colorForGroup(notificationRow.group)
                    }

                    // Клик по телу строки открывает попап, если текст обрезан.
                    // Стрелка и крестик объявлены позже и лежат выше.
                    MouseArea {
                        id: rowBodyClick

                        anchors.fill: parent
                        cursorShape: (rowSummary.truncated
                            || rowBody.truncated)
                            ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (!rowSummary.truncated && !rowBody.truncated)
                                return;
                            root.notificationItem = notificationRow.entry;
                            root.notificationOpened = true;
                        }
                    }

                    IconImage {
                        id: rowIcon

                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(8 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(config.notificationsRowIconSize * root.factor)
                        height: width
                        asynchronous: true
                        source: {
                            if (notificationRow.entry === null
                                    || notificationRow.entry === undefined)
                                return "";
                            return Notifications.iconSource(
                                notificationRow.entry);
                        }
                    }

                    Column {
                        id: rowColumn

                        x: rowIcon.x + rowIcon.width + Math.round(6 * root.factor)
                        // Место под стрелку держим всегда: ширина текста
                        // не зависит от truncated, иначе получается петля
                        width: rowClose.x - x - Math.round(6 * root.factor)
                            - Math.round((config.notificationsExpandSize + 4)
                                * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(1 * root.factor)

                        Text {
                            id: rowSummary

                            width: parent.width
                            // Переносы строк заменяем пробелами: строка списка
                            // всегда одной строкой, иначе текст вылезает
                            text: String(notificationRow.entry.summary || "")
                                .replace(/\s*\n\s*/g, " ")
                            color: Notifications.colorForGroup(notificationRow.group)
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                            font.family: Style.fontFamily
                            font.pixelSize: Math.round(
                                config.notificationsSummaryFontSize * root.factor)
                        }

                        Text {
                            id: rowBody

                            width: parent.width
                            visible: text !== ""
                            text: String(notificationRow.entry.body || "")
                                .replace(/\s*\n\s*/g, " ")
                            color: Theme.selectionForeground
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                            font.family: Style.fontFamily
                            font.pixelSize: Math.round(
                                config.notificationsBodyFontSize * root.factor)
                        }
                    }

                    // Текст обрезан: стрелка открывает попап с полным текстом
                    Item {
                        id: rowExpand

                        visible: rowSummary.truncated || rowBody.truncated
                        anchors.right: rowClose.left
                        anchors.rightMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(config.notificationsExpandSize * root.factor)
                        height: width

                        Text {
                            anchors.centerIn: parent
                            text: "expand_more"
                            color: expandHover.containsMouse
                                ? Theme.foreground : Theme.selectionForeground
                            font.family: Style.iconFamily
                            font.pixelSize: Math.round(
                                config.notificationsExpandIconSize * root.factor)
                        }

                        MouseArea {
                            id: expandHover

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.notificationItem = notificationRow.entry;
                                root.notificationOpened = true;
                            }
                        }
                    }

                    Item {
                        id: rowClose

                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(4 * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(config.notificationsCloseSize * root.factor)
                        height: width

                        Text {
                            anchors.centerIn: parent
                            text: "close"
                            color: rowCloseHover.containsMouse
                                ? Theme.foreground : Theme.selectionForeground
                            font.family: Style.iconFamily
                            font.pixelSize: Math.round(
                                config.notificationsRowIconSize * root.factor)
                        }

                        MouseArea {
                            id: rowCloseHover

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (notificationRow.live)
                                    Notifications.dismiss(notificationRow.entry);
                                else
                                    Notifications.dismissRecord(
                                        notificationRow.entry.uid);
                            }
                        }
                    }

                    HoverHandler {
                        id: rowHover
                    }
                }
            }
            }
        }
    }
        }
    }

    // ==== Страница раздела внутри лаунчера ====
    Item {
        id: pageLayer

        width: parent.width
        height: parent.height
        z: 10
        visible: root.pageOpened || pageLayer.phase > 0.001
        enabled: root.pageOpened

        // Фаза анимации: 1 открыта, 0 закрыта
        property real phase: root.pageOpened ? 1 : 0
        // Открытая страница выезжает справа, закрытая уезжает обратно
        x: (1 - pageLayer.phase) * pageLayer.width

        Behavior on phase {
            NumberAnimation {
                duration: Style.animation(root.pageOpened
                    ? pageConfig.animationOpen : pageConfig.animationClose)
                easing.type: root.pageOpened ? Easing.OutCubic : Easing.InCubic
            }
        }

        ControlCenterPageConfig {
            id: pageConfig
        }

        readonly property int padding: Math.round(pageConfig.padding * root.factor)
        readonly property int headerHeight:
            Math.round(pageConfig.headerHeight * root.factor)
        readonly property int headerGap: Math.round(pageConfig.headerGap * root.factor)
        readonly property int backButtonSize:
            Math.round(pageConfig.backButtonSize * root.factor)

        // Клики по странице не доходят до корня Control Center
        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        // Шапка: стрелка назад слева, заголовок по центру
        Item {
            id: pageHeader

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: pageLayer.padding
            anchors.leftMargin: pageLayer.padding
            anchors.rightMargin: pageLayer.padding
            height: pageLayer.headerHeight

            Item {
                id: backButton

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: pageLayer.backButtonSize
                height: width

                Rectangle {
                    anchors.fill: parent
                    radius: pageConfig.backButtonRadius
                    color: backHover.hovered
                        ? Theme.selectionBackground : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Style.animation(120) }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: "arrow_back"
                    color: Theme.foreground
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(pageConfig.backIconSize * root.factor)
                }

                HoverHandler {
                    id: backHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.closePopups()
                }
            }

            Text {
                anchors.fill: parent
                anchors.leftMargin: pageLayer.backButtonSize + pageLayer.padding
                anchors.rightMargin: pageLayer.backButtonSize + pageLayer.padding
                text: root.pageTitle
                color: Theme.foreground
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                font.family: Style.fontFamily
                font.pixelSize: Math.round(pageConfig.headerFontSize * root.factor)
            }
        }

        // Содержимое раздела: общие файлы без собственного оформления окна
        Item {
            id: pageContent

            anchors.top: pageHeader.bottom
            anchors.topMargin: pageLayer.headerGap
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: pageLayer.padding
            anchors.rightMargin: pageLayer.padding
            anchors.bottomMargin: pageLayer.padding

            DisplayPopupContent {
                visible: root.pageName === "display"
                anchors.fill: parent
                factor: root.factor
            }

            WifiPopupContent {
                visible: root.pageName === "wifi"
                anchors.fill: parent
                factor: root.factor
            }

            BluetoothPopupContent {
                visible: root.pageName === "bluetooth"
                anchors.fill: parent
                factor: root.factor
            }

            AudioPopupContent {
                visible: root.pageName === "audio"
                anchors.fill: parent
                factor: root.factor
                active: root.audioOpened
            }

            PowerPopupContent {
                visible: root.pageName === "power" && root.powerAvailable
                anchors.fill: parent
                factor: root.factor
                active: root.powerOpened
            }
        }
    }

    // ==== Попап полного текста уведомления ====
    Item {
        id: notificationOverlay

        anchors.fill: parent
        z: 10

        MouseArea {
            anchors.fill: parent
            enabled: root.notificationPopupOpened
            onClicked: root.notificationOpened = false
        }

        ControlCenterPopup {
            anchors.centerIn: parent
            factor: root.factor
            opened: root.notificationPopupOpened
            title: "Уведомление"
            onCloseRequested: root.notificationOpened = false

            NotificationPopupContent {
                anchors.fill: parent
                factor: root.factor
                item: root.notificationItem
            }
        }
    }
}
