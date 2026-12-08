// Наблюдение за разрядом батареи.
// UPower сам уведомлений не отправляет, поэтому пороги держим здесь.
// На 20% и 10% — обычное уведомление, на 5% — критическое.
// Флаг сбрасывается при зарядке, переходе на AC или подъёме выше 25%.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // Пороги в процентах
    readonly property int lowThreshold: 20
    readonly property int middleThreshold: 10
    readonly property int criticalThreshold: 5
    // Выше этого значения уведомления снова разрешены
    readonly property int resetThreshold: 25

    // Самый низкий порог, о котором уже сообщили. 100 — ещё ни о чём
    property int notifiedThreshold: 100

    function thresholdFor(percent) {
        if (percent <= root.criticalThreshold)
            return root.criticalThreshold;
        if (percent <= root.middleThreshold)
            return root.middleThreshold;
        if (percent <= root.lowThreshold)
            return root.lowThreshold;
        return 0;
    }

    function formatRemaining(seconds) {
        const value = Number(seconds);
        if (!Number.isFinite(value) || value <= 0)
            return "";
        const minutes = Math.max(1, Math.round(value / 60));
        if (minutes < 60)
            return minutes + " мин";
        return Math.floor(minutes / 60) + " ч " + (minutes % 60) + " мин";
    }

    function notify(threshold) {
        const percent = BatteryStatus.percentage;
        const critical = threshold <= root.criticalThreshold;
        const remaining = root.formatRemaining(BatteryStatus.timeToEmpty);
        let body = "Подключите зарядное устройство.";
        if (remaining !== "")
            body = "Осталось около " + remaining
                + ". Подключите зарядное устройство.";

        Quickshell.execDetached([
            "notify-send",
            "-a", "Батарея",
            "-c", "device",
            "-h", "string:x-velora-group:system",
            "-u", critical ? "critical" : "normal",
            "-i", "battery-caution",
            "Батарея: " + percent + "%",
            body
        ]);
    }

    // Сброс после зарядки или заметного подъёма заряда
    function check() {
        if (!BatteryStatus.available) {
            root.notifiedThreshold = 100;
            return;
        }
        if (!BatteryStatus.onBattery || BatteryStatus.charging
                || BatteryStatus.percentage >= root.resetThreshold) {
            root.notifiedThreshold = 100;
            return;
        }
        const threshold = root.thresholdFor(BatteryStatus.percentage);
        if (threshold === 0 || threshold >= root.notifiedThreshold)
            return;
        root.notifiedThreshold = threshold;
        root.notify(threshold);
    }

    Connections {
        target: BatteryStatus

        function onPercentageChanged() {
            root.check();
        }

        function onChargingChanged() {
            root.check();
        }

        function onOnBatteryChanged() {
            root.check();
        }

        function onAvailableChanged() {
            root.check();
        }
    }

    Component.onCompleted: root.check()
}
