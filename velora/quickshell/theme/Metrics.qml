// Пересчёт design-пикселей в размеры экрана.
// Не singleton: каждый бар получает свой экземпляр на свой экран.
//
// Источник плотности — физический размер панели из Hyprland IPC.
// ShellScreen.logicalPixelDensity на Wayland отдаёт фиктивные 96 DPI.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

QtObject {
    id: metrics

    required property ShellScreen screen

    // Монитор Hyprland для этого экрана.
    // Чтение monitors.values делает биндинг реактивным к появлению мониторов.
    readonly property var monitor: {
        const list = Hyprland.monitors.values;
        if (list.length === 0)
            return null;
        return Hyprland.monitorFor(metrics.screen);
    }

    // Сырой объект hyprctl monitors -j.
    // Обновляется только после Hyprland.refreshMonitors().
    readonly property var ipc: metrics.monitor ? metrics.monitor.lastIpcObject : null

    readonly property real physicalWidth: {
        return metrics.ipc && metrics.ipc.physicalWidth > 0
            ? metrics.ipc.physicalWidth : 0;
    }
    readonly property real physicalHeight: {
        return metrics.ipc && metrics.ipc.physicalHeight > 0
            ? metrics.ipc.physicalHeight : 0;
    }

    // Готовность данных Hyprland: до неё бар скрыт, чтобы не было
    // промежуточного размера с factor = 1
    readonly property bool dataReady: physicalWidth > 0 && physicalHeight > 0

    // Логических пикселей на design-пиксель.
    readonly property real factor: {
        // Экран отключён: объект стал недействительным
        if (!metrics.screen)
            return 1.0;

        const minDensity = 1.5;
        const maxDensity = 15;

        // 1. Физический размер панели из Hyprland IPC
        if (metrics.physicalWidth > 0 && metrics.physicalHeight > 0) {
            const diagMm = Math.hypot(metrics.physicalWidth, metrics.physicalHeight);
            const diagLogical = Math.hypot(metrics.screen.width, metrics.screen.height);
            const density = diagLogical / diagMm;
            if (density >= minDensity && density <= maxDensity)
                return density * 25.4 / Config.designPpi;
        }

        // 2. Диагональ из Config.diagonalOverrides, в дюймах
        const diagInch = Config.diagonalOverrides[metrics.screen.name];
        if (diagInch > 0) {
            const diagPx = Math.hypot(metrics.screen.width, metrics.screen.height)
                * metrics.screen.devicePixelRatio;
            const density = diagPx / (diagInch * 25.4) / metrics.screen.devicePixelRatio;
            if (density >= minDensity && density <= maxDensity)
                return density * 25.4 / Config.designPpi;
        }

        // 3. Последний резерв. Таймер в shell.qml пишет предупреждение,
        // если данные Hyprland так и не пришли.
        return 1.0;
    }

    // design-пиксели -> логические пиксели экрана
    function px(designPx) {
        return Math.round(designPx * factor);
    }
}
