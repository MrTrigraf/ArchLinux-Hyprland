// Экран, на котором открыт лаунчер.
// Лаунчеры не дублируются на все мониторы: открывается только на одном.
// При смене фокуса на другой монитор лаунчер закрывается.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.system

Singleton {
    id: root

    // Имя монитора, на котором открыт лаунчер
    property string monitor: ""

    readonly property bool anyOpened: ThemeLauncherState.opened
        || AppLauncherState.opened
        || CalendarLauncherState.opened
        || ControlCenterState.opened

    function focusedName() {
        const focused = Hyprland.focusedMonitor;
        return focused ? focused.name : "";
    }

    // Открыть на мониторе клика: сначала фокусируем его
    function beginForScreen(name) {
        if (!name) {
            root.beginFocused();
            return;
        }
        root.monitor = name;
        // hyprctl dispatch с Lua-конфигом принимает Lua-выражение,
        // поэтому фокус ставим через eval.
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.dispatch(hl.dsp.focus({ monitor = \""
            + String(name).replace(/\\/g, "\\\\")
                .replace(/"/g, '\\"') + "\" }))"
        ]);
    }

    // Открыть на мониторе с активным окном
    function beginFocused() {
        root.monitor = root.focusedName();
    }

    function closeAll() {
        ThemeLauncherState.close();
        AppLauncherState.close();
        CalendarLauncherState.close();
        ControlCenterState.close();
    }

    function sync() {
        if (root.anyOpened && root.monitor === "")
            root.monitor = root.focusedName();
    }

    Connections {
        target: Hyprland

        function onFocusedMonitorChanged() {
            if (!root.anyOpened || root.monitor === "")
                return;
            if (WorkspaceMonitors.suspendFocusClose)
                return;
            if (root.focusedName() !== root.monitor)
                root.closeAll();
        }
    }

    Connections {
        target: ThemeLauncherState
        function onOpenedChanged() {
            root.sync();
        }
    }

    Connections {
        target: AppLauncherState
        function onOpenedChanged() {
            root.sync();
        }
    }

    Connections {
        target: CalendarLauncherState
        function onOpenedChanged() {
            root.sync();
        }
    }

    Connections {
        target: ControlCenterState
        function onOpenedChanged() {
            root.sync();
        }
    }
}
