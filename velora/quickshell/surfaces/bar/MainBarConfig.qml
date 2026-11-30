// Геометрия главного бара. Значения в design-пикселях при 96 PPI.
// Общие отступы, рамка и скругление — в theme/Style.qml.
import QtQuick
import qs.theme

QtObject {
    // Ширина пилюли
    readonly property int width: Style.barWidth
    // Высота пилюли
    readonly property int height: Style.barHeight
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
    readonly property real opacity: Style.barOpacity
}
