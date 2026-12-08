// Яркость мониторов.
// Встроенная панель: brightnessctl, устройство класса backlight.
// Внешние мониторы: DDC/CI через ddcutil, VCP 10 (Brightness).
// Внутренний монитор определяется по имени выхода (eDP, LVDS, DSI).
// Внешний сопоставляется с номером DDC-дисплея по DRM connector.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    // output -> 0.0..1.0
    property var values: ({})
    // output -> bool
    property var available: ({})
    // output -> номер дисплея ddcutil
    property var ddcDisplays: ({})

    property bool backlightReady: false
    property bool ddcReady: false
    property string backlightDevice: ""
    property real internalValue: 0
    property int backlightAttempts: 0

    // Очередь чтения DDC: один запрос за раз
    property var ddcQueued: ({})
    property var ddcQueried: ({})
    property var ddcRetries: ({})
    property var ddcRetryQueue: []
    property string ddcQueryOutput: ""

    // Запись DDC: последние значения, применяются после паузы
    property var ddcPending: ({})

    // Внутренняя панель: последнее запрошенное значение
    property int pendingInternal: -1

    function isInternal(output) {
        return /^(eDP|LVDS|DSI)-/.test(output);
    }

    function copyMap(source) {
        const result = ({});
        for (const key in source) {
            if (Object.prototype.hasOwnProperty.call(source, key))
                result[key] = source[key];
        }
        return result;
    }

    function setValue(output, value) {
        const next = root.copyMap(root.values);
        next[output] = Math.max(0, Math.min(1, value));
        root.values = next;
    }

    function setAvailable(output, value) {
        const next = root.copyMap(root.available);
        next[output] = value;
        root.available = next;
    }

    // ==== Внутренняя панель ====

    function queryBacklight() {
        if (root.backlightDevice === "" || brightnessQuery.running)
            return;
        brightnessQuery.command = [
            "brightnessctl", "-d", root.backlightDevice, "-m"
        ];
        brightnessQuery.running = true;
    }

    function runInternalSet() {
        if (brightnessSet.running || root.pendingInternal < 0)
            return;
        if (root.backlightDevice === "")
            return;

        const percent = root.pendingInternal;
        root.pendingInternal = -1;
        brightnessSet.command = [
            "brightnessctl", "-d", root.backlightDevice,
            "set", percent + "%"
        ];
        brightnessSet.running = true;
    }

    // ==== DDC/CI ====

    function parseDdcDetect(text) {
        const map = ({});
        let display = 0;
        const lines = text.split("\n");

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            let match = line.match(/^Display\s+(\d+)/);
            if (match) {
                display = Number(match[1]);
                continue;
            }

            if (display <= 0)
                continue;

            // ddcutil 3.0.2: "DRM_connector: card1-HDMI-A-1"
            // В других версиях: "DRM connector: card0-HDMI-A-1"
            match = line.match(/^DRM[_ ]connector:\s*(?:card\d+-)?(\S+)/i);
            if (match) {
                map[match[1]] = display;
                continue;
            }

            // Старый вывод: имя i2c-устройства "card0-DP-2"
            match = line.match(
                /\/sys\/bus\/i2c\/devices\/i2c-\d+\/name:\s*(?:card\d+-)?(\S+)/i);
            if (match)
                map[match[1]] = display;
        }

        return map;
    }

    function queueDdcQuery(output) {
        if (root.ddcQueried[output] === true || root.ddcQueued[output] === true)
            return;
        const next = root.copyMap(root.ddcQueued);
        next[output] = true;
        root.ddcQueued = next;
        root.runDdcQuery();
    }

    // Повтор чтения DDC после паузы: монитор мог быть занят
    function scheduleDdcRetry(output) {
        const list = root.ddcRetryQueue.slice();
        if (list.indexOf(output) < 0)
            list.push(output);
        root.ddcRetryQueue = list;
        ddcRetryTimer.restart();
    }

    function runDdcQuery() {
        if (ddcQuery.running)
            return;
        const keys = Object.keys(root.ddcQueued);
        if (keys.length === 0)
            return;

        const output = keys[0];
        const next = root.copyMap(root.ddcQueued);
        delete next[output];
        root.ddcQueued = next;

        const display = root.ddcDisplays[output];
        if (!display)
            return;

        root.ddcQueryOutput = output;
        ddcQuery.command = [
            "ddcutil", "--display", String(display),
            "getvcp", "10", "--terse"
        ];
        ddcQuery.running = true;
    }

    function finishDdcQuery(exitCode) {
        const output = root.ddcQueryOutput;
        const text = ddcQueryOut.text.trim();
        root.ddcQueryOutput = "";

        if (output !== "") {
            // Ответ: VCP 10 C 75 100
            const match = text.match(/^VCP\s+10\s+\S+\s+(\d+)\s+(\d+)/i);
            const maximum = match ? Number(match[2]) : 0;
            const current = match ? Number(match[1]) : 0;

            if (exitCode === 0 && match && maximum > 0) {
                root.setValue(output, current / maximum);
                root.setAvailable(output, true);

                const retries = root.copyMap(root.ddcRetries);
                delete retries[output];
                root.ddcRetries = retries;

                const queried = root.copyMap(root.ddcQueried);
                queried[output] = true;
                root.ddcQueried = queried;
            } else {
                // Ошибка может быть временной: монитор занят, i2c не готов.
                // Две повторные попытки, затем считаем DDC недоступным.
                const retries = root.copyMap(root.ddcRetries);
                const attempt = retries[output] !== undefined
                    ? retries[output] : 0;
                if (attempt < 2) {
                    retries[output] = attempt + 1;
                    root.ddcRetries = retries;
                    root.scheduleDdcRetry(output);
                } else {
                    root.setAvailable(output, false);
                    const queried = root.copyMap(root.ddcQueried);
                    queried[output] = true;
                    root.ddcQueried = queried;
                }
            }
        }

        root.runDdcQuery();
    }

    function runDdcSet() {
        if (ddcSet.running)
            return;

        const keys = Object.keys(root.ddcPending);
        if (keys.length === 0)
            return;

        const output = keys[0];
        const display = root.ddcDisplays[output];
        const percent = root.ddcPending[output];

        const next = root.copyMap(root.ddcPending);
        delete next[output];
        root.ddcPending = next;

        if (!display)
            return;

        ddcSet.command = [
            "ddcutil", "--display", String(display),
            "--noverify", "setvcp", "10", String(percent)
        ];
        ddcSet.running = true;
    }

    // ==== Общее ====

    function setBrightness(output, value) {
        const normalized = Math.max(0, Math.min(1, value));
        root.setValue(output, normalized);

        if (root.isInternal(output)) {
            root.internalValue = normalized;
            root.pendingInternal = Math.round(normalized * 100);
            root.runInternalSet();
            return;
        }

        if (!root.ddcDisplays[output])
            return;

        // DDC медленный: пока команда выполняется, храним только последнее
        // значение. После ответа сразу уходит следующее — яркость меняется
        // во время перетаскивания, а не после остановки.
        const next = root.copyMap(root.ddcPending);
        next[output] = Math.round(normalized * 100);
        root.ddcPending = next;
        root.runDdcSet();
    }

    // Доступность и значения по списку активных мониторов
    function rebuild() {
        const monitors = Hyprland.monitors.values;
        const nextAvailable = ({});

        for (let i = 0; i < monitors.length; i++) {
            const output = monitors[i].name;

            if (root.isInternal(output)) {
                nextAvailable[output] = root.backlightReady
                    && root.backlightDevice !== "";
                if (nextAvailable[output])
                    root.setValue(output, root.internalValue);
                continue;
            }

            if (root.ddcReady && root.ddcDisplays[output]) {
                nextAvailable[output] = root.ddcQueried[output] === true;
                root.queueDdcQuery(output);
            } else {
                nextAvailable[output] = false;
            }
        }

        root.available = nextAvailable;
    }

    function refresh() {
        if (!brightnessList.running)
            brightnessList.running = true;
        if (!ddcDetect.running)
            ddcDetect.running = true;
        root.queryBacklight();
    }

    Component.onCompleted: root.refresh()

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "monitoradded"
                    || event.name === "monitorremoved"
                    || event.name === "configreloaded")
                refreshTimer.restart();
        }
    }

    Timer {
        id: refreshTimer
        interval: 500
        repeat: false
        onTriggered: root.refresh()
    }

    // Повтор чтения DDC
    Timer {
        id: ddcRetryTimer
        interval: 800
        repeat: false
        onTriggered: {
            const list = root.ddcRetryQueue;
            root.ddcRetryQueue = [];
            for (let i = 0; i < list.length; i++)
                root.queueDdcQuery(list[i]);
        }
    }

    // Повтор поиска подсветки, если устройство ещё не готово после старта
    Timer {
        id: backlightRetry
        interval: 1200
        repeat: false
        onTriggered: {
            if (!brightnessList.running)
                brightnessList.running = true;
        }
    }

    // ==== brightnessctl ====

    Process {
        id: brightnessList
        command: ["brightnessctl", "--class=backlight",
            "--list", "--machine-readable"]

        stdout: StdioCollector {
            id: brightnessListOut
        }

        onExited: (exitCode) => {
            root.backlightDevice = "";
            if (exitCode === 0) {
                const lines = brightnessListOut.text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (line === "")
                        continue;
                    const id = line.split(",")[0];
                    if (id !== "") {
                        root.backlightDevice = id;
                        break;
                    }
                }
            }
            root.backlightReady = true;
            root.rebuild();
            root.queryBacklight();
        }
    }

    Process {
        id: brightnessQuery
        command: []

        stdout: StdioCollector {
            id: brightnessQueryOut
        }

        onExited: (exitCode) => {
            const device = root.backlightDevice;
            if (exitCode !== 0 || device === "") {
                root.backlightReady = false;
                root.backlightAttempts++;
                root.rebuild();
                if (root.backlightAttempts < 3)
                    backlightRetry.restart();
                return;
            }

            root.backlightAttempts = 0;
            root.backlightReady = true;

            const parts = brightnessQueryOut.text.trim().split(",");
            if (parts.length >= 4) {
                const percent = parseFloat(parts[3].replace("%", ""));
                if (!isNaN(percent))
                    root.internalValue = percent / 100;
            }

            const monitors = Hyprland.monitors.values;
            for (let i = 0; i < monitors.length; i++) {
                if (root.isInternal(monitors[i].name))
                    root.setValue(monitors[i].name, root.internalValue);
            }
            root.rebuild();
        }
    }

    Process {
        id: brightnessSet
        command: []

        onExited: (exitCode) => {
            if (exitCode !== 0)
                root.backlightReady = false;
            if (root.pendingInternal >= 0)
                root.runInternalSet();
        }
    }

    // ==== ddcutil ====

    Process {
        id: ddcDetect
        command: ["ddcutil", "detect", "--verbose"]

        stdout: StdioCollector {
            id: ddcDetectOut
        }

        onExited: (exitCode) => {
            root.ddcDisplays = exitCode === 0
                ? root.parseDdcDetect(ddcDetectOut.text) : ({});
            root.ddcReady = true;
            root.ddcQueried = ({});
            root.ddcQueued = ({});
            root.ddcRetries = ({});
            root.ddcRetryQueue = [];
            root.rebuild();
        }
    }

    Process {
        id: ddcQuery
        command: []

        stdout: StdioCollector {
            id: ddcQueryOut
        }

        onExited: (exitCode) => root.finishDdcQuery(exitCode)
    }

    Process {
        id: ddcSet
        command: []

        onExited: (exitCode) => {
            if (root.ddcPending && Object.keys(root.ddcPending).length > 0)
                root.runDdcSet();
        }
    }
}
