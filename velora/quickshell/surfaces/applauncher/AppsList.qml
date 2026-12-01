// Список приложений: недавние, разделитель, затем все по алфавиту.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.theme

ListView {
    id: root

    property real factor: 1
    property var rows: []
    property int selectedIndex: 0
    property bool paneActive: true
    property int rowHeight: 24
    property int rowGap: 2
    property int rowRadius: 4
    property int rowIconSize: 15
    property int rowFontSize: 13
    property int separatorHeight: 12

    signal itemClicked(int index)
    signal itemActivated(int index)

    clip: true
    cacheBuffer: 0
    model: root.rows
    spacing: Math.round(root.rowGap * root.factor)

    onSelectedIndexChanged: Qt.callLater(function () {
        if (root.selectedIndex >= 0 && root.selectedIndex < root.count)
            root.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    })

    delegate: Item {
        id: cell

        required property int index
        required property var modelData

        width: ListView.view.width
        height: modelData.kind === "sep"
            ? Math.round(root.separatorHeight * root.factor)
            : Math.round(root.rowHeight * root.factor)

        // Разделитель между недавними и полным списком
        Rectangle {
            visible: cell.modelData.kind === "sep"
            anchors.centerIn: parent
            width: parent.width - Math.round(8 * root.factor)
            height: 1
            color: Theme.selectionBackground
        }

        Rectangle {
            visible: cell.modelData.kind === "app"
            anchors.fill: parent
            radius: Math.round(root.rowRadius * root.factor)
            color: cell.index === root.selectedIndex && root.paneActive
                ? Theme.selectionBackground
                : "transparent"
        }

        IconImage {
            id: appIcon
            visible: cell.modelData.kind === "app"
            anchors.left: parent.left
            anchors.leftMargin: Math.round(6 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(root.rowIconSize * root.factor)
            height: width
            source: cell.modelData.kind === "app"
                ? Quickshell.iconPath(cell.modelData.item.icon, "application-x-executable")
                : ""
            asynchronous: true
        }

        Text {
            visible: cell.modelData.kind === "app"
            anchors.left: appIcon.right
            anchors.leftMargin: Math.round(8 * root.factor)
            anchors.right: parent.right
            anchors.rightMargin: Math.round(6 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            text: cell.modelData.kind === "app" ? cell.modelData.item.name : ""
            color: cell.index === root.selectedIndex && root.paneActive
                ? Theme.accent
                : Theme.foreground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(root.rowFontSize * root.factor)
            elide: Text.ElideRight
        }

        MouseArea {
            anchors.fill: parent
            enabled: cell.modelData.kind === "app"
            cursorShape: Qt.PointingHandCursor
            onClicked: root.itemClicked(cell.index)
            onDoubleClicked: root.itemActivated(cell.index)
        }
    }
}
