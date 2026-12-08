// Привязка workspace к мониторам по выбранному главному монитору.
// Главный: 1–5, второй: 6–10. При смене главного воркспейсы переезжают.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root

    // Пока применяются правила, фокус может переезжать между мониторами.
    // Лаунчеры в это время не закрываем.
    property bool suspendFocusClose: false

    function monitorList() {
        const list = Hyprland.monitors.values;
        return list ? list : [];
    }

    function effectiveMain(monitors) {
        if (MainMonitor.name !== "") {
            for (let i = 0; i < monitors.length; i++) {
                if (monitors[i] && monitors[i].name === MainMonitor.name)
                    return MainMonitor.name;
            }
        }
        return monitors.length > 0 ? monitors[0].name : "";
    }

    function luaString(value) {
        return '"' + String(value).replace(/\\/g, "\\\\")
            .replace(/"/g, '\\"') + '"';
    }

    function apply() {
        const monitors = root.monitorList();
        if (monitors.length === 0) {
            root.suspendFocusClose = false;
            retryTimer.restart();
            return;
        }

        const mainName = root.effectiveMain(monitors);
        if (mainName === "") {
            root.suspendFocusClose = false;
            return;
        }

        let secondName = "";
        for (let i = 0; i < monitors.length; i++) {
            if (monitors[i] && monitors[i].name !== mainName) {
                secondName = monitors[i].name;
                break;
            }
        }

        // Правила для новых воркспейсов
        const rules = [];
        for (let i = 1; i <= 10; i++) {
            const target = i <= 5 ? mainName : secondName;
            if (target === "")
                continue;
            rules.push("hl.workspace_rule({ workspace = "
                + root.luaString(String(i))
                + ", persistent = true, monitor = "
                + root.luaString(target) + " })");
        }
        if (rules.length > 0) {
            root.suspendFocusClose = true;
            Quickshell.execDetached(["hyprctl", "eval", rules.join("\n")]);
        }

        // После смены правил Hyprland может оставить на мониторе
        // пустой воркспейс вне диапазона. Переводим его в свой диапазон.
        fixTimer.restart();
    }

    function fixActiveWorkspaces() {
        const monitors = root.monitorList();
        if (monitors.length === 0) {
            root.suspendFocusClose = false;
            return;
        }

        const mainName = root.effectiveMain(monitors);
        let secondName = "";
        for (let i = 0; i < monitors.length; i++) {
            if (monitors[i] && monitors[i].name !== mainName) {
                secondName = monitors[i].name;
                break;
            }
        }

        const workspaces = Hyprland.workspaces.values;
        let fixed = false;

        // Сначала второй монитор, затем главный: фокус остаётся на главном
        const targets = [
            { name: secondName, first: 6, last: 10 },
            { name: mainName, first: 1, last: 5 }
        ];

        for (let i = 0; i < targets.length; i++) {
            const target = targets[i];
            if (target.name === "")
                continue;

            let monitor = null;
            for (let j = 0; j < monitors.length; j++) {
                if (monitors[j] && monitors[j].name === target.name) {
                    monitor = monitors[j];
                    break;
                }
            }
            if (!monitor)
                continue;

            const ipc = monitor.lastIpcObject;
            const active = ipc && ipc.activeWorkspace
                ? ipc.activeWorkspace.id : -1;
            if (active >= target.first && active <= target.last)
                continue;

            let pick = target.first;
            if (workspaces) {
                for (let j = 0; j < workspaces.length; j++) {
                    const workspace = workspaces[j];
                    if (workspace && workspace.monitor
                            && workspace.monitor.name === target.name
                            && workspace.id >= target.first
                            && workspace.id <= target.last) {
                        pick = workspace.id;
                        break;
                    }
                }
            }

            Quickshell.execDetached(["hyprctl", "eval",
                "hl.dispatch(hl.dsp.focus({ monitor = "
                + root.luaString(target.name) + " }))\n"
                + "hl.dispatch(hl.dsp.focus({ workspace = "
                + root.luaString(String(pick)) + " }))"
            ]);
            fixed = true;
        }

        if (!fixed) {
            root.suspendFocusClose = false;
            return;
        }

        // Вернуть фокус на главный монитор
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.dispatch(hl.dsp.focus({ monitor = "
            + root.luaString(mainName) + " }))"
        ]);
        suspendResetTimer.restart();
    }

    function schedule() {
        retryTimer.restart();
    }

    Component.onCompleted: root.schedule()

    Connections {
        target: MainMonitor

        function onNameChanged() {
            root.schedule();
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "monitoradded"
                    || event.name === "monitorremoved"
                    || event.name === "configreloaded")
                root.schedule();
        }
    }

    Timer {
        id: retryTimer

        interval: 350
        repeat: false
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
            root.apply();
        }
    }

    Timer {
        id: fixTimer

        interval: 500
        repeat: false
        onTriggered: {
            Hyprland.refreshMonitors();
            root.fixActiveWorkspaces();
        }
    }

    Timer {
        id: suspendResetTimer

        interval: 400
        repeat: false
        onTriggered: root.suspendFocusClose = false
    }
}
