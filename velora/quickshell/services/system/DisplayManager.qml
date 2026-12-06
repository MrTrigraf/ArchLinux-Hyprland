// Менеджер мониторов: чтение, проверка, сохранение и применение.
// Живое применение идёт через hyprctl eval.
// Постоянный конфиг пишется в velora/hypr/monitors.lua.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    // Состояние интерфейса: output -> { scale, mode, position, transform, disabled }
    property var settings: ({})

    // Применение и последняя ошибка
    property bool applying: false
    property string lastError: ""

    // Результат последнего процесса
    property string applyOutput: ""
    property string applyError: ""
    property var pendingApply: null

    readonly property var monitors: {
        const list = Hyprland.monitors.values;
        return list ? list : [];
    }

    // Пути: JSON состояния и генерируемый Lua-конфиг
    readonly property string settingsPath:
        Quickshell.statePath("monitor-settings.json")
    readonly property string monitorsLuaPath:
        Quickshell.env("HOME") + "/.config/hypr/velora/hypr/monitors.lua"

    // ==== Настройки ====

    function settingsFor(output) {
        const value = root.settings[output];
        return (value && typeof value === "object") ? value : null;
    }

    function scaleFor(output, monitor) {
        const saved = root.settingsFor(output);
        if (saved && saved.scale !== undefined)
            return saved.scale;
        if (monitor && monitor.scale > 0)
            return monitor.scale;
        return "auto";
    }

    // Полный набор полей монитора. Недостающие поля берутся из текущего
    // состояния или значений Hyprland по умолчанию.
    function specFor(output, monitor, patch) {
        const saved = root.settingsFor(output) || ({});
        const changes = patch || ({});

        let scale = changes.scale !== undefined
            ? changes.scale
            : (saved.scale !== undefined
                ? saved.scale
                : (monitor && monitor.scale > 0 ? monitor.scale : "auto"));
        if (changes.scale === undefined && scale !== "auto") {
            scale = Number(scale);
            if (!isFinite(scale) || scale <= 0)
                scale = "auto";
        }

        let mode = changes.mode !== undefined
            ? changes.mode
            : (saved.mode
                ? saved.mode
                : (root.currentMode(monitor) !== ""
                    ? root.currentMode(monitor) : "preferred"));
        mode = root.normalizeMode(mode);

        let position = changes.position !== undefined
            ? String(changes.position)
            : (saved.position ? String(saved.position) : "auto");
        if (position === "")
            position = "auto";

        let transform = changes.transform !== undefined
            ? Number(changes.transform)
            : (saved.transform !== undefined
                ? Number(saved.transform)
                : root.currentTransform(monitor));
        if (changes.transform === undefined
                && (!isFinite(transform) || Math.floor(transform) !== transform
                    || transform < 0 || transform > 7))
            transform = 0;

        let disabled = changes.disabled !== undefined
            ? !!changes.disabled
            : (saved.disabled !== undefined ? !!saved.disabled : false);

        return {
            scale: scale,
            mode: mode,
            position: position,
            transform: transform,
            disabled: disabled
        };
    }

    function readSettings() {
        const text = settingsFile.text();
        if (!text || text.trim() === "") {
            root.settings = ({});
            return;
        }

        try {
            const data = JSON.parse(text);
            const map = (data && typeof data.monitors === "object"
                && data.monitors !== null) ? data.monitors : ({});
            root.settings = map;
        } catch (e) {
            console.warn("DisplayManager: не удалось разобрать",
                root.settingsPath, e);
            root.settings = ({});
        }
    }

    function writeSettings() {
        const payload = JSON.stringify({ monitors: root.settings }, null, 2) + "\n";
        settingsFile.setText(payload);
    }

    function commitSettings(output, spec) {
        const next = ({});
        for (const key in root.settings) {
            if (Object.prototype.hasOwnProperty.call(root.settings, key))
                next[key] = root.settings[key];
        }
        next[output] = {
            scale: spec.scale,
            mode: spec.mode,
            position: spec.position,
            transform: spec.transform,
            disabled: spec.disabled
        };
        root.settings = next;
        root.writeSettings();
        root.writeMonitorsLua();
    }

    // ==== Мониторы ====

    function monitorForName(name) {
        const list = root.monitors;
        for (let i = 0; i < list.length; i++) {
            if (list[i].name === name)
                return list[i];
        }
        return null;
    }

    function currentMode(monitor) {
        const ipc = monitor ? monitor.lastIpcObject : null;
        if (!ipc || !ipc.width || !ipc.height)
            return "";
        const refresh = ipc.refreshRate > 0
            ? root.formatRefresh(ipc.refreshRate) : "";
        return ipc.width + "x" + ipc.height
            + (refresh !== "" ? "@" + refresh : "");
    }

    function normalizeMode(mode) {
        if (!mode)
            return "preferred";

        let value = String(mode).trim();
        if (value === "" || value === "preferred" || value === "pref")
            return "preferred";
        if (value === "highres" || value === "highrr" || value === "maxwidth")
            return value;

        value = value.replace(/Hz$/i, "");
        const at = value.indexOf("@");
        if (at < 0)
            return value;

        const resolution = value.slice(0, at);
        const frequency = Number(value.slice(at + 1));
        if (!isFinite(frequency))
            return resolution;

        return resolution + "@" + root.formatRefresh(frequency);
    }

    function formatRefresh(value) {
        const rounded = Math.round(value * 100) / 100;
        return rounded.toString();
    }

    function formatScale(scale) {
        if (scale === "auto")
            return "Auto";
        const value = Number(scale);
        if (!isFinite(value))
            return "Auto";
        return (Math.round(value * 100) / 100).toString() + "x";
    }

    function currentTransform(monitor) {
        const ipc = monitor ? monitor.lastIpcObject : null;
        return ipc && ipc.transform !== undefined ? Number(ipc.transform) : 0;
    }

    // Логическая рамка монитора. scaleOverride нужен, чтобы посчитать
    // размер после смены масштаба.
    function logicalBox(monitor, scaleOverride) {
        const ipc = monitor ? monitor.lastIpcObject : null;
        if (!ipc)
            return { x: 0, y: 0, width: 0, height: 0 };

        let scale = ipc.scale > 0 ? ipc.scale : 1;
        if (scaleOverride !== undefined && scaleOverride !== "auto"
                && isFinite(Number(scaleOverride)) && Number(scaleOverride) > 0)
            scale = Number(scaleOverride);

        let width = ipc.width / scale;
        let height = ipc.height / scale;
        if (root.transformSwaps(ipc.transform)) {
            const swap = width;
            width = height;
            height = swap;
        }

        return { x: ipc.x, y: ipc.y, width: width, height: height };
    }

    function sideOfBoxes(target, other) {
        const dx = (target.x + target.width / 2)
            - (other.x + other.width / 2);
        const dy = (target.y + target.height / 2)
            - (other.y + other.height / 2);
        if (Math.abs(dx) >= Math.abs(dy))
            return dx < 0 ? "left" : "right";
        return dy < 0 ? "up" : "down";
    }

    function transformSwaps(transform) {
        return transform === 1 || transform === 3
            || transform === 5 || transform === 7;
    }

    // Размер режима. Для preferred и служебных режимов — текущий размер.
    // При transform 90/270 ширина и высота меняются местами.
    function sizeForMode(monitor, mode, transform) {
        const normalized = root.normalizeMode(mode);
        let width = 0;
        let height = 0;

        if (normalized === "preferred" || normalized === "highres"
                || normalized === "highrr" || normalized === "maxwidth") {
            const ipc = monitor ? monitor.lastIpcObject : null;
            width = ipc && ipc.width ? ipc.width : 0;
            height = ipc && ipc.height ? ipc.height : 0;
        } else {
            const at = normalized.indexOf("@");
            const resolution = at >= 0 ? normalized.slice(0, at) : normalized;
            const x = resolution.indexOf("x");
            if (x >= 0) {
                const w = Number(resolution.slice(0, x));
                const h = Number(resolution.slice(x + 1));
                width = isFinite(w) ? w : 0;
                height = isFinite(h) ? h : 0;
            }
        }

        if (transform !== undefined && root.transformSwaps(transform))
            return { width: height, height: width };

        return { width: width, height: height };
    }

    // Hyprland требует, чтобы scale делил разрешение без дробной части.
    function scaleValid(width, height, scale) {
        if (scale === "auto" || scale === "")
            return true;

        const value = Number(scale);
        if (!isFinite(value) || value < 0.25)
            return false;
        if (!width || !height)
            return false;

        return root.divides(width, value) && root.divides(height, value);
    }

    function divides(value, scale) {
        const logical = value / scale;
        return Math.abs(logical - Math.round(logical)) < 0.0001;
    }

    function scaleValidForMode(monitor, scale, mode, transform) {
        if (scale === "auto")
            return true;
        const t = transform !== undefined
            ? transform : root.currentTransform(monitor);
        const size = root.sizeForMode(monitor, mode, t);
        return root.scaleValid(size.width, size.height, scale);
    }

    // Список режимов из availableModes, без дублей.
    function modesFor(monitor) {
        const ipc = monitor ? monitor.lastIpcObject : null;
        const raw = (ipc && ipc.availableModes) ? ipc.availableModes : [];
        const seen = ({});
        const result = [];

        for (let i = 0; i < raw.length; i++) {
            const mode = root.normalizeMode(raw[i]);
            if (mode === "" || seen[mode])
                continue;
            seen[mode] = true;

            const size = root.sizeForMode(monitor, mode);
            const at = mode.indexOf("@");
            const refresh = at >= 0 ? Number(mode.slice(at + 1)) : 0;
            result.push({
                mode: mode,
                width: size.width,
                height: size.height,
                refresh: isFinite(refresh) ? refresh : 0,
                label: size.width + "x" + size.height
                    + (refresh > 0 ? " · " + root.formatRefresh(refresh) + " Hz" : "")
            });
        }

        // Сначала большее разрешение, затем большая частота.
        result.sort((a, b) => {
            if (b.width !== a.width)
                return b.width - a.width;
            if (b.height !== a.height)
                return b.height - a.height;
            return b.refresh - a.refresh;
        });

        return result;
    }

    // ==== Применение ====

    function luaString(value) {
        return String(value)
            .replace(/\\/g, "\\\\")
            .replace(/"/g, "\\\"");
    }

    function luaScale(scale) {
        if (scale === "auto")
            return "\"auto\"";
        const value = Number(scale);
        return (isFinite(value) && value > 0) ? String(value) : "\"auto\"";
    }

    function luaChunkForSpec(output, spec) {
        return "hl.monitor({ output = \"" + root.luaString(output)
            + "\", mode = \"" + root.luaString(spec.mode)
            + "\", scale = " + root.luaScale(spec.scale)
            + ", position = \"" + root.luaString(spec.position)
            + "\", transform = " + Number(spec.transform)
            + ", disabled = " + (spec.disabled ? "true" : "false")
            + " })";
    }

    function writeMonitorsLua() {
        const keys = Object.keys(root.settings).sort();
        let text = "-- Сгенерировано менеджером мониторов Velora.\n"
            + "-- Не редактировать вручную.\n";

        for (let i = 0; i < keys.length; i++) {
            const output = keys[i];
            const monitor = root.monitorForName(output);
            const spec = root.specFor(output, monitor, ({}));
            text += "\n" + root.luaChunkForSpec(output, spec) + "\n";
        }

        monitorsFile.setText(text);
    }

    function refresh() {
        Hyprland.refreshMonitors();
        refreshTimer.restart();
    }

    function applyPatch(output, patch) {
        if (root.applying)
            return;

        const monitor = root.monitorForName(output);
        if (!monitor) {
            root.lastError = "Монитор не найден: " + output;
            console.warn("DisplayManager:", root.lastError);
            return;
        }

        const spec = root.specFor(output, monitor, patch || ({}));
        const scale = spec.scale === "auto" ? "auto" : Number(spec.scale);
        const transform = Number(spec.transform);

        if (!spec.position || String(spec.position).indexOf("NaN") >= 0) {
            root.lastError = "Недопустимая позиция монитора: " + output;
            console.warn("DisplayManager:", root.lastError);
            return;
        }

        if (scale !== "auto" && (!isFinite(scale) || scale <= 0)) {
            root.lastError = "Недопустимый масштаб: " + spec.scale;
            console.warn("DisplayManager:", root.lastError);
            return;
        }

        if (!isFinite(transform) || Math.floor(transform) !== transform
                || transform < 0 || transform > 7) {
            root.lastError = "Недопустимый transform: " + spec.transform;
            console.warn("DisplayManager:", root.lastError);
            return;
        }

        if (!root.scaleValidForMode(monitor, scale, spec.mode, transform)) {
            root.lastError = "Масштаб не делит разрешение без остатка";
            console.warn("DisplayManager:", root.lastError);
            return;
        }

        spec.scale = scale;
        spec.transform = transform;
        spec.disabled = !!spec.disabled;

        root.pendingApply = { output: output, spec: spec };
        root.applyOutput = "";
        root.applyError = "";
        root.lastError = "";
        root.applying = true;

        applyProcess.exec([
            "hyprctl", "eval",
            root.luaChunkForSpec(output, spec)
        ]);
    }

    // Применить несколько мониторов одним Lua-блоком.
    // Нужно для позиций: если главный монитор останется position=auto,
    // Hyprland может сам сдвинуть его после перемещения второго.
    function applyLayout(entries) {
        if (root.applying || !entries || entries.length < 2)
            return;

        const specs = [];
        let chunk = "";

        for (let i = 0; i < entries.length; i++) {
            const entry = entries[i];
            const monitor = root.monitorForName(entry.output);
            if (!monitor) {
                root.lastError = "Монитор не найден: " + entry.output;
                console.warn("DisplayManager:", root.lastError);
                return;
            }

            const patch = entry.patch ? entry.patch : ({});
            patch.position = entry.position;

            if (!entry.position || String(entry.position).indexOf("NaN") >= 0) {
                root.lastError = "Недопустимая позиция монитора: " + entry.output;
                console.warn("DisplayManager:", root.lastError);
                return;
            }

            const spec = root.specFor(entry.output, monitor, patch);
            const scale = spec.scale === "auto" ? "auto" : Number(spec.scale);
            const transform = Number(spec.transform);

            if (scale !== "auto" && (!isFinite(scale) || scale <= 0)) {
                root.lastError = "Недопустимый масштаб: " + spec.scale;
                console.warn("DisplayManager:", root.lastError);
                return;
            }
            if (!isFinite(transform) || Math.floor(transform) !== transform
                    || transform < 0 || transform > 7) {
                root.lastError = "Недопустимый transform: " + spec.transform;
                console.warn("DisplayManager:", root.lastError);
                return;
            }
            if (!root.scaleValidForMode(monitor, scale, spec.mode, transform)) {
                root.lastError = "Масштаб не делит разрешение без остатка";
                console.warn("DisplayManager:", root.lastError);
                return;
            }

            spec.scale = scale;
            spec.transform = transform;
            spec.disabled = !!spec.disabled;

            specs.push({ output: entry.output, spec: spec });
            chunk += root.luaChunkForSpec(entry.output, spec) + "\n";
        }

        root.pendingApply = { specs: specs };
        root.applyOutput = "";
        root.applyError = "";
        root.lastError = "";
        root.applying = true;

        applyProcess.exec(["hyprctl", "eval", chunk]);
    }

    // Смена масштаба с пересчётом позиции относительно второго монитора.
    // Нельзя просто сохранить старые координаты: при уменьшении scale
    // монитор расширяется и может наехать на соседний.
    function applyScaleLayout(output, scale) {
        const list = root.monitors;
        if (list.length < 2) {
            root.applyPatch(output, { scale: scale });
            return;
        }

        const target = root.monitorForName(output);
        if (!target) {
            root.lastError = "Монитор не найден: " + output;
            console.warn("DisplayManager:", root.lastError);
            return;
        }

        const other = list[0].name === output ? list[1] : list[0];
        if (!other) {
            root.applyPatch(output, { scale: scale });
            return;
        }

        const targetBox = root.logicalBox(target, scale);
        const otherBox = root.logicalBox(other);
        if (targetBox.width <= 0 || targetBox.height <= 0
                || otherBox.width <= 0 || otherBox.height <= 0) {
            root.applyPatch(output, { scale: scale });
            return;
        }

        const side = root.sideOfBoxes(targetBox, otherBox);
        const gap = 1;
        let x = 0;
        let y = 0;

        if (side === "left") {
            x = otherBox.x - targetBox.width - gap;
            y = otherBox.y + (otherBox.height - targetBox.height) / 2;
        } else if (side === "right") {
            x = otherBox.x + otherBox.width + gap;
            y = otherBox.y + (otherBox.height - targetBox.height) / 2;
        } else if (side === "up") {
            x = otherBox.x + (otherBox.width - targetBox.width) / 2;
            y = otherBox.y - targetBox.height - gap;
        } else {
            x = otherBox.x + (otherBox.width - targetBox.width) / 2;
            y = otherBox.y + otherBox.height + gap;
        }

        root.applyLayout([
            {
                output: other.name,
                position: Math.round(otherBox.x) + "x" + Math.round(otherBox.y)
            },
            {
                output: target.name,
                position: Math.round(x) + "x" + Math.round(y),
                patch: { scale: scale }
            }
        ]);
    }

    function disableOutput(output) {
        if (root.applying)
            return;

        if (root.monitors.length <= 1) {
            root.lastError = "Нельзя отключить последний монитор";
            console.warn("DisplayManager:", root.lastError);
            return;
        }

        root.applyPatch(output, { disabled: true });
    }

    function enableOutput(output) {
        if (root.applying)
            return;

        if (root.monitorForName(output)) {
            root.applyPatch(output, { disabled: false });
            return;
        }

        const saved = root.settingsFor(output);
        if (!saved) {
            root.lastError = "Нет сохранённых настроек монитора: " + output;
            console.warn("DisplayManager:", root.lastError);
            return;
        }

        const spec = root.specFor(output, null, { disabled: false });
        root.pendingApply = { output: output, spec: spec };
        root.applyOutput = "";
        root.applyError = "";
        root.lastError = "";
        root.applying = true;

        applyProcess.exec([
            "hyprctl", "eval",
            root.luaChunkForSpec(output, spec)
        ]);
    }

    // Совместимость со старым вызовом: только масштаб и режим
    function apply(output, scale, mode) {
        root.applyPatch(output, { scale: scale, mode: mode });
    }

    Component.onCompleted: root.refresh()

    // ==== Файлы ====

    FileView {
        id: settingsFile
        path: root.settingsPath
        watchChanges: false
        printErrors: false

        onLoaded: root.readSettings()
        onLoadFailed: {
            root.settings = ({});
        }
        onSaveFailed: (error) => console.warn(
            "DisplayManager: не удалось записать", root.settingsPath, error)
    }

    FileView {
        id: monitorsFile
        path: root.monitorsLuaPath
        watchChanges: false
        printErrors: false

        onSaveFailed: (error) => console.warn(
            "DisplayManager: не удалось записать", root.monitorsLuaPath, error)
    }

    // ==== Применение через hyprctl ====

    Process {
        id: applyProcess
        command: []

        stdout: StdioCollector {
            onStreamFinished: root.applyOutput = this.text.trim()
        }

        stderr: StdioCollector {
            onStreamFinished: root.applyError = this.text.trim()
        }

        onExited: (exitCode) => {
            root.applying = false;

            const ok = exitCode === 0 && root.applyOutput.startsWith("ok");
            if (!ok) {
                root.lastError = root.applyError !== ""
                    ? root.applyError
                    : (root.applyOutput !== ""
                        ? root.applyOutput
                        : "hyprctl eval: код " + exitCode);
                console.warn("DisplayManager: применение не удалось:",
                    root.lastError);
                root.pendingApply = null;
                return;
            }

            const pending = root.pendingApply;
            root.pendingApply = null;
            if (pending) {
                if (pending.specs) {
                    for (let i = 0; i < pending.specs.length; i++) {
                        const item = pending.specs[i];
                        root.commitSettings(item.output, item.spec);
                    }
                } else {
                    root.commitSettings(pending.output, pending.spec);
                }
            }

            root.lastError = "";
            root.refresh();
        }
    }

    Timer {
        id: refreshTimer
        interval: 300
        repeat: false
        onTriggered: Hyprland.refreshMonitors()
    }

    // ==== События композитора ====

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "monitoradded"
                    || event.name === "monitorremoved"
                    || event.name === "configreloaded")
                root.refresh();
        }
    }
}
