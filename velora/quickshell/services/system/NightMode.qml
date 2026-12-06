// Ночной режим Hyprland через hyprsunset.
// Демон запускается из hyprland.lua с --identity: фильтр выключен.
// Управление идёт через `hyprctl hyprsunset`. Постоянное соединение
// с сокетом не используется: hyprsunset обслуживает одно соединение
// за раз и не принимает hyprctl, пока клиент не отключится.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int minimumTemperature: 2500
    readonly property int maximumTemperature: 6500

    // Состояние интерфейса
    property bool enabled: false
    property int temperature: 4000

    property bool available: false
    property bool temperatureDirty: false
    property int retryCount: 0

    // Очередь команд: одновременно выполняется одна
    property var pendingArgs: []

    function clampTemperature(value) {
        const rounded = Math.round(Number(value) / 50) * 50;
        return Math.max(root.minimumTemperature,
            Math.min(root.maximumTemperature, rounded));
    }

    function fractionForTemperature(value) {
        return (value - root.minimumTemperature)
            / (root.maximumTemperature - root.minimumTemperature);
    }

    function temperatureForFraction(value) {
        return root.clampTemperature(root.minimumTemperature
            + value * (root.maximumTemperature - root.minimumTemperature));
    }

    function loadState() {
        root.temperature = root.clampTemperature(state.temperature);
        root.enabled = state.enabled;
        root.applyState();
    }

    function persist() {
        state.enabled = root.enabled;
        state.temperature = root.temperature;
    }

    function applyState() {
        if (!root.available)
            return;
        root.send(root.enabled
            ? ["temperature", String(root.temperature)]
            : ["identity"]);
    }

    function send(args) {
        root.pendingArgs = args;
        root.pump();
    }

    function pump() {
        if (runner.running || root.pendingArgs.length === 0)
            return;

        const args = root.pendingArgs;
        root.pendingArgs = [];

        const command = ["hyprctl", "hyprsunset"];
        for (let i = 0; i < args.length; i++)
            command.push(args[i]);
        runner.exec(command);
    }

    // Проверка демона: команда чтения отвечает только при живом сокете
    function check() {
        root.send(["identity", "get"]);
    }

    function setEnabled(value) {
        if (root.enabled === value)
            return;

        root.enabled = value;
        root.temperatureDirty = false;
        root.persist();

        if (value)
            root.send(["temperature", String(root.temperature)]);
        else
            root.send(["identity"]);
    }

    function setTemperature(value) {
        const next = root.clampTemperature(value);
        if (root.temperature === next)
            return;

        root.temperature = next;
        saveTimer.restart();

        if (!root.enabled)
            return;

        root.temperatureDirty = true;
        if (!temperatureThrottle.running) {
            root.flushTemperature();
            temperatureThrottle.start();
        }
    }

    function flushTemperature() {
        if (!root.enabled || !root.temperatureDirty)
            return;

        root.temperatureDirty = false;
        root.send(["temperature", String(root.temperature)]);
    }

    Component.onCompleted: root.check()

    FileView {
        id: stateFile

        path: Quickshell.statePath("night-mode.json")
        watchChanges: false
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoaded: root.loadState()
        onSaveFailed: (error) => console.warn(
            "NightMode: не удалось записать настройки", error)

        JsonAdapter {
            id: state

            property bool enabled: false
            property int temperature: 4000
        }
    }

    Process {
        id: runner

        command: []

        onExited: (exitCode) => {
            const wasAvailable = root.available;
            root.available = exitCode === 0;

            if (root.available && !wasAvailable)
                root.applyState();

            if (root.pendingArgs.length > 0) {
                root.pump();
                return;
            }

            if (!root.available && root.retryCount < 15)
                retryTimer.restart();
        }
    }

    // Демон может стартовать позже оболочки
    Timer {
        id: retryTimer

        interval: 2000
        repeat: false
        onTriggered: {
            if (root.available || root.retryCount >= 15)
                return;
            root.retryCount++;
            root.check();
        }
    }

    // Температура меняется не чаще одного раза в 80 мс
    Timer {
        id: temperatureThrottle

        interval: 80
        repeat: true
        onTriggered: {
            if (!root.enabled || !root.temperatureDirty) {
                temperatureThrottle.stop();
                return;
            }
            root.flushTemperature();
        }
    }

    // Запись JSON после остановки ползунка
    Timer {
        id: saveTimer

        interval: 400
        repeat: false
        onTriggered: root.persist()
    }
}
