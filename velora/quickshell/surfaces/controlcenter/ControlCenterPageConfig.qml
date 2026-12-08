// Оформление страницы раздела внутри Control Center.
// Раздел занимает всё окно лаунчера, попапа больше нет.
// Значения в design-пикселях при 96 PPI.
import QtQuick

QtObject {
    // Внутренние отступы страницы
    readonly property int padding: 10

    // Шапка: стрелка назад слева, заголовок по центру
    readonly property int headerHeight: 20
    readonly property int headerFontSize: 13
    readonly property int headerGap: 6
    readonly property int backButtonSize: 20
    readonly property int backButtonRadius: 5
    readonly property int backIconSize: 14

    // Анимация страницы: выезд справа и возврат
    readonly property int animationOpen: 140
    readonly property int animationClose: 120
}
