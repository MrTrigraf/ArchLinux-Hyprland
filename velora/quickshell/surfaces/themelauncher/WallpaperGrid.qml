// Сетка обоев: превью, название, выбор, применение.
import QtQuick
import qs.theme

GridView {
    id: root

    property real factor: 1
    property int cardWidth: 150
    property int cardHeight: 92
    property int cardGap: 10
    property int cardRadius: 8
    property int labelHeight: 16
    property int labelGap: 4
    property int selectedIndex: 0
    property bool paneActive: true

    signal itemClicked(int index)
    signal itemActivated(int index)

    cellWidth: Math.round((cardWidth + cardGap) * factor)
    cellHeight: Math.round((cardHeight + labelHeight + labelGap + cardGap) * factor)
    clip: true

    delegate: Item {
        id: cell
        required property int index
        required property var modelData

        width: Math.round(root.cardWidth * root.factor)
        height: Math.round((root.cardHeight + root.labelHeight + root.labelGap) * root.factor)

        Rectangle {
            id: thumb
            width: parent.width
            height: Math.round(root.cardHeight * root.factor)
            radius: Math.round(root.cardRadius * root.factor)
            color: Theme.selectionBackground
            clip: true

            Image {
                anchors.fill: parent
                source: "file://" + cell.modelData
                sourceSize.width: Math.round(root.cardWidth * root.factor * 2)
                sourceSize.height: Math.round(root.cardHeight * root.factor * 2)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "transparent"
                border.width: cell.index === root.selectedIndex ? 2 : 1
                border.color: cell.index === root.selectedIndex
                    ? (root.paneActive ? Theme.accent : Theme.selectionForeground)
                    : Theme.selectionBackground
            }
        }

        Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: thumb.bottom
            anchors.topMargin: Math.round(root.labelGap * root.factor)
            height: Math.round(root.labelHeight * root.factor)
            text: cell.modelData.slice(cell.modelData.lastIndexOf("/") + 1)
            color: cell.index === root.selectedIndex ? Theme.accent : Theme.foreground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(10 * root.factor)
            elide: Text.ElideRight
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.itemClicked(cell.index)
            onDoubleClicked: root.itemActivated(cell.index)
        }
    }
}
