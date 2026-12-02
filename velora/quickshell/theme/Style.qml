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
    readonly property int fontSize: 15

    // Базовый размер значков
    readonly property int iconSize: 15

    // ==== Общие отступы бара и раскрытых окон ====
    // Один источник: смена значения меняет бар и оба лаунчера
    readonly property int topMargin: 4
    readonly property int borderWidth: 1
    readonly property real borderOpacity: 0.65

    // Исходное состояние бара: из него раскрываются окна
    readonly property int barWidth: 235
    readonly property int barHeight: 25
    readonly property real barOpacity: 0.93
    readonly property int barRadius: 6

    // ==== Раскрытое окно: обои/темы и лаунчер ====
    readonly property int windowWidth: 340
    readonly property int windowHeight: 318
    readonly property int windowRadius: 12
    readonly property real windowOpacity: 0.97
    readonly property int windowPadding: 14
    readonly property int windowGap: 12

    // Общие длительности анимации раскрытия и закрытия
    readonly property int animationOpen: 150
    readonly property int animationClose: 150

    // Анимации интерфейса. Игровой режим выключает их полностью.
    property bool animationsEnabled: true

    // Длительность анимации с учётом игрового режима
    function animation(ms) {
        return animationsEnabled ? ms : 0;
    }

    // ==== Поисковая строка обоих окон ====
    readonly property int searchHeight: 15
    readonly property int searchIconSize: 15
    readonly property int searchFontSize: 14

    // ==== Полоска вкладок обоих окон ====
    readonly property int tabsWidth: 72
    readonly property int tabIconSize: 25
    readonly property int tabFontSize: 11
    readonly property int tabGap: 10
    readonly property int tabRadius: 4
}
