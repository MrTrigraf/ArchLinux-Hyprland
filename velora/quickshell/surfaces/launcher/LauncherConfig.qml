// Настройки окна обоев и тем. Значения в design-пикселях при 96 PPI.
import QtQuick

QtObject {
    // Окно
    readonly property int width: 340
    readonly property int height: 318
    // Верхняя точка совпадает с баром
    readonly property int topMargin: 3
    readonly property int radius: 12
    readonly property real opacity: 0.97
    readonly property int padding: 14
    readonly property int gap: 12

    // Поисковая строка
    readonly property int searchHeight: 15
    readonly property int searchIconSize: 15
    readonly property int searchFontSize: 14

    // Полоска вкладок
    readonly property int tabsWidth: 72
    readonly property int tabIconSize: 25
    readonly property int tabFontSize: 11
    readonly property int tabGap: 10
    readonly property int tabRadius: 4

    // Сетка обоев и тем
    readonly property int cardWidth: 230
    readonly property int cardHeight: 92
    readonly property int cardGap: 10
    readonly property int cardRadius: 4
    readonly property int labelHeight: 16
    readonly property int labelGap: 4

    // Анимация: закрытие быстрее открытия
    readonly property int openDuration: 200
    readonly property int closeDuration: 120
    readonly property int animationDuration: 200
}
