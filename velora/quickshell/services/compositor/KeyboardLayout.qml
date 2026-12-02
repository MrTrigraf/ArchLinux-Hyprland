// Текущая раскладка клавиатуры Hyprland.
// Начальное значение — hyprctl devices, обновления — событие activelayout.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    // Длинное имя из Hyprland: "English (US)", "Russian", ...
    property string currentLayoutLong: ""

    // Короткое имя для бара: EN, RU или первые две буквы
    readonly property string shortName: shortNameOf(currentLayoutLong)

    function shortNameOf(longName) {
        if (!longName || longName.length === 0)
            return "??";
        const s = longName.toLowerCase();
        if (s.indexOf("english") !== -1)
            return "EN";
        if (s.indexOf("russian") !== -1)
            return "RU";
        return longName.substring(0, 2).toUpperCase();
    }

    // Начальное состояние: клавиатура с main: true
    Process {
        id: initialQuery
        command: ["hyprctl", "-j", "devices"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text);
                    const keyboards = data.keyboards || [];
                    let mainKb = null;
                    for (let i = 0; i < keyboards.length; i++) {
                        if (keyboards[i].main) {
                            mainKb = keyboards[i];
                            break;
                        }
                    }
                    if (!mainKb && keyboards.length > 0)
                        mainKb = keyboards[0];
                    if (mainKb && mainKb.active_keymap)
                        root.currentLayoutLong = mainKb.active_keymap;
                } catch (e) {
                    console.warn("KeyboardLayout: не удалось разобрать hyprctl devices:", e);
                }
            }
        }
    }

    // Обновления: событие activelayout, данные "KEYBOARD,LAYOUT"
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name !== "activelayout")
                return;
            const parts = event.parse(2);
            if (parts && parts.length >= 2)
                root.currentLayoutLong = parts[1];
        }
    }
}
