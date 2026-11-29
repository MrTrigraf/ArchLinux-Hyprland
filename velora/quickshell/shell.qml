//@ pragma ShellId velora

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services.desktop
import qs.surfaces.bar
import qs.surfaces.launcher

ShellRoot {
    // Управление окном обоев и тем через qs ipc
    IpcHandler {
        target: "launcher"

        function toggle(): void {
            LauncherState.toggle();
        }

        function open(): void {
            LauncherState.open();
        }

        function close(): void {
            LauncherState.close();
        }

        function applyTheme(name: string): void {
            ThemeList.apply(name);
        }
    }
    // lastIpcObject заполняется только после refreshMonitors().
    // Один вызов может потеряться: на старте модуль Hyprland ещё не подключён.
    Component.onCompleted: Hyprland.refreshMonitors()

    // Повторяем запрос, пока мониторы не получат физические размеры.
    // Останавливается, когда данные пришли или после 12 попыток.
    Timer {
        id: monitorRefresh
        interval: 500
        repeat: true
        running: true
        property int attempts: 0
        readonly property int maxAttempts: 12

        function dataReady() {
            const list = Hyprland.monitors.values;
            if (list.length === 0)
                return false;
            for (let i = 0; i < list.length; i++) {
                const ipc = list[i].lastIpcObject;
                if (!ipc || !ipc.physicalWidth || !ipc.physicalHeight)
                    return false;
            }
            return true;
        }

        onTriggered: {
            if (dataReady()) {
                running = false;
                return;
            }
            Hyprland.refreshMonitors();
            attempts += 1;
            if (attempts >= maxAttempts) {
                running = false;
                if (!dataReady()) {
                    for (let i = 0; i < Quickshell.screens.length; i++)
                        console.warn("[Metrics] fallback factor = 1 для экрана",
                            Quickshell.screens[i].name);
                }
            }
        }
    }

    // Один бар на каждый экран.
    // modelData объявлен в делегате: Variants заполняет его сам.
    Variants {
        model: Quickshell.screens

        delegate: BarMain {
            property ShellScreen modelData
            targetScreen: modelData
            // Если данные так и не пришли — показать бар с factor = 1
            forceVisible: monitorRefresh.attempts >= monitorRefresh.maxAttempts
        }
    }

    // Прозрачный слой: клик по свободной области закрывает окно обоев и тем
    Variants {
        model: Quickshell.screens

        delegate: LauncherBackdrop {
            property ShellScreen modelData
            targetScreen: modelData
        }
    }
}
