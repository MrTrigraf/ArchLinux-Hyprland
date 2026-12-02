// Кнопка Arch слева. Сейчас только сигнал clicked:
// попап подключим отдельным шагом.
import QtQuick
import qs.theme

Item {
    id: root

    // Множитель размера экрана, передаёт секция
    property real factor: 1

    // Размер значка в design-пикселях при 96 PPI
    readonly property int iconSize: 15

    signal clicked()

    implicitWidth: Math.round(iconSize * factor)
    implicitHeight: Math.round(iconSize * factor)

    Text {
        anchors.centerIn: parent
        text: "\uf303" // nf-linux-archlinux
        font.family: "Symbols Nerd Font"
        font.pixelSize: Math.round(root.iconSize * root.factor)
        color: Theme.foreground
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
