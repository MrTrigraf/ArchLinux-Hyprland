// Энергопотребление и яркость экрана.
// Профиль берётся у power-profiles-daemon, яркость — у brightnessctl.
// Оба инструмента необязательны: без них попап показывает только батарею.
// Яркость читается и пишется у одного устройства. Без -d brightnessctl
// берёт первое найденное, а --class=backlight меняет все подсветки сразу.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Профиль питания: performance, balanced, power-saver
    property bool profileAvailable: false
    property string profile: ""

    // Очередь смены профиля: при быстрых кликах команды не обрывают друг
    // друга, выполняется последняя. Номер правки защитывает устаревшие ответы.
    property string pendingProfile: ""
    property int profileRevision: 0
    property int queryRevision: -1

    // Яркость экрана: доля 0.0..1.0
    property bool brightnessAvailable: false
    property real brightness: 0

    // Устройство подсветки: имя выбрано один раз, пустая строка — не найдено.
    // Одно имя используется и для чтения, и для записи.
    property string brightnessDevice: ""

    readonly property bool available: root.profileAvailable
        || root.brightnessAvailable

    readonly property var profiles: [
        { id: "power-saver", label: "Power Saver", glyph: "eco" },
        { id: "balanced", label: "Balanced", glyph: "balance" },
        { id: "performance", label: "Performance", glyph: "bolt" }
    ]

    // Очередь яркости: при перетаскивании ползунка процессы не плодятся,
    // применяется последнее значение.
    property int pendingBrightness: -1

    // Политика «от сети — максимальная производительность» уже применена
    property bool startupPolicyDone: false

    // Профиль, выбранный на батарее. Хранится в JSON состояния:
    // после отключения зарядки профиль возвращается к нему.
    readonly property string batteryProfile: state.lastBatteryProfile

    function refresh() {
        // Пока идёт смена профиля, чтение отложено: проверка выполнится
        // после последней команды.
        if (!profileSet.running && root.pendingProfile === "")
            root.queryProfile();

        // Сначала ищем устройство, затем читаем его яркость.
        if (root.brightnessDevice === "") {
            if (!brightnessList.running)
                brightnessList.running = true;
        } else if (!brightnessQuery.running) {
            brightnessQuery.running = true;
        }
    }

    function queryProfile() {
        if (profileQuery.running)
            return;
        root.queryRevision = root.profileRevision;
        profileQuery.exec(["powerprofilesctl", "get"]);
    }

    function setProfile(name) {
        if (!root.profileAvailable || name === root.profile)
            return;
        root.profile = name;
        root.profileRevision++;
        // Выбор на батарее запоминается: после зарядки вернёмся к нему
        if (BatteryStatus.available && BatteryStatus.onBattery)
            state.lastBatteryProfile = name;
        root.pendingProfile = name;
        if (!profileSet.running)
            root.applyProfile();
    }

    // Выполнить последнюю запрошенную смену профиля
    function applyProfile() {
        const name = root.pendingProfile;
        if (name === "")
            return;
        root.pendingProfile = "";
        profileSet.exec(["powerprofilesctl", "set", name]);
    }

    function setBrightness(value) {
        const percent = Math.round(Math.max(0, Math.min(1, value)) * 100);
        root.brightness = percent / 100;
        if (!root.brightnessAvailable || root.brightnessDevice === "")
            return;
        root.pendingBrightness = percent;
        if (!brightnessSet.running)
            root.applyBrightness();
    }

    function applyBrightness() {
        const percent = root.pendingBrightness;
        if (percent < 0)
            return;
        root.pendingBrightness = -1;
        if (root.brightnessDevice === "")
            return;
        brightnessSet.command = [
            "brightnessctl", "-d", root.brightnessDevice, "set", percent + "%"
        ];
        brightnessSet.running = false;
        brightnessSet.running = true;
    }

    // При старте оболочки: если ноутбук уже подключён к сети,
    // включаем максимальную производительность. На машине без батареи
    // политика не применяется.
    function applyStartupPolicy() {
        if (!root.profileAvailable || !BatteryStatus.available
                || root.startupPolicyDone)
            return;
        root.startupPolicyDone = true;
        if (!BatteryStatus.onBattery)
            root.setProfile("performance");
    }

    Component.onCompleted: root.refresh()

    // Подключение зарядного устройства включает максимальную
    // производительность. Пользователь может сменить профиль вручную:
    // автоматика срабатывает только на переход «батарея → сеть».
    Connections {
        target: BatteryStatus

        function onOnBatteryChanged() {
            if (BatteryStatus.onBattery) {
                // Зарядка отключена: возвращаем профиль, выбранный на батарее
                if (root.batteryProfile !== "")
                    root.setProfile(root.batteryProfile);
            } else {
                // Зарядка подключена: максимальная производительность
                root.setProfile("performance");
            }
        }

        function onAvailableChanged() {
            root.applyStartupPolicy();
        }
    }

    // Текущий профиль питания
    Process {
        id: profileQuery

        command: ["powerprofilesctl", "get"]

        stdout: StdioCollector {
            onStreamFinished: {
                // Ответ устарел: пользователь успел выбрать другой профиль
                if (root.queryRevision !== root.profileRevision)
                    return;
                const value = this.text.trim();
                if (value !== "")
                    root.profile = value;
            }
        }

        onExited: (exitCode) => {
            root.profileAvailable = exitCode === 0;
            root.applyStartupPolicy();
            // Ответ пришёл от устаревшего запроса: читаем заново
            if (root.queryRevision !== root.profileRevision
                    && !profileSet.running && root.pendingProfile === "")
                root.queryProfile();
        }
    }

    // Смена профиля питания
    Process {
        id: profileSet

        onExited: (exitCode) => {
            // Есть более новый запрос: выполняем его
            if (root.pendingProfile !== "") {
                root.applyProfile();
                return;
            }
            // Запросов больше нет: читаем фактический профиль демона.
            // При отказе демона подсветка вернётся к настоящему значению.
            root.queryProfile();
        }
    }

    // Поиск устройств подсветки: только класс backlight.
    // Светодиоды клавиатуры и прочие LED не подходят.
    Process {
        id: brightnessList

        command: ["brightnessctl", "--class=backlight", "--list", "--machine-readable"]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (line === "")
                        continue;
                    const id = line.split(",")[0];
                    if (id !== "") {
                        root.brightnessDevice = id;
                        break;
                    }
                }
            }
        }

        onExited: (exitCode) => {
            if (exitCode !== 0 || root.brightnessDevice === "") {
                root.brightnessAvailable = false;
                return;
            }
            if (!brightnessQuery.running)
                brightnessQuery.running = true;
        }
    }

    // Текущая яркость выбранного устройства: brightnessctl -m даёт строку
    // устройство,класс,значение,процент,максимум
    Process {
        id: brightnessQuery

        command: ["brightnessctl", "-d", root.brightnessDevice, "-m"]

        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split(",");
                if (parts.length < 4)
                    return;
                const percent = parseFloat(parts[3].replace("%", ""));
                if (!isNaN(percent))
                    root.brightness = percent / 100;
            }
        }

        onExited: (exitCode) => {
            root.brightnessAvailable = exitCode === 0;
            // Устройство исчезло: имя сбросить, новое искать при следующем
            // открытии попапа. Повторный поиск сразу дал бы цикл процессов.
            if (exitCode !== 0)
                root.brightnessDevice = "";
        }
    }

    // Применение яркости выбранному устройству
    Process {
        id: brightnessSet

        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.brightnessAvailable = false;
                root.brightnessDevice = "";
            }
            if (root.pendingBrightness >= 0)
                root.applyBrightness();
        }
    }

    // Последний профиль, выбранный на батарее
    FileView {
        path: Quickshell.statePath("power-profile.json")
        watchChanges: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: state

            property string lastBatteryProfile: "balanced"
        }
    }
}
