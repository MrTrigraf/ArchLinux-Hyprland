// Общая поверхность лаунчеров: бар и раскрытое окно.
// Одна анимация ширины, высоты, скругления и прозрачности для всех лаунчеров.
import QtQuick
import qs.theme

Rectangle {
    id: root

    // Открыто ли окно
    property bool opened: false

    // Скрывать поверхность в закрытом состоянии (отдельное окно лаунчера)
    property bool hideWhenClosed: false

    // Закрытое состояние — размеры бара
    property int closedWidth: 0
    property int closedHeight: 0
    property int closedRadius: 0
    property real closedOpacity: 1
    property color closedColor: "transparent"

    // Открытое состояние — размеры окна
    property int openWidth: 0
    property int openHeight: 0
    property int openRadius: 0
    property real openOpacity: 1
    property color openColor: "transparent"

    // Рамка
    property int borderWidthPx: 1
    property color borderColor: "transparent"
    property real borderAlpha: 1

    width: root.opened ? root.openWidth : root.closedWidth
    height: root.opened ? root.openHeight : root.closedHeight
    radius: root.opened ? root.openRadius : root.closedRadius

    readonly property color currentColor: root.opened ? root.openColor : root.closedColor
    color: Qt.rgba(
        root.currentColor.r,
        root.currentColor.g,
        root.currentColor.b,
        root.opened ? root.openOpacity : root.closedOpacity)

    border.width: root.borderWidthPx
    border.color: Qt.rgba(
        root.borderColor.r,
        root.borderColor.g,
        root.borderColor.b,
        root.borderAlpha)

    clip: true

    // Прогресс: держит поверхность видимой и фокус до конца закрытия
    property real phase: root.opened ? 1 : 0

    Behavior on phase {
        NumberAnimation {
            duration: Style.animation(root.opened ? Style.animationOpen : Style.animationClose)
            easing.type: root.opened ? Easing.OutCubic : Easing.InCubic
        }
    }

    readonly property bool active: root.opened || root.phase > 0.001

    visible: !root.hideWhenClosed || root.active

    Behavior on width {
        NumberAnimation {
            duration: Style.animation(root.opened ? Style.animationOpen : Style.animationClose)
            easing.type: root.opened ? Easing.OutCubic : Easing.InCubic
        }
    }

    Behavior on height {
        NumberAnimation {
            duration: Style.animation(root.opened ? Style.animationOpen : Style.animationClose)
            easing.type: root.opened ? Easing.OutCubic : Easing.InCubic
        }
    }

    Behavior on radius {
        NumberAnimation {
            duration: Style.animation(root.opened ? Style.animationOpen : Style.animationClose)
            easing.type: Easing.OutCubic
        }
    }
}
