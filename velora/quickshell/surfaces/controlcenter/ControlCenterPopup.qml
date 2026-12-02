// Общий попап Control Center: фон, заголовок, кнопка закрытия, анимация.
// Наполнение передаётся дочерними элементами.
import QtQuick
import qs.theme

Item {
    id: root

    // Множитель размера экрана
    property real factor: 1

    // Открыт ли попап
    property bool opened: false

    // Заголовок. Пустая строка скрывает его.
    property string title: ""

    signal closeRequested()

    // Содержимое попапа
    default property alias content: contentArea.data

    ControlCenterPopupConfig {
        id: config
    }

    readonly property int padding: Math.round(config.padding * root.factor)
    readonly property int headerHeight: Math.round(config.headerHeight * root.factor)
    readonly property int closeButtonSize: Math.round(config.closeButtonSize * root.factor)
    readonly property color baseColor: Qt.darker(Theme.background, 1.3)

    implicitWidth: Math.round(config.width * root.factor)
    implicitHeight: Math.round(config.height * root.factor)
    width: implicitWidth
    height: implicitHeight

    // Фаза анимации: 1 открыт, 0 закрыт
    property real phase: root.opened ? 1 : 0
    readonly property bool active: root.opened || root.phase > 0.001

    visible: root.active
    enabled: root.opened
    opacity: root.phase
    scale: config.scaleFrom + (1 - config.scaleFrom) * root.phase
    transformOrigin: Item.Center

    Behavior on phase {
        NumberAnimation {
            duration: Style.animation(root.opened
                ? config.animationOpen : config.animationClose)
            easing.type: root.opened ? Easing.OutCubic : Easing.InCubic
        }
    }

    Rectangle {
        id: panel

        anchors.fill: parent
        radius: Math.round(config.radius * root.factor)
        color: Qt.rgba(root.baseColor.r, root.baseColor.g, root.baseColor.b,
            config.opacity)
        border.width: Math.round(root.factor)
        border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b,
            Style.borderOpacity)
    }

    // Клики по пустым местам попапа не доходят до фона
    MouseArea {
        anchors.fill: parent
        onClicked: {}
    }

    Text {
        id: titleText

        anchors.top: parent.top
        anchors.topMargin: root.padding
        anchors.left: parent.left
        anchors.right: closeButton.left
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        height: root.headerHeight
        visible: root.title !== ""
        text: root.title
        color: Theme.foreground
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        font.family: Style.fontFamily
        font.pixelSize: Math.round(config.headerFontSize * root.factor)
    }

    // Готовая кнопка закрытия мышью
    Rectangle {
        id: closeButton

        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: root.padding
        anchors.rightMargin: root.padding
        width: root.closeButtonSize
        height: width
        radius: Math.round(config.closeButtonRadius * root.factor)
        color: closeHover.hovered ? Theme.accent : Theme.selectionBackground

        Behavior on color {
            ColorAnimation { duration: Style.animation(120) }
        }

        Text {
            anchors.centerIn: parent
            text: "close"
            color: closeHover.hovered ? Theme.background : Theme.selectionForeground
            font.family: Style.iconFamily
            font.pixelSize: Math.round(config.closeIconSize * root.factor)
            font.variableAxes: ({
                "FILL": 0,
                "wght": 400,
                "GRAD": 0,
                "opsz": 24
            })
        }

        HoverHandler {
            id: closeHover
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closeRequested()
        }
    }

    Item {
        id: contentArea

        anchors.top: titleText.visible ? titleText.bottom : parent.top
        anchors.topMargin: titleText.visible
            ? Math.round(config.headerGap * root.factor)
            : root.padding
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        anchors.bottomMargin: root.padding
    }
}
