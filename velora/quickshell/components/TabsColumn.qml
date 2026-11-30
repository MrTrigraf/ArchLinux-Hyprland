// Левая полоска с двумя вертикальными вкладками: Walls и Themes.
import QtQuick
import qs.theme

Item {
    id: root

    property real factor: 1
    property int iconSize: 20
    property int fontSize: 11
    property int tabGap: 10
    property int radius: 8

    property int activeTab: 0
    property int cursorTab: 0
    property bool paneActive: true

    // Набор вкладок: задаётся снаружи (Walls/Themes или Apps/Files)
    property var tabs: [
        { icon: "wallpaper", label: "Walls" },
        { icon: "palette", label: "Themes" }
    ]

    signal tabClicked(int index)

    Column {
        anchors.fill: parent
        spacing: Math.round(root.tabGap * root.factor)

        Repeater {
            model: root.tabs

            Rectangle {
                id: tab
                required property int index
                required property var modelData

                width: root.width
                height: Math.round(64 * root.factor)
                radius: Math.round(root.radius * root.factor)
                color: index === root.activeTab
                    ? Theme.selectionBackground
                    : (index === root.cursorTab ? Theme.color0 : "transparent")
                border.width: index === root.cursorTab && root.paneActive ? 1 : 0
                border.color: Theme.accent

                Column {
                    anchors.centerIn: parent
                    spacing: Math.round(4 * root.factor)

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tab.modelData.icon
                        color: tab.index === root.activeTab ? Theme.accent : Theme.foreground
                        font.family: Style.iconFamily
                        font.pixelSize: Math.round(root.iconSize * root.factor)
                        font.variableAxes: ({ "FILL": 0, "wght": 400, "GRAD": 0, "opsz": 24 })
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tab.modelData.label
                        color: tab.index === root.activeTab ? Theme.accent : Theme.foreground
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(root.fontSize * root.factor)
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.tabClicked(tab.index)
                    onDoubleClicked: root.tabClicked(tab.index)
                }
            }
        }
    }
}
