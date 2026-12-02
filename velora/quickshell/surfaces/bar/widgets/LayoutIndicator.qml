// Индикатор текущей раскладки: EN, RU.
import QtQuick
import qs.services.compositor
import qs.theme

Text {
    id: root

    // Множитель размера экрана
    property real factor: 1

    // Размер текста в design-пикселях при 96 PPI
    readonly property int fontSize: 15

    text: KeyboardLayout.shortName
    color: Theme.foreground
    font.family: Style.fontFamily
    font.pixelSize: Math.round(fontSize * factor)
}
