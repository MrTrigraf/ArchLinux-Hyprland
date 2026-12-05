// Состояние лаунчера уведомлений.
// Новое уведомление разворачивает бар в окно с одним уведомлением.
// Время показа зависит от группы; критическое окно само не закрывается.
// Пока курсор внутри, таймер стоит; после ухода отсчёт начинается заново.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property bool opened: false

    // Уведомление, которое сейчас показано: новое меняет текст на месте
    property var shown: null

    // Курсор внутри уведомления
    property bool hovered: false

    // Показ уведомления. Если открыт другой лаунчер, не мешаем
    // пользователю: уведомление остаётся в Control Center.
    function show() {
        if (ThemeLauncherState.opened || AppLauncherState.opened
                || CalendarLauncherState.opened || ControlCenterState.opened)
            return;
        root.shown = Notifications.current;
        root.opened = true;
        // Курсор уже внутри карточки: новый текст не должен
        // запускать автоскрытие под курсором
        if (root.hovered) {
            hideTimer.stop();
            return;
        }
        root.restartTimer();
    }

    function open() {
        ThemeLauncherState.close();
        AppLauncherState.close();
        CalendarLauncherState.close();
        ControlCenterState.close();
        root.shown = Notifications.current;
        root.opened = true;
        root.restartTimer();
    }

    function close() {
        // Снимаем паузу срока: уведомление живёт дальше по своему таймеру
        if (root.hovered && root.shown !== null)
            Notifications.hold(root.shown, false);
        root.opened = false;
        root.hovered = false;
        hideTimer.stop();
    }

    function toggle() {
        if (root.opened)
            root.close();
        else
            root.open();
    }

    // Отсчёт по группе текущего уведомления. 0 — автосакрытия нет.
    function restartTimer() {
        if (!root.opened)
            return;
        const ms = Notifications.currentDisplayTime;
        if (ms <= 0) {
            hideTimer.stop();
            return;
        }
        hideTimer.interval = ms;
        hideTimer.restart();
    }

    // Наведение: пауза показа и срока жизни. Уход: отсчёт с начала.
    function setHovered(value) {
        if (root.hovered === value)
            return;
        root.hovered = value;
        if (!root.opened)
            return;
        if (root.shown !== null)
            Notifications.hold(root.shown, value);
        if (value) {
            hideTimer.stop();
            return;
        }
        root.restartTimer();
    }

    Timer {
        id: hideTimer

        onTriggered: root.close()
    }

    // Показ сменился, пока бар раскрыт: текст меняется на месте,
    // отсчёт начинается заново. Истечение старых уведомлений
    // в очереди отсчёт не сбрасывает.
    Connections {
        target: Notifications

        function onCurrentChanged() {
            if (!root.opened)
                return;
            if (Notifications.current === root.shown)
                return;
            const previous = root.shown;
            root.shown = Notifications.current;
            if (root.hovered) {
                if (previous !== null)
                    Notifications.hold(previous, false);
                if (root.shown !== null)
                    Notifications.hold(root.shown, true);
                hideTimer.stop();
            } else {
                root.restartTimer();
            }
        }
    }
}
