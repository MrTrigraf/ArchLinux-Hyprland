// Содержимое попапа одного уведомления.
// Шапка: значок, заголовок, приложение и группа.
// Ниже полный текст с прокруткой, без полосы прокрутки.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services.desktop
import qs.theme

Item {
    id: root

    property real factor: 1
    property var item: null

    ControlCenterConfig {
        id: config
    }

    readonly property var entry: root.item
    readonly property int group: root.entry === null
        || root.entry === undefined
        ? Notifications.groupSimple
        : Notifications.groupFor(root.entry)
    readonly property color groupColor: Notifications.colorForGroup(root.group)

    // Шапка: значок и заголовок. Высота растёт, если название переносится
    // на вторую строку, и не выходит за пределы попапа.
    Item {
        id: header

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.max(
            Math.round(config.notificationPopupHeaderHeight * root.factor),
            headerText.implicitHeight)

        IconImage {
            id: headerIcon

            anchors.left: parent.left
            anchors.top: parent.top
            width: Math.round(config.notificationPopupIconSize * root.factor)
            height: width
            asynchronous: true
            source: {
                if (root.entry === null || root.entry === undefined)
                    return "";
                return Notifications.iconSource(root.entry);
            }
        }

        Column {
            id: headerText

            anchors.left: headerIcon.right
            anchors.leftMargin: Math.round(6 * root.factor)
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: Math.round(1 * root.factor)

            Text {
                width: parent.width
                text: root.entry !== null && root.entry !== undefined
                    ? root.entry.summary : ""
                color: root.groupColor
                textFormat: Text.PlainText
                // Wrap, как в теле: длинное название переносится, а не режется
                wrapMode: Text.Wrap
                font.family: Style.fontFamily
                font.bold: true
                font.pixelSize: Math.round(
                    config.notificationPopupTitleFontSize * root.factor)
            }

            Text {
                width: parent.width
                text: {
                    const app = root.entry !== null && root.entry !== undefined
                        ? (root.entry.appName || "") : "";
                    const label = Notifications.groupName(root.group);
                    return app !== "" ? app + " · " + label : label;
                }
                color: Theme.selectionForeground
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
                font.family: Style.fontFamily
                font.pixelSize: Math.round(
                    config.notificationPopupMetaFontSize * root.factor)
            }
        }
    }

    // Полный текст: прокрутка без полосы
    Flickable {
        id: bodyScroll

        anchors.top: header.bottom
        anchors.topMargin: Math.round(4 * root.factor)
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentWidth: width
        contentHeight: bodyText.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        // Прокрутка только колесом и тачпадом: встроенную инерцию
        // выключаем, чтобы колесо не уходило на прокрутку Control Center
        interactive: false

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

            onWheel: (event) => {
                const delta = event.pixelDelta.y !== 0
                    ? event.pixelDelta.y : event.angleDelta.y;
                const maxY = Math.max(0,
                    bodyScroll.contentHeight - bodyScroll.height);
                bodyScroll.contentY = Math.max(0,
                    Math.min(maxY, bodyScroll.contentY - delta));
                event.accepted = true;
            }
        }

        Text {
            id: bodyText

            width: bodyScroll.width
            text: root.entry !== null && root.entry !== undefined
                ? root.entry.body : ""
            color: Theme.foreground
            // Wrap, а не WordWrap: длинное слово без пробелов тоже переносится
            wrapMode: Text.Wrap
            font.family: Style.fontFamily
            font.pixelSize: Math.round(
                config.notificationPopupBodyFontSize * root.factor)
        }
    }
}
