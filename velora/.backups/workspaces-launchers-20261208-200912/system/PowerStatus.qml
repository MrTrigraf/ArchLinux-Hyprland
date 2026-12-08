// Энергопотребление.
// Профиль берётся у power-profiles-daemon. Инструмент необязателен:
// без него попап показывает только батарею.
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

    readonly property bool available: root.profileAvailable

    readonly property var profiles: [
        { id: "power-saver", label: "Power Saver", glyph: "eco" },
        { id: "balanced", label: "Balanced", glyph: "balance" },
        { id: "performance", label: "Performance", glyph: "bolt" }
    ]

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
            // При отказе демона профиль вернётся к настоящему значению.
            root.queryProfile();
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
