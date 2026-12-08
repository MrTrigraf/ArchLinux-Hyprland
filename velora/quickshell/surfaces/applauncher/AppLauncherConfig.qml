// Геометрия окна лаунчера приложений и файлов.
// Общие отступы, поиск, вкладки и анимация — в theme/Style.qml.
import QtQuick

QtObject {
    // Строки списка
    readonly property int rowHeight: 24
    readonly property int rowGap: 2
    readonly property int rowRadius: 5
    readonly property int rowIconSize: 22
    readonly property int rowFontSize: 15
    // Размер многоточия в строке входа в дерево файлов
    readonly property int addIconSize: 20
    readonly property int separatorHeight: 12
}
