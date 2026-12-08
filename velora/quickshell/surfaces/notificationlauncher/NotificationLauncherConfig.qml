// Геометрия и оформление лаунчера уведомлений.
// Лаунчер сам является уведомлением: внутри нет отдельной карточки.
// Показывается одно уведомление; новое меняет текст внутри.
// Высота динамическая: по содержимому, но не больше maxHeight.
// Значения в design-пикселях при 96 PPI, множитель — factor из Metrics.
import QtQuick

QtObject {
    // ==== Окно уведомления ====
    readonly property int width: 300
    // Предел высоты: текст выше обрезается, тело уходит в elide
    readonly property int maxHeight: 80
    // Нижняя граница для пустого содержимого
    readonly property int minHeight: 44
    readonly property real opacity: 0.97
    readonly property int radius: 5

    // Внутренние отступы
    readonly property int padding: 12
    readonly property int gap: 6

    // ==== Содержимое ====
    readonly property int iconSize: 18
    readonly property int closeSize: 16
    readonly property int closeIconSize: 12
    readonly property int summaryFontSize: 12
    readonly property int bodyFontSize: 11
    // Предел строк тела; фактическое число считается от свободной высоты
    readonly property int bodyLines: 3
}
