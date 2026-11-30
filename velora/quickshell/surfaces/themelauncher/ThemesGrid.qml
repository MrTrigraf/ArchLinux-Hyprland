// Сетка тем: имя и восемь цветных треугольников палитры, как в fastfetch.
import QtQuick
import Quickshell.Io
import qs.theme

GridView {
    id: root

    property real factor: 1
    property int cardWidth: 150
    property int cardHeight: 92
    property int cardGap: 10
    property int cardRadius: 8
    property int selectedIndex: 0
    property bool paneActive: true

    signal itemClicked(int index)
    signal itemActivated(int index)

    cellWidth: Math.round((cardWidth + cardGap) * factor)
    cellHeight: Math.round((cardHeight + cardGap) * factor)
    clip: true

    function paletteOf(text) {
        const colors = {};
        let bg = "#1e1e1e";
        let accent = "#888888";
        let accentKey = null;
        let wallpaper = "";
        const lines = text.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line)
                continue;
            const meta = line.match(/^##\s*accent\s*=\s*(\w+)$/);
            if (meta) {
                accentKey = meta[1];
                continue;
            }
            const wall = line.match(/^##\s*wallpaper\s*=\s*(.+)$/);
            if (wall) {
                wallpaper = wall[1].trim();
                continue;
            }
            const m = line.match(/^(\w+)\s+(#[0-9a-fA-F]{6})$/);
            if (!m)
                continue;
            colors[m[1]] = m[2];
            if (m[1] === "background")
                bg = m[2];
        }
        if (accentKey && colors[accentKey])
            accent = colors[accentKey];

        const row = [];
        for (let i = 0; i < 8; i++) {
            const key = "color" + i;
            row.push(colors[key] ? colors[key] : accent);
        }
        return { background: bg, accent: accent, colors: row, wallpaper: wallpaper };
    }

    delegate: Item {
        id: cell
        required property int index
        required property var modelData

        width: Math.round(root.cardWidth * root.factor)
        height: Math.round(root.cardHeight * root.factor)

        readonly property var palette: file.loaded ? root.paletteOf(file.text()) : null

        FileView {
            id: file
            path: cell.modelData.dir + "/theme.conf"
        }

        Rectangle {
            anchors.fill: parent
            radius: Math.round(root.cardRadius * root.factor)
            color: cell.palette ? cell.palette.background : Theme.background
            clip: true

            Image {
                anchors.fill: parent
                visible: cell.palette && cell.palette.wallpaper !== ""
                source: cell.palette && cell.palette.wallpaper !== ""
                    ? "file://" + cell.modelData.dir + "/wallpapers/" + cell.palette.wallpaper
                    : ""
                sourceSize.width: Math.round(root.cardWidth * root.factor * 2)
                sourceSize.height: Math.round(root.cardHeight * root.factor * 2)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
            }

            // Затемнение поверх обоев, чтобы читались имя и цвета
            Rectangle {
                anchors.fill: parent
                visible: cell.palette && cell.palette.wallpaper !== ""
                color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b, 0.45)
            }

            Text {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Math.round(8 * root.factor)
                text: cell.modelData.name
                color: Theme.foreground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(12 * root.factor)
                elide: Text.ElideRight
            }

            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: Math.round(8 * root.factor)
                spacing: Math.round(2 * root.factor)

                Repeater {
                    model: cell.palette ? cell.palette.colors : []

                    Text {
                        required property var modelData
                        text: "\u25cf"
                        color: modelData
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(18 * root.factor)
                    }
                }
            }

            // Рамка выбора рисуется поверх содержимого
            Rectangle {
                anchors.fill: parent
                radius: Math.round(root.cardRadius * root.factor)
                color: "transparent"
                border.width: cell.index === root.selectedIndex ? 2 : 1
                border.color: cell.index === root.selectedIndex
                    ? (root.paneActive ? Theme.accent : Theme.selectionForeground)
                    : Theme.selectionBackground
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.itemClicked(cell.index)
            onDoubleClicked: root.itemActivated(cell.index)
        }
    }
}
