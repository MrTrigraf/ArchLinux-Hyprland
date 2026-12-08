// Карта расположения мониторов внизу попапа Display.
// Главный монитор — опорный. Второй можно перетащить влево, вправо,
// вверх или вниз. Плитки всегда одного размера.
import QtQuick
import qs.config
import qs.services.system
import qs.theme

Rectangle {
    id: root

    property real factor: 1
    property var monitors: []
    property string mainName: ""

    // Свёрнутая карта: одна строка заголовка, разворачивается стрелкой.
    property bool expanded: false

    // Позиция, которую пользователь только что выбрал.
    // Карта показывает её сразу, не ожидая refreshMonitors().
    property var pendingPositions: ({})

    readonly property bool busy: DisplayManager.applying
    readonly property int padding: Math.round(config.displayMapPadding * root.factor)
    readonly property int labelHeight: Math.round(config.displayMapLabelHeight * root.factor)
    readonly property int labelGap: Math.round(config.displayMapLabelGap * root.factor)
    readonly property int tileGap: Math.round(config.displayMapTileGap * root.factor)
    readonly property int arrowSize: Math.round(config.displayArrowSize * root.factor)
    readonly property int headerHeight: Math.max(root.labelHeight, root.arrowSize)
    readonly property int expandedHeight:
        Math.round(config.displayMapHeight * root.factor)
    readonly property int collapsedHeight:
        root.padding * 2 + root.headerHeight

    signal layoutRequested(var entries)

    ControlCenterConfig {
        id: config
    }

    height: root.expanded ? root.expandedHeight : root.collapsedHeight

    Behavior on height {
        NumberAnimation {
            duration: Style.animation(160)
            easing.type: Easing.OutCubic
        }
    }

    color: Theme.selectionBackground
    radius: 5
    clip: true

    readonly property var mainMonitor: {
        const list = root.monitors;
        if (!list || list.length === 0)
            return null;
        for (let i = 0; i < list.length; i++) {
            if (list[i].name === root.mainName)
                return list[i];
        }
        return list[0];
    }

    readonly property var otherMonitor: {
        if (root.monitors.length !== 2 || !root.mainMonitor)
            return null;
        return root.monitors[0].name === root.mainMonitor.name
            ? root.monitors[1] : root.monitors[0];
    }

    function transformSwaps(transform) {
        return transform === 1 || transform === 3
            || transform === 5 || transform === 7;
    }

    function logicalRect(monitor) {
        const ipc = monitor ? monitor.lastIpcObject : null;
        if (!ipc)
            return { x: 0, y: 0, width: 0, height: 0 };

        const scale = ipc.scale > 0 ? ipc.scale : 1;
        let width = ipc.width / scale;
        let height = ipc.height / scale;

        if (root.transformSwaps(ipc.transform)) {
            const swap = width;
            width = height;
            height = swap;
        }

        const pending = root.pendingPositions[monitor.name];
        return {
            x: pending ? pending.x : ipc.x,
            y: pending ? pending.y : ipc.y,
            width: width,
            height: height
        };
    }

    function sideFor(monitor) {
        if (!monitor || !root.mainMonitor
                || monitor.name === root.mainMonitor.name)
            return "main";

        const main = root.logicalRect(root.mainMonitor);
        const other = root.logicalRect(monitor);
        const dx = (other.x + other.width / 2)
            - (main.x + main.width / 2);
        const dy = (other.y + other.height / 2)
            - (main.y + main.height / 2);

        if (Math.abs(dx) >= Math.abs(dy))
            return dx < 0 ? "left" : "right";
        return dy < 0 ? "up" : "down";
    }

    readonly property string otherSide: root.otherMonitor
        ? root.sideFor(root.otherMonitor) : "main"

    readonly property int contentX: root.padding
    readonly property int contentY: root.padding + root.headerHeight + root.labelGap
    readonly property int contentW: Math.max(1, root.width - root.padding * 2)
    readonly property int contentH: Math.max(1, root.height - root.padding * 2
        - root.headerHeight - root.labelGap)

    // Одинаковый размер плиток для всех мониторов.
    readonly property var tileSize: {
        const gap = root.tileGap;
        const cw = root.contentW;
        const ch = root.contentH;
        const maxW = Math.round(config.displayMapTileMaxWidth * root.factor);
        const maxH = Math.round(config.displayMapTileMaxHeight * root.factor);
        let w = 0;
        let h = 0;

        if (root.otherSide === "left" || root.otherSide === "right") {
            h = Math.min(ch, maxH);
            w = Math.min(Math.round(h * 16 / 9),
                Math.min(maxW, Math.floor((cw - gap) / 2)));
            if (w < 1)
                w = 1;
            h = Math.min(h, Math.round(w * 9 / 16));
        } else if (root.otherSide === "up" || root.otherSide === "down") {
            h = Math.min(Math.floor((ch - gap) / 2), maxH);
            if (h < 1)
                h = 1;
            w = Math.min(Math.round(h * 16 / 9), Math.min(maxW, cw));
            h = Math.min(h, Math.round(w * 9 / 16));
        } else {
            h = Math.min(ch, maxH);
            w = Math.min(Math.round(h * 16 / 9), Math.min(maxW, cw));
            h = Math.min(h, Math.round(w * 9 / 16));
        }

        return { width: Math.max(1, w), height: Math.max(1, h) };
    }

    readonly property var mainTileRect: {
        const w = root.tileSize.width;
        const h = root.tileSize.height;
        const gap = root.tileGap;
        let x = 0;
        let y = 0;

        if (root.otherSide === "left" || root.otherSide === "right") {
            const groupW = w * 2 + gap;
            const groupX = root.contentX + (root.contentW - groupW) / 2;
            x = root.otherSide === "left" ? groupX + w + gap : groupX;
            y = root.contentY + (root.contentH - h) / 2;
        } else if (root.otherSide === "up" || root.otherSide === "down") {
            const groupH = h * 2 + gap;
            const groupY = root.contentY + (root.contentH - groupH) / 2;
            y = root.otherSide === "up" ? groupY + h + gap : groupY;
            x = root.contentX + (root.contentW - w) / 2;
        } else {
            x = root.contentX + (root.contentW - w) / 2;
            y = root.contentY + (root.contentH - h) / 2;
        }

        return { x: x, y: y, width: w, height: h };
    }

    function tileRect(monitor) {
        const main = root.mainTileRect;
        const side = root.sideFor(monitor);

        if (side === "main" || !root.otherMonitor)
            return main;

        if (side === "left") {
            return {
                x: main.x - root.tileGap - main.width,
                y: main.y,
                width: main.width,
                height: main.height
            };
        }
        if (side === "right") {
            return {
                x: main.x + main.width + root.tileGap,
                y: main.y,
                width: main.width,
                height: main.height
            };
        }
        if (side === "up") {
            return {
                x: main.x,
                y: main.y - root.tileGap - main.height,
                width: main.width,
                height: main.height
            };
        }
        return {
            x: main.x,
            y: main.y + main.height + root.tileGap,
            width: main.width,
            height: main.height
        };
    }

    function setPendingPosition(name, x, y) {
        const next = ({});
        for (const key in root.pendingPositions) {
            if (Object.prototype.hasOwnProperty.call(root.pendingPositions, key))
                next[key] = root.pendingPositions[key];
        }
        next[name] = { x: x, y: y };
        root.pendingPositions = next;
        pendingTimer.restart();
    }

    function requestLayout(mainX, mainY, otherX, otherY) {
        const main = root.mainMonitor;
        const other = root.otherMonitor;
        if (!main || !other)
            return;

        const mx = Math.round(mainX);
        const my = Math.round(mainY);
        const ox = Math.round(otherX);
        const oy = Math.round(otherY);

        // Не отправлять Hyprland NaN: при hotplug данные о размере
        // монитора могут быть ещё не готовы.
        if (!isFinite(mx) || !isFinite(my)
                || !isFinite(ox) || !isFinite(oy))
            return;

        root.setPendingPosition(main.name, mx, my);
        root.setPendingPosition(other.name, ox, oy);
        root.layoutRequested([
            { output: main.name, position: mx + "x" + my },
            { output: other.name, position: ox + "x" + oy }
        ]);
    }

    function isOrthogonal(main, other) {
        const mainRect = root.logicalRect(main);
        const otherRect = root.logicalRect(other);
        if (mainRect.width <= 0 || mainRect.height <= 0
                || otherRect.width <= 0 || otherRect.height <= 0)
            return true;

        const tol = 1.5;
        const mainCx = mainRect.x + mainRect.width / 2;
        const mainCy = mainRect.y + mainRect.height / 2;
        const otherCx = otherRect.x + otherRect.width / 2;
        const otherCy = otherRect.y + otherRect.height / 2;

        const leftOf = otherRect.x + otherRect.width <= mainRect.x + tol;
        const rightOf = mainRect.x + mainRect.width <= otherRect.x + tol;
        const above = otherRect.y + otherRect.height <= mainRect.y + tol;
        const below = mainRect.y + mainRect.height <= otherRect.y + tol;
        const cxAligned = Math.abs(otherCx - mainCx) <= tol;
        const cyAligned = Math.abs(otherCy - mainCy) <= tol;

        return ((leftOf || rightOf) && cyAligned)
            || ((above || below) && cxAligned);
    }

    // Диагональ запрещена: второй монитор ставится строго сбоку
    // или сверху/снизу от главного, по центру.
    function normalizeLayout() {
        if (root.busy || root.monitors.length !== 2 || !root.mainMonitor)
            return;

        const other = root.otherMonitor;
        if (!other || root.isOrthogonal(root.mainMonitor, other))
            return;

        const main = root.logicalRect(root.mainMonitor);
        const second = root.logicalRect(other);
        if (main.width <= 0 || main.height <= 0
                || second.width <= 0 || second.height <= 0)
            return;

        const dx = (second.x + second.width / 2)
            - (main.x + main.width / 2);
        const dy = (second.y + second.height / 2)
            - (main.y + main.height / 2);

        let x = 0;
        let y = 0;
        const gap = 1;

        if (Math.abs(dx) >= Math.abs(dy)) {
            y = main.y + (main.height - second.height) / 2;
            x = dx < 0
                ? main.x - second.width - gap
                : main.x + main.width + gap;
        } else {
            x = main.x + (main.width - second.width) / 2;
            y = dy < 0
                ? main.y - second.height - gap
                : main.y + main.height + gap;
        }

        root.requestLayout(main.x, main.y, x, y);
    }

    function finishDrag(tile, monitor) {
        if (!tile || !monitor)
            return;

        const dragX = tile.offsetX;
        const dragY = tile.offsetY;
        const moved = Math.abs(dragX) > 2 || Math.abs(dragY) > 2;

        tile.offsetX = 0;
        tile.offsetY = 0;

        if (!moved || !root.mainMonitor
                || root.mainMonitor.name === monitor.name
                || root.monitors.length !== 2)
            return;

        const main = root.logicalRect(root.mainMonitor);
        const other = root.logicalRect(monitor);
        if (main.width <= 0 || main.height <= 0
                || other.width <= 0 || other.height <= 0)
            return;

        let x = 0;
        let y = 0;
        const gap = 1;

        // Направление берём из самого перетаскивания, а не из положения
        // центра плитки. Иначе сбоку стоящую плитку нельзя утащить вверх.
        if (Math.abs(dragX) >= Math.abs(dragY)) {
            if (dragX < 0) {
                x = main.x - other.width - gap;
                y = main.y + (main.height - other.height) / 2;
            } else {
                x = main.x + main.width + gap;
                y = main.y + (main.height - other.height) / 2;
            }
        } else {
            x = main.x + (main.width - other.width) / 2;
            y = dragY < 0
                ? main.y - other.height - gap
                : main.y + main.height + gap;
        }

        root.requestLayout(main.x, main.y, x, y);
    }

    Component.onCompleted: {
        Qt.callLater(root.normalizeLayout);
        normalizeTimer.restart();
    }

    onMonitorsChanged: {
        Qt.callLater(root.normalizeLayout);
        normalizeTimer.restart();
    }

    onBusyChanged: {
        if (!root.busy && root.monitors.length === 2)
            normalizeTimer.restart();
    }

    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: root.padding
        anchors.topMargin: root.padding
            + Math.round((root.headerHeight - root.labelHeight) / 2)
        height: root.labelHeight
        text: "Layout"
        color: Theme.selectionForeground
        font.family: Style.fontFamily
        font.pixelSize: Math.round(config.displayMapLabelFontSize * root.factor)
    }

    // Стрелка разворота карты в правом верхнем углу
    Rectangle {
        id: toggleButton

        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: root.padding
        anchors.topMargin: root.padding
            + Math.round((root.headerHeight - root.arrowSize) / 2)
        width: root.arrowSize
        height: root.arrowSize
        radius: 5
        color: toggleHover.hovered ? Theme.background : "transparent"

        Text {
            anchors.centerIn: parent
            text: root.expanded ? "expand_more" : "expand_less"
            color: Theme.selectionForeground
            font.family: Style.iconFamily
            font.pixelSize: Math.round(
                config.displayMapArrowIconSize * root.factor)
            font.variableAxes: ({
                "FILL": 0,
                "wght": 400,
                "GRAD": 0,
                "opsz": 24
            })
        }

        HoverHandler {
            id: toggleHover
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    Repeater {
        model: root.monitors

        Rectangle {
            id: tile

            required property var modelData

            readonly property var rect: root.tileRect(tile.modelData)
            readonly property bool isMain: root.mainMonitor !== null
                && root.mainMonitor.name === tile.modelData.name
            property real offsetX: 0
            property real offsetY: 0

            x: tile.rect.x + tile.offsetX
            y: tile.rect.y + tile.offsetY
            width: tile.rect.width
            height: tile.rect.height
            visible: root.expanded
            z: dragHandler.active ? 3 : 1
            radius: 5
            color: Theme.background
            border.width: tile.isMain
                ? Math.max(2, Math.round(2 * root.factor))
                : Math.max(1, Math.round(root.factor))
            border.color: tile.isMain
                ? Theme.accent
                : Theme.selectionForeground
            opacity: root.busy ? 0.7 : 1

            Text {
                anchors.centerIn: parent
                width: parent.width - Math.round(4 * root.factor)
                text: tile.modelData ? tile.modelData.name : ""
                color: Theme.foreground
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.displayMapNameFontSize * root.factor)
            }

            HoverHandler {
                cursorShape: !tile.isMain && root.monitors.length === 2
                    && !root.busy
                    ? Qt.OpenHandCursor
                    : Qt.ArrowCursor
            }

            DragHandler {
                id: dragHandler

                target: null
                enabled: !tile.isMain && root.monitors.length === 2
                    && !root.busy

                onActiveChanged: {
                    if (dragHandler.active) {
                        tile.offsetX = 0;
                        tile.offsetY = 0;
                        return;
                    }
                    root.finishDrag(tile, tile.modelData);
                }

                onTranslationChanged: {
                    if (!dragHandler.active)
                        return;
                    tile.offsetX = dragHandler.translation.x;
                    tile.offsetY = dragHandler.translation.y;
                }
            }
        }
    }

    Timer {
        id: pendingTimer

        interval: 1000
        repeat: false
        onTriggered: root.pendingPositions = ({})
    }

    Timer {
        id: normalizeTimer

        interval: 500
        repeat: false
        onTriggered: root.normalizeLayout()
    }
}
