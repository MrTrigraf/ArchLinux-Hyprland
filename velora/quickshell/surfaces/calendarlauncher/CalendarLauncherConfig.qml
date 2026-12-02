// Геометрия и оформление окна календаря.
// Собственные значения, не связаны с окнами обоев/тем и лаунчером приложений.
// Значения в design-пикселях при 96 PPI.
import QtQuick

QtObject {
    // Окно календаря
    readonly property int width: 234
    readonly property int height: 210
    readonly property real opacity: 0.97
    readonly property int radius: 10

    // Внутренние отступы
    readonly property int padding: 8
    readonly property int gap: 5

    // Часы и строка даты
    readonly property int clockFontSize: 24
    readonly property int dateFontSize: 14

    // Заголовок месяца и кнопки листания
    readonly property int monthFontSize: 11
    readonly property int navIconSize: 11
    readonly property int navGap: 5

    // Заголовок дней недели и сетка месяца
    readonly property int weekHeaderFontSize: 8
    readonly property int dayFontSize: 10
    readonly property int dayCellWidth: 27
    readonly property int dayCellHeight: 14
    readonly property int dayGap: 2
    readonly property int dayRadius: 3
}
