// Геометрия главного бара. Значения в design-пикселях при 96 PPI.
// У вспомогательного бара будет свой конфиг, эти значения он не читает.
import QtQuick

QtObject {
    // Ширина пилюли
    readonly property int width: 235
    // Высота пилюли
    readonly property int height: 25
    // Отступ от верхнего края экрана
    readonly property int topMargin: 3
    // Скругление краёв
    readonly property int radius: 6
    // Внутренние отступы секций слева и справа
    readonly property int padding: 9
    // Промежуток между элементами внутри секции
    readonly property int contentGap: 10
    // Промежуток в правой секции: раскладка и Control Center ближе друг к другу
    readonly property int rightContentGap: 6

    // Диапазон workspace главного бара
    readonly property int workspaceFirst: 1
    readonly property int workspaceLast: 5

    // Значки правой секции (имена Material Symbols)
    readonly property string controlCenterGlyph: "tune"

    // Непрозрачность фона: 0 — прозрачный, 1 — сплошной
    readonly property real opacity: 0.97
    // Толщина обводки
    readonly property int borderWidth: 1
    // Непрозрачность обводки: 0 — прозрачная, 1 — сплошная
    readonly property real borderOpacity: 0.65
}
