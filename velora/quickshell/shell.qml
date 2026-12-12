//@ pragma ShellId velora
//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.services.desktop
import qs.services.system
import qs.surfaces.bar
import qs.theme

ShellRoot {
    // Сервер уведомлений должен стартовать вместе с оболочкой,
    // а не при первом открытии Control Center
    readonly property var notifications: Notifications

    // Наблюдение за разрядом батареи: UPower сам уведомления не шлёт
    readonly property var batteryNotifier: BatteryNotifier

    // Менеджер мониторов живёт с начала сессии: слушает события
    // и держит настройки загруженными
    readonly property var display: DisplayManager

    // Яркость мониторов: внутренняя панель и DDC/CI
    readonly property var monitorBrightness: MonitorBrightness

    // Ночной режим: hyprsunset, состояние в JSON
    readonly property var nightMode: NightMode

    // Привязка workspace 1–5 / 6–10 к выбранному главному монитору
    readonly property var workspaceMonitors: WorkspaceMonitors

    // Окно обоев и тем
    IpcHandler {
        target: "theme"

        function toggle(): void {
            LauncherHost.beginFocused();
            ThemeLauncherState.toggle();
        }

        function open(): void {
            LauncherHost.beginFocused();
            ThemeLauncherState.open();
        }

        function close(): void {
            ThemeLauncherState.close();
        }

        function applyTheme(name: string): void {
            ThemeList.apply(name);
        }
    }

    // Лаунчер приложений и файлов
    IpcHandler {
        target: "applauncher"

        function apps(): void {
            LauncherHost.beginFocused();
            AppLauncherState.open("apps");
        }

        function files(): void {
            LauncherHost.beginFocused();
            AppLauncherState.open("files");
        }

        function close(): void {
            AppLauncherState.close();
        }
    }

    // Окно календаря
    IpcHandler {
        target: "calendar"

        function toggle(): void {
            LauncherHost.beginFocused();
            CalendarLauncherState.toggle();
        }

        function open(): void {
            LauncherHost.beginFocused();
            CalendarLauncherState.open();
        }

        function close(): void {
            CalendarLauncherState.close();
        }
    }

    // Control Center
    IpcHandler {
        target: "controlcenter"

        function toggle(): void {
            LauncherHost.beginFocused();
            ControlCenterState.toggle();
        }

        function open(): void {
            LauncherHost.beginFocused();
            ControlCenterState.open();
        }

        function close(): void {
            ControlCenterState.close();
        }
    }

    // Уведомления
    IpcHandler {
        target: "notifications"

        function toggleDnd(): void {
            Notifications.toggleDoNotDisturb();
        }

        function toggleSound(): void {
            Notifications.toggleSoundMuted();
        }

        function dismissAll(): void {
            Notifications.dismissAll();
        }

        function clearHistory(): void {
            Notifications.clearHistory();
        }

        function clearAll(): void {
            Notifications.clearAll();
        }
    }

    // Игровой режим
    IpcHandler {
        target: "gamemode"

        function on(): void {
            GameModeState.enable();
        }

        function off(): void {
            GameModeState.disable();
        }

        function toggle(): void {
            GameModeState.toggle();
        }
    }

    // Менеджер мониторов
    IpcHandler {
        target: "display"

        function apply(output: string, scale: string, mode: string): void {
            const value = scale === "auto" ? "auto" : Number(scale);
            DisplayManager.apply(output, value, mode);
        }

        function refresh(): void {
            DisplayManager.refresh();
        }

        function position(output: string, value: string): void {
            DisplayManager.applyPatch(output, { position: value });
        }

        function transform(output: string, value: int): void {
            DisplayManager.applyPatch(output, { transform: value });
        }

        function disabled(output: string, value: bool): void {
            DisplayManager.applyPatch(output, { disabled: value });
        }

        function layout(first: string, firstPosition: string,
                second: string, secondPosition: string): void {
            DisplayManager.applyLayout([
                { output: first, position: firstPosition },
                { output: second, position: secondPosition }
            ]);
        }

        function scale(output: string, value: string): void {
            const scaleValue = value === "auto" ? "auto" : Number(value);
            DisplayManager.applyScaleLayout(output, scaleValue);
        }

        function disable(output: string): void {
            DisplayManager.disableOutput(output);
        }

        function enable(output: string): void {
            DisplayManager.enableOutput(output);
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

    // Новый монитор не всегда получает обои сам: awww создаёт слой
    // для существующих выходов. Повторяем установку после hotplug.
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "monitoradded")
                wallpaperTimer.restart();
        }
    }

    Timer {
        id: wallpaperTimer

        interval: 500
        repeat: false
        onTriggered: {
            if (Theme.wallpaperPath !== "") {
                Quickshell.execDetached([
                    "awww", "img",
                    "--transition-type", "fade",
                    "--transition-duration", "0.4",
                    "--transition-fps", "60",
                    Theme.wallpaperPath
                ]);
            }
        }
    }

    // Защита от простоя привязана к отдельной поверхности, а не к бару:
    // в fullscreen бар скрывается, его surface перестаёт быть mapped,
    // и Hyprland снимает idle-ингибитор. Крошечная поверхность на нижнем
    // слое остаётся mapped и держит ингибитор, не мешая fullscreen.
    PanelWindow {
        id: idleInhibitSurface

        visible: true
        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        color: Qt.rgba(0, 0, 0, 0.01)
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: false
        WlrLayershell.layer: WlrLayer.Bottom
        anchors {
            bottom: true
            right: true
        }
        implicitWidth: 1
        implicitHeight: 1
        focusable: false

        IdleInhibitor {
            window: idleInhibitSurface
            enabled: IdleInhibitState.enabled
        }
    }

    // Один бар на каждый экран: он же раскрывается в любой лаунчер.
    // modelData объявлен в делегате: Variants заполняет его сам.
    Variants {
        model: Quickshell.screens

        delegate: BarMain {
            property ShellScreen modelData
            targetScreen: modelData
            // Лаунчер уведомлений показывается только на главном мониторе
            mainScreen: {
                if (!modelData)
                    return false;
                const screens = Quickshell.screens;
                if (screens.length === 0)
                    return false;
                if (MainMonitor.name !== "") {
                    for (let i = 0; i < screens.length; i++) {
                        if (screens[i] && screens[i].name === MainMonitor.name)
                            return modelData.name === MainMonitor.name;
                    }
                }
                return screens[0] ? modelData.name === screens[0].name : false;
            }
            // Если данные так и не пришли — показать бар с factor = 1
            forceVisible: monitorRefresh.attempts >= monitorRefresh.maxAttempts
            // Главный монитор: workspace 1–5, второй: 6–10
            workspaceFirst: mainScreen ? 1 : 6
            workspaceLast: mainScreen ? 5 : 10
        }
    }

    // Прозрачный слой: клик по свободной области закрывает любой лаунчер
    Variants {
        model: Quickshell.screens

        delegate: LauncherBackdrop {
            property ShellScreen modelData
            targetScreen: modelData
        }
    }
}
