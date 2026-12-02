// Кнопка-блок Control Center: круглый значок слева, название и подпись справа.
// Пока только внешний вид: сигнал clicked есть, действий нет.
import QtQuick
import qs.theme

Item {
    id: root

    property real factor: 1

    // Имя глифа Material Symbols
    property string glyph: ""
    property string title: ""
    property string subtitle: ""

    // Недоступный блок сереет и не реагирует на мышь
    property bool available: true
    property real disabledOpacity: 0.45

    // Круглая подложка значка. Прозрачная — значок рисуется как есть.
    property color badgeColor: "transparent"
    property color badgeGlyphColor: Theme.foreground

    // Маленький значок-индикатор в углу подложки
    property bool badgeOverlay: false
    property string badgeOverlayGlyph: "shield_lock"

    property int radius: 10
    property int padding: 8
    property int badgeSize: 28
    property int iconSize: 15
    property int iconGap: 8
    property int titleFontSize: 11
    property int subtitleFontSize: 9

    signal clicked()

    opacity: root.available ? 1 : root.disabledOpacity

    Rectangle {
        anchors.fill: parent
        radius: Math.round(root.radius * root.factor)
        color: hover.hovered && root.available
            ? Qt.lighter(Theme.selectionBackground, 1.15)
            : Theme.selectionBackground

        Behavior on color {
            ColorAnimation { duration: Style.animation(120) }
        }
    }

    Rectangle {
        id: badge

        anchors.left: parent.left
        anchors.leftMargin: Math.round(root.padding * root.factor)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(root.badgeSize * root.factor)
        height: width
        radius: width / 2
        color: root.badgeColor
    }

    Text {
        id: icon

        anchors.centerIn: badge
        text: root.glyph
        color: root.badgeGlyphColor
        font.family: Style.iconFamily
        font.pixelSize: Math.round(root.iconSize * root.factor)
        font.variableAxes: ({
            "FILL": 0,
            "wght": 400,
            "GRAD": 0,
            "opsz": 24
        })
    }

    // Индикатор в правом верхнем углу блока
    Rectangle {
        visible: root.badgeOverlay
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: Math.round(5 * root.factor)
        anchors.topMargin: Math.round(4 * root.factor)
        width: Math.round(11 * root.factor)
        height: width
        radius: width / 2
        color: Theme.background
        border.width: Math.round(root.factor)
        border.color: Theme.accent

        Text {
            anchors.centerIn: parent
            text: root.badgeOverlayGlyph
            color: Theme.accent
            font.family: Style.iconFamily
            font.pixelSize: Math.round(7 * root.factor)
            font.variableAxes: ({
                "FILL": 0,
                "wght": 400,
                "GRAD": 0,
                "opsz": 24
            })
        }
    }

    Column {
        anchors.left: badge.right
        anchors.leftMargin: Math.round(root.iconGap * root.factor)
        anchors.right: parent.right
        anchors.rightMargin: Math.round(root.padding * root.factor)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(1 * root.factor)

        Text {
            width: parent.width
            text: root.title
            color: Theme.foreground
            elide: Text.ElideRight
            font.family: Style.fontFamily
            font.pixelSize: Math.round(root.titleFontSize * root.factor)
        }

        Text {
            width: parent.width
            visible: root.subtitle !== ""
            text: root.subtitle
            color: Theme.selectionForeground
            elide: Text.ElideRight
            font.family: Style.fontFamily
            font.pixelSize: Math.round(root.subtitleFontSize * root.factor)
        }
    }

    HoverHandler {
        id: hover
        enabled: root.available
        cursorShape: Qt.PointingHandCursor
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.available
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}
