// Лаунчер уведомлений внутри бара.
// Лаунчер сам является уведомлением: отдельной карточки внутри нет.
// Показывается одно уведомление; новое меняет текст на месте.
// Высота — по содержимому, не больше maxHeight из конфига.
// Наведение ставит таймер на паузу, уход начинает отсчёт заново.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.services.desktop
import qs.theme

Item {
    id: root

    property real factor: 1

    // Неактивный контент не должен ловить ввод
    enabled: NotificationLauncherState.opened

    NotificationLauncherConfig {
        id: config
    }

    readonly property int padPx: Math.round(config.padding * root.factor)
    readonly property int gapPx: Math.round(config.gap * root.factor)
    readonly property int iconPx: Math.round(config.iconSize * root.factor)
    readonly property int closePx: Math.round(config.closeSize * root.factor)
    readonly property int maxHeightPx: Math.round(config.maxHeight * root.factor)
    readonly property int bodyFontPx: Math.round(config.bodyFontSize * root.factor)
    readonly property int lineHeightPx: Math.ceil(root.bodyFontPx * 1.4)

    // Ширина текста: от значка до крестика. Не зависит от ширины окна,
    // поэтому перенос текста не меняется во время анимации.
    readonly property int textWidthPx: Math.round(config.width * root.factor)
        - root.padPx * 2 - root.iconPx - root.gapPx * 2 - root.closePx

    // Только одно уведомление: самое новое
    readonly property var notification: Notifications.current

    // Клик по карточке работает только при действии D-Bus по умолчанию
    readonly property bool actionable: root.notification !== null
        && Notifications.defaultActionOf(root.notification) !== null

    // Сколько строк тела влезает в предел высоты
    readonly property int bodyLines: {
        const reserved = root.padPx * 2 + summaryText.implicitHeight
            + Math.round(2 * root.factor);
        const budget = Math.max(0, root.maxHeightPx - reserved);
        const lines = Math.floor(budget / root.lineHeightPx);
        return Math.max(1, Math.min(config.bodyLines, lines));
    }

    implicitHeight: root.padPx * 2
        + Math.max(root.iconPx, textColumn.implicitHeight)
    implicitWidth: Math.round(config.width * root.factor)

    // Курсор внутри: таймер показа на паузе
    HoverHandler {
        id: cardHover

        onHoveredChanged: NotificationLauncherState.setHovered(hovered)
    }

    // Клик по карточке открывает приложение: действие D-Bus по умолчанию.
    // Отдельных кнопок действий в лаунчере нет.
    function activateCard() {
        if (!root.actionable)
            return;
        Notifications.activate(root.notification);
        NotificationLauncherState.close();
    }

    // Вся карточка кликабельна; крестик лежит выше и забирает свой клик
    MouseArea {
        id: cardClick

        anchors.fill: parent
        cursorShape: root.actionable
            ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.activateCard()
    }

    // Закрыть уведомление
    Item {
        id: closeButton

        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: root.padPx
        anchors.rightMargin: root.padPx
        width: root.closePx
        height: width

        Rectangle {
            anchors.fill: parent
            radius: 5
            color: closeHover.containsMouse
                ? Theme.selectionBackground : "transparent"
        }

        Text {
            anchors.centerIn: parent
            text: "close"
            color: closeHover.containsMouse
                ? Theme.foreground : Theme.selectionForeground
            font.family: Style.iconFamily
            font.pixelSize: Math.round(config.closeIconSize * root.factor)
        }

        MouseArea {
            id: closeHover

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            // Левый клик сворачивает лаунчер, уведомление остаётся.
            // Правый клик удаляет уведомление полностью.
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    if (root.notification !== null)
                        root.notification.dismiss();
                    return;
                }
                NotificationLauncherState.close();
            }
        }
    }

    IconImage {
        id: appIcon

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: root.padPx
        anchors.leftMargin: root.padPx
        width: root.iconPx
        height: width
        asynchronous: true
        source: {
            if (root.notification === null)
                return "";
            return Notifications.iconSource(root.notification);
        }
    }

    // Текст: колонка под заголовком, справа от значка
    Column {
        id: textColumn

        x: root.padPx + root.iconPx + root.gapPx
        y: root.padPx
        width: root.textWidthPx
        spacing: Math.round(2 * root.factor)

        Text {
            id: summaryText

            width: parent.width
            text: root.notification !== null ? root.notification.summary : ""
            color: Notifications.colorForGroup(Notifications.currentGroup)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.summaryFontSize * root.factor)
            font.bold: true
        }

        Text {
            id: bodyText

            width: parent.width
            text: root.notification !== null ? root.notification.body : ""
            visible: text !== ""
            color: Theme.selectionForeground
            // Wrap, а не WordWrap: длинное слово без пробелов тоже переносится
            wrapMode: Text.Wrap
            maximumLineCount: root.bodyLines
            elide: Text.ElideRight
            font.family: Style.fontFamily
            font.pixelSize: root.bodyFontPx
        }
    }
}
