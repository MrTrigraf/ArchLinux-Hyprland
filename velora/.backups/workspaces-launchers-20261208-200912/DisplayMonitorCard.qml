// Карточка монитора в попапе Display.
// Масштаб меняется сразу по клику, разрешение раскрывается стрелкой.
import QtQuick
import qs.config
import qs.services.system
import qs.theme

Rectangle {
    id: root

    required property var monitor
    property real factor: 1
    property bool isMain: false
    property bool expanded: false
    property bool rotationExpanded: false
    property bool canDisable: true

    signal mainRequested()
    signal expandRequested()
    signal rotationRequested()
    signal rotationApplied()
    signal collapseRequested()
    signal toggleDisabledRequested()

    ControlCenterConfig {
        id: config
    }

    readonly property var ipc: root.monitor ? root.monitor.lastIpcObject : null
    readonly property string refreshText: root.ipc && root.ipc.refreshRate > 0
        ? DisplayManager.formatRefresh(root.ipc.refreshRate) : ""

    readonly property string output: root.monitor ? root.monitor.name : ""
    readonly property string currentMode: DisplayManager.currentMode(root.monitor)

    // Сохранённый масштаб: "auto" или число. Иначе фактический масштаб монитора.
    readonly property var currentScale: {
        const saved = DisplayManager.settings[root.output];
        if (saved && saved.scale !== undefined)
            return saved.scale;
        return root.monitor && root.monitor.scale > 0
            ? root.monitor.scale : "auto";
    }

    readonly property int currentTransform: {
        const saved = DisplayManager.settings[root.output];
        if (saved && saved.transform !== undefined)
            return Number(saved.transform);
        return root.ipc && root.ipc.transform !== undefined
            ? Number(root.ipc.transform) : 0;
    }

    readonly property int rotation: root.currentTransform % 4

    readonly property var rotationOptions: [
        { label: "0", rotation: 0 },
        { label: "90", rotation: 1 },
        { label: "180", rotation: 2 },
        { label: "270", rotation: 3 }
    ]

    // Яркость этого монитора: DDC/CI для внешних, brightnessctl для панели
    readonly property bool brightnessAvailable: root.output !== ""
        && MonitorBrightness.available[root.output] === true
    readonly property real brightnessValue:
        MonitorBrightness.values[root.output] !== undefined
            ? MonitorBrightness.values[root.output] : 0
    readonly property int brightnessRowHeight: Math.round(
        config.displayBrightnessHeight * root.factor)
    readonly property int brightnessGap: Math.round(
        config.displayRowGap * root.factor)

    readonly property var scaleOptions: {
        const result = ["auto"];
        const values = Config.scaleValues;
        for (let i = 0; i < values.length; i++)
            root.addScale(result, Number(values[i]));
        if (root.currentScale !== "auto")
            root.addScale(result, Number(root.currentScale));
        return result;
    }

    readonly property var modeOptions: {
        const result = [{ mode: "preferred", label: "Preferred" }];
        const list = DisplayManager.modesFor(root.monitor);

        for (let i = 0; i < list.length; i++) {
            if (!root.hasMode(result, list[i].mode))
                result.push(list[i]);
        }

        if (root.currentMode !== "" && root.currentMode !== "preferred"
                && !root.hasMode(result, root.currentMode))
            result.splice(1, 0, {
                mode: root.currentMode,
                label: root.currentMode + " (текущий)"
            });

        return result;
    }

    readonly property int normalHeight: Math.round(config.displayCardHeight * root.factor)
        - (root.brightnessAvailable ? 0
            : root.brightnessRowHeight + root.brightnessGap)
    readonly property int modeListHeight: Math.round(config.displayModeListHeight * root.factor)
    readonly property int expandedGap: Math.round(config.displayExpandedGap * root.factor)

    readonly property string scaleText: {
        const value = root.monitor ? root.monitor.scale : 0;
        const rounded = Math.round(value * 100) / 100;
        const text = rounded === Math.floor(rounded)
            ? rounded.toFixed(1)
            : rounded.toString();
        return text + "x";
    }

    readonly property string metaText: root.monitor
        ? root.monitor.width + "x" + root.monitor.height + " · "
            + (root.refreshText !== "" ? root.refreshText + " Hz" : "—")
            + " · " + root.scaleText
        : ""

    height: root.expanded
        ? root.normalHeight + root.expandedGap + root.modeListHeight
        : root.normalHeight
    radius: 5
    color: Theme.selectionBackground
    clip: true

    Behavior on height {
        NumberAnimation {
            duration: Style.animation(160)
            easing.type: Easing.OutCubic
        }
    }

    function hasScale(list, value) {
        for (let i = 0; i < list.length; i++) {
            if (String(list[i]) === String(value))
                return true;
        }
        return false;
    }

    function addScale(list, value) {
        if (isFinite(value) && value > 0 && !root.hasScale(list, value))
            list.push(value);
    }

    function hasMode(list, mode) {
        for (let i = 0; i < list.length; i++) {
            if (list[i].mode === mode)
                return true;
        }
        return false;
    }

    function scaleAllowed(value) {
        return DisplayManager.scaleValidForMode(root.monitor, value, root.currentMode);
    }

    function applyScale(value) {
        if (DisplayManager.applying || String(root.currentScale) === String(value))
            return;
        DisplayManager.applyScaleLayout(root.output, value);
    }

    function applyMode(mode) {
        if (DisplayManager.applying || mode === root.currentMode)
            return;

        let scale = root.currentScale;
        if (scale !== "auto"
                && !DisplayManager.scaleValidForMode(root.monitor, scale, mode))
            scale = "auto";

        DisplayManager.apply(root.output, scale, mode);
    }

    function applyTransform(transform) {
        if (DisplayManager.applying || transform === root.currentTransform)
            return;

        let scale = root.currentScale;
        if (scale !== "auto" && !DisplayManager.scaleValidForMode(
                root.monitor, scale, root.currentMode, transform))
            scale = "auto";

        // Поворот меняет геометрию окна. Сначала закрываем лаунчер,
        // чтобы Control Center и попап не смещались.
        root.rotationApplied();

        DisplayManager.applyPatch(root.output, {
            transform: transform,
            scale: scale
        });
    }

    function applyRotationOption(option) {
        root.applyTransform(option.rotation);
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
        anchors.right: offButton.left
        anchors.rightMargin: Math.round(config.displayCardPadding * root.factor)
        anchors.top: parent.top
        anchors.topMargin: Math.round(config.displayCardPadding * root.factor)
        text: root.monitor ? root.monitor.name : ""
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
        text: root.metaText
        color: Theme.selectionForeground
        elide: Text.ElideRight
        font.family: Style.fontFamily
        font.pixelSize: Math.round(config.displayMetaFontSize * root.factor)
    }

    // Отключение монитора
    Rectangle {
        id: offButton

        anchors.right: mainButton.left
        anchors.rightMargin: Math.round(4 * root.factor)
        anchors.top: parent.top
        anchors.topMargin: Math.round(config.displayCardPadding * root.factor)
        width: Math.round(config.displayMainButtonSize * root.factor)
        height: width
        radius: 5
        color: offHover.hovered
            ? Theme.selectionBackground
            : Theme.background
        border.width: Math.round(root.factor)
        border.color: Theme.selectionForeground
        opacity: root.canDisable ? 1 : 0.35

        Text {
            anchors.centerIn: parent
            text: "power_settings_new"
            color: Theme.selectionForeground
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
            id: offHover
            cursorShape: root.canDisable
                ? Qt.PointingHandCursor
                : Qt.ArrowCursor
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.canDisable
            cursorShape: root.canDisable
                ? Qt.PointingHandCursor
                : Qt.ArrowCursor
            onClicked: root.toggleDisabledRequested()
        }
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
        radius: 5
        color: root.isMain ? Theme.accent : Theme.background
        border.width: root.isMain ? 0 : Math.round(root.factor)
        border.color: Theme.selectionForeground

        Text {
            anchors.centerIn: parent
            text: "desktop_windows"
            color: root.isMain ? Theme.background : Theme.selectionForeground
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
            onClicked: root.mainRequested()
        }
    }

    // Масштаб: Auto и готовые значения. Применяется сразу.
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
            model: root.scaleOptions

            Rectangle {
                required property var modelData

                readonly property bool current:
                    String(root.currentScale) === String(modelData)
                readonly property bool allowed:
                    root.scaleAllowed(modelData)

                width: Math.max(0, Math.round(
                    (scaleRow.width - scaleRow.spacing * (root.scaleOptions.length - 1))
                    / root.scaleOptions.length))
                height: Math.round(config.displayScaleHeight * root.factor)
                radius: 5
                color: current ? Theme.accent : Theme.background
                border.width: current ? 0 : Math.round(root.factor)
                border.color: Theme.selectionForeground
                opacity: allowed ? 1 : 0.35

                Text {
                    anchors.centerIn: parent
                    text: modelData === "auto"
                        ? "Auto"
                        : DisplayManager.formatScale(modelData)
                    color: current ? Theme.background : Theme.selectionForeground
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.displayScaleFontSize * root.factor)
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !DisplayManager.applying
                    cursorShape: parent.allowed && !DisplayManager.applying
                        ? Qt.PointingHandCursor
                        : Qt.ArrowCursor
                    onClicked: {
                        if (parent.allowed) {
                            root.applyScale(modelData);
                            root.collapseRequested();
                        }
                    }
                }
            }
        }
    }

    // Яркость монитора под рядом Scale.
    // Внешний монитор — DDC/CI, встроенная панель — brightnessctl.
    // Если яркость недоступна, строка скрыта.
    Item {
        id: brightnessRow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Math.round(config.displayCardPadding * root.factor)
        anchors.rightMargin: Math.round(config.displayCardPadding * root.factor)
        anchors.top: scaleRow.bottom
        anchors.topMargin: root.brightnessAvailable ? root.brightnessGap : 0
        height: root.brightnessAvailable ? root.brightnessRowHeight : 0
        visible: root.brightnessAvailable

        Text {
            id: brightnessIcon

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: root.brightnessValue < 0.34
                ? "brightness_low"
                : (root.brightnessValue < 0.67
                    ? "brightness_medium" : "brightness_high")
            color: Theme.accent
            font.family: Style.iconFamily
            font.pixelSize: Math.round(
                config.displayBrightnessIconSize * root.factor)
            font.variableAxes: ({
                "FILL": 0,
                "wght": 400,
                "GRAD": 0,
                "opsz": 24
            })
        }

        ControlCenterSlider {
            id: brightnessSlider

            anchors.left: brightnessIcon.right
            anchors.leftMargin: Math.round(
                config.displayBrightnessGap * root.factor)
            anchors.right: brightnessValue.left
            anchors.rightMargin: Math.round(
                config.displayBrightnessGap * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            factor: root.factor
            value: root.brightnessValue
            trackHeight: config.displaySliderTrackHeight
            knobSize: config.displaySliderKnobSize
            onMoved: (value) => MonitorBrightness.setBrightness(
                root.output, value)
        }

        Text {
            id: brightnessValue

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(
                config.displayBrightnessValueWidth * root.factor)
            text: Math.round(root.brightnessValue * 100) + "%"
            color: Theme.selectionForeground
            horizontalAlignment: Text.AlignRight
            font.family: Style.fontFamily
            font.pixelSize: Math.round(
                config.displayBrightnessFontSize * root.factor)
        }
    }

    // Строка разрешения и стрелка раскрытия
    Item {
        id: resolutionRow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Math.round(config.displayCardPadding * root.factor)
        anchors.rightMargin: Math.round(config.displayCardPadding * root.factor)
        anchors.top: brightnessRow.bottom
        anchors.topMargin: Math.round(config.displayRowGap * root.factor)
        height: Math.max(
            Math.round(config.displayResolutionHeight * root.factor),
            Math.round(config.displayArrowSize * root.factor),
            Math.round(config.displayRotationHeight * root.factor))

        // Свёрнуто: иконка. Раскрыто: пять кнопок 0/90/180/270/F.
        Item {
            id: rotationArea

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round((root.rotationExpanded
                ? config.displayRotationRowWidth
                : config.displayRotationButtonSize) * root.factor)
            height: Math.round(config.displayRotationHeight * root.factor)
            clip: true

            Behavior on width {
                NumberAnimation {
                    duration: Style.animation(140)
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                id: rotationIconButton

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(config.displayRotationButtonSize * root.factor)
                height: width
                radius: 5
                visible: !root.rotationExpanded
                color: rotationHover.hovered
                    ? Theme.selectionBackground
                    : "transparent"
                border.width: root.currentTransform !== 0
                    ? Math.max(1, Math.round(root.factor)) : 0
                border.color: Theme.accent

                Text {
                    anchors.centerIn: parent
                    text: "screen_rotation"
                    color: root.currentTransform !== 0
                        ? Theme.accent
                        : Theme.selectionForeground
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(
                        config.displayRotationIconSize * root.factor)
                    font.variableAxes: ({
                        "FILL": 0,
                        "wght": 400,
                        "GRAD": 0,
                        "opsz": 24
                    })
                }

                HoverHandler {
                    id: rotationHover
                    cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.rotationRequested()
                }
            }

            Row {
                id: rotationButtons

                width: Math.round(config.displayRotationRowWidth * root.factor)
                height: parent.height
                spacing: Math.round(config.displayRotationGap * root.factor)
                visible: root.rotationExpanded

                Repeater {
                    model: root.rotationOptions

                    Rectangle {
                        id: rotationButton

                        required property var modelData

                        readonly property bool current:
                            root.rotation === rotationButton.modelData.rotation

                        width: Math.round(
                            config.displayRotationButtonWidth * root.factor)
                        height: Math.round(
                            config.displayRotationHeight * root.factor)
                        radius: 5
                        color: rotationButton.current
                            ? Theme.accent
                            : (rotationButtonHover.hovered
                                ? Qt.lighter(Theme.background, 1.2)
                                : Theme.background)
                        border.width: rotationButton.current
                            ? 0 : Math.round(root.factor)
                        border.color: Theme.selectionForeground

                        Behavior on color {
                            ColorAnimation { duration: Style.animation(120) }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: rotationButton.modelData.label
                            color: rotationButton.current
                                ? Theme.background
                                : Theme.selectionForeground
                            font.family: Style.fontFamily
                            font.pixelSize: Math.round(
                                config.displayRotationFontSize * root.factor)
                        }

                        HoverHandler {
                            id: rotationButtonHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !DisplayManager.applying
                            cursorShape: enabled
                                ? Qt.PointingHandCursor
                                : Qt.ArrowCursor
                            onClicked: root.applyRotationOption(
                                rotationButton.modelData)
                        }
                    }
                }
            }
        }

        Text {
            id: resolutionValue

            anchors.right: arrowButton.left
            anchors.rightMargin: Math.round(4 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, Math.min(implicitWidth,
                parent.width - rotationArea.width - arrowButton.width
                - Math.round(8 * root.factor)))
            horizontalAlignment: Text.AlignRight
            text: root.monitor
                ? root.monitor.width + "x" + root.monitor.height
                    + (root.refreshText !== "" ? " @ " + root.refreshText + " Hz" : "")
                : ""
            color: Theme.selectionForeground
            elide: Text.ElideRight
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.displayLabelFontSize * root.factor)
        }

        Item {
            id: arrowButton

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(config.displayArrowSize * root.factor)
            height: width

            Rectangle {
                anchors.fill: parent
                radius: 5
                color: arrowHover.hovered
                    ? Theme.selectionBackground
                    : "transparent"
            }

            Text {
                anchors.centerIn: parent
                text: "chevron_right"
                color: Theme.selectionForeground
                rotation: root.expanded ? 90 : 0
                font.family: Style.iconFamily
                font.pixelSize: Math.round(config.displayIconSize * root.factor)
                font.variableAxes: ({
                    "FILL": 0,
                    "wght": 400,
                    "GRAD": 0,
                    "opsz": 24
                })

                Behavior on rotation {
                    NumberAnimation {
                        duration: Style.animation(140)
                        easing.type: Easing.OutCubic
                    }
                }
            }

            HoverHandler {
                id: arrowHover
                cursorShape: Qt.PointingHandCursor
            }
        }

        // Кликабельна только правая часть: разрешение, герцовка и стрелка.
        // Подпись Resolution остаётся неактивной.
        MouseArea {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: resolutionValue.left
            anchors.right: parent.right
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expandRequested()
        }
    }

    // Режимы: видны 4 строки, остальные прокручиваются
    Flickable {
        id: modeFlick

        anchors.top: resolutionRow.bottom
        anchors.topMargin: root.expandedGap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Math.round(config.displayCardPadding * root.factor)
        anchors.rightMargin: Math.round(config.displayCardPadding * root.factor)
        height: root.modeListHeight
        visible: root.expanded || root.height > root.normalHeight + 1
        opacity: root.expanded ? 1 : 0

        clip: true
        contentWidth: width
        contentHeight: modeColumn.height
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        // Прокрутка только колесом и тачпадом: событие не уходит
        // на прокрутку Control Center под карточкой
        interactive: false

        Behavior on opacity {
            NumberAnimation { duration: Style.animation(120) }
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

            onWheel: (event) => {
                const delta = event.pixelDelta.y !== 0
                    ? event.pixelDelta.y
                    : event.angleDelta.y / 4;
                const maxY = Math.max(0,
                    modeFlick.contentHeight - modeFlick.height);
                modeFlick.contentY = Math.max(0,
                    Math.min(maxY, modeFlick.contentY - delta));
                event.accepted = true;
            }
        }

        Column {
            id: modeColumn

            width: modeFlick.width
            spacing: Math.round(config.displayModeGap * root.factor)

            Repeater {
                model: root.modeOptions

                Rectangle {
                    required property var modelData

                    readonly property bool selected:
                        root.currentMode === modelData.mode

                    width: modeColumn.width
                    height: Math.round(config.displayModeRowHeight * root.factor)
                    radius: 5
                    color: selected
                        ? Theme.accent
                        : Theme.selectionBackground

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(config.displayModePadding * root.factor)
                        anchors.right: checkIcon.left
                        anchors.rightMargin: Math.round(config.displayModePadding * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: selected
                            ? Theme.background
                            : Theme.selectionForeground
                        elide: Text.ElideRight
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(config.displayModeFontSize * root.factor)
                    }

                    Text {
                        id: checkIcon

                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(config.displayModePadding * root.factor)
                        anchors.verticalCenter: parent.verticalCenter
                        visible: selected
                        text: "check"
                        color: Theme.background
                        font.family: Style.iconFamily
                        font.pixelSize: Math.round(config.displayIconSize * root.factor)
                        font.variableAxes: ({
                            "FILL": 0,
                            "wght": 400,
                            "GRAD": 0,
                            "opsz": 24
                        })
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !DisplayManager.applying
                        cursorShape: enabled
                            ? Qt.PointingHandCursor
                            : Qt.ArrowCursor
                        onClicked: root.applyMode(modelData.mode)
                    }
                }
            }
        }
    }
}
