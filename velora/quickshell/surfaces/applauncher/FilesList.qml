// Список закреплённых файлов и папок. Последняя строка — многоточие:
// вход в дерево файлов для выбора и закрепления.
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
    property int addIconSize: 22

    signal itemClicked(int index)
    signal itemActivated(int index)
    signal addRequested()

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
        height: Math.round(root.rowHeight * root.factor)

        Rectangle {
            anchors.fill: parent
            radius: Math.round(root.rowRadius * root.factor)
            color: cell.index === root.selectedIndex && root.paneActive
                ? Theme.selectionBackground
                : "transparent"
        }

        IconImage {
            id: rowIcon
            visible: cell.modelData.kind !== "add"
            anchors.left: parent.left
            anchors.leftMargin: Math.round(6 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(root.rowIconSize * root.factor)
            height: width
            source: cell.modelData.dir
                ? Quickshell.iconPath("folder", "folder")
                : Quickshell.iconPath("text-x-generic", "text-x-generic")
            asynchronous: true
        }

        // Многоточие: значок шрифта Material Symbols, размер в addIconSize
        Text {
            visible: cell.modelData.kind === "add"
            anchors.left: parent.left
            anchors.leftMargin: Math.round(6 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Math.round(5 * root.factor)
            width: Math.round(root.addIconSize * root.factor)
            text: "more_horiz"
            color: cell.index === root.selectedIndex && root.paneActive
                ? Theme.accent : Theme.foreground
            font.family: Style.iconFamily
            font.pixelSize: Math.round(root.addIconSize * root.factor)
            font.variableAxes: ({ "FILL": 0, "wght": 400, "GRAD": 0, "opsz": 24 })
        }

        Text {
            visible: cell.modelData.kind !== "add"
            anchors.left: rowIcon.right
            anchors.leftMargin: Math.round(8 * root.factor)
            anchors.right: parent.right
            anchors.rightMargin: Math.round(8 * root.factor)
            anchors.verticalCenter: parent.verticalCenter
            text: cell.modelData.kind === "add" ? "" : cell.modelData.name
            color: cell.index === root.selectedIndex && root.paneActive
                ? Theme.accent
                : Theme.foreground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(root.rowFontSize * root.factor)
            elide: Text.ElideRight
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (cell.modelData.kind === "add")
                    root.addRequested();
                else
                    root.itemClicked(cell.index);
            }
            onDoubleClicked: {
                if (cell.modelData.kind !== "add")
                    root.itemActivated(cell.index);
            }
        }
    }
}
