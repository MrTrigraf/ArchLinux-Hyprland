// Часы главного бара: только время, формат ЧЧ:ММ.
// Клик открывает окно календаря.
import QtQuick
import Quickshell
import qs.theme

Text {
    id: clock

    // Множитель размера экрана, передаёт секция
    property real factor: 1

    // Размер текста в design-пикселях при 96 PPI
    readonly property int fontSize: 15

    signal clicked()

    font.family: Style.fontFamily
    font.pixelSize: Math.round(fontSize * factor)
    color: Theme.foreground

    text: Qt.formatDateTime(systemClock.date, "HH:mm")

    // Моноширинный шрифт: двоеточие стоит ровно в центре строки
    SystemClock {
        id: systemClock
        precision: SystemClock.Minutes
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: clock.clicked()
    }
}
