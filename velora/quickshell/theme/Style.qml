// Design-токены, общие для всего интерфейса.
// Геометрия конкретного бара лежит в его собственном конфиге:
// surfaces/bar/MainBarConfig.qml, далее surfaces/bar/AuxiliaryBarConfig.qml.
// Значения — в design-пикселях при 96 PPI.
pragma Singleton

import Quickshell

Singleton {
    // Семейство шрифта интерфейса
    readonly property string fontFamily: "JetBrains Mono"

    // Семейство значков Material Symbols
    readonly property string iconFamily: "Material Symbols Rounded"

    // Базовый размер текста
    readonly property int fontSize: 14

    // Базовый размер значков
    readonly property int iconSize: 16
}
