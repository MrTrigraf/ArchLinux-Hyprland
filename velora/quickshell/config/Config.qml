// Статические настройки оболочки. Смена темы этот файл не трогает.
pragma Singleton

import Quickshell

Singleton {
    // База масштабирования: 96 PPI, как в CSS
    readonly property real designPpi: 96

    // Значения масштаба для менеджера мониторов
    readonly property var scaleValues: [1.0, 1.25, 1.5, 1.75, 2.0]

    // Переопределение диагонали по имени монитора, в дюймах:
    // "HDMI-A-1": 27.0
    readonly property var diagonalOverrides: ({})
}
