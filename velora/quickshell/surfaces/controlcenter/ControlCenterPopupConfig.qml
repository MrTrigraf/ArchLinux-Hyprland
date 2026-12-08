// Оформление попапа полного текста уведомления.
// Разделы Control Center открываются страницами внутри лаунчера.
// Значения в design-пикселях при 96 PPI.
import QtQuick

QtObject {
    // Размер окна попапа, общий для всех разделов
    readonly property int width: 310
    readonly property int height: 300
    readonly property int radius: 5
    readonly property real opacity: 0.97

    // Внутренние отступы и заголовок
    readonly property int padding: 10
    readonly property int headerHeight: 20
    readonly property int headerFontSize: 13
    readonly property int headerGap: 6

    // Кнопка закрытия
    readonly property int closeButtonSize: 18
    readonly property int closeIconSize: 12
    readonly property int closeButtonRadius: 5

    // Анимация открытия и закрытия
    readonly property int animationOpen: 140
    readonly property int animationClose: 120
    readonly property real scaleFrom: 0.96
}
