// Состояние Bluetooth: адаптер, устройства, список и действия.
// Один раз за загрузку системы адаптер выключается.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: root.adapter !== null
    readonly property bool enabled: root.available && root.adapter.enabled
    readonly property bool discovering: root.available && root.adapter.discovering

    // Мягкая блокировка rfkill: BlueZ не включит адаптер, пока блок стоит.
    readonly property bool blocked: root.available
        && root.adapter.state === BluetoothAdapterState.Blocked

    // Подключённое устройство: проверяем флаг connected,
    // а не только присутствие в модели
    readonly property var connectedDevice: {
        const list = Bluetooth.devices.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i].connected)
                return list[i];
        }
        return null;
    }

    readonly property string deviceName: {
        if (!root.connectedDevice)
            return "";
        return root.connectedDevice.deviceName || root.connectedDevice.name || "";
    }

    // Все известные устройства адаптера
    readonly property var devices: root.adapter ? root.adapter.devices.values : []

    // Подключённые, затем сопряжённые, затем по имени
    readonly property var sortedDevices: {
        const list = root.devices.slice();
        list.sort(function(a, b) {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.paired !== b.paired)
                return a.paired ? -1 : 1;
            const an = (a.name || a.deviceName || "").toLowerCase();
            const bn = (b.name || b.deviceName || "").toLowerCase();
            return an < bn ? -1 : (an > bn ? 1 : 0);
        });
        return list;
    }

    // Имя значка Material Symbols по типу устройства
    function deviceGlyph(device) {
        if (!device)
            return "bluetooth";
        const icon = (device.icon || "").toLowerCase();
        if (icon.indexOf("head") >= 0 || icon.indexOf("audio") >= 0)
            return "headphones";
        if (icon.indexOf("keyboard") >= 0)
            return "keyboard";
        if (icon.indexOf("mouse") >= 0)
            return "mouse";
        if (icon.indexOf("phone") >= 0)
            return "smartphone";
        return "bluetooth";
    }

    function togglePower() {
        if (!root.available)
            return;
        if (root.adapter.enabled) {
            root.adapter.enabled = false;
            return;
        }
        // Включение: сначала снять rfkill-блок, иначе BlueZ ответит ошибкой
        unblockProc.running = false;
        unblockProc.running = true;
    }

    function setDiscovery(on) {
        if (root.available)
            root.adapter.discovering = on;
    }

    function toggleDiscovery() {
        if (root.available)
            root.adapter.discovering = !root.adapter.discovering;
    }

    function connectDevice(device) {
        if (device && !device.connected)
            device.connect();
    }

    function disconnectDevice(device) {
        if (device && device.connected)
            device.disconnect();
    }

    function pairDevice(device) {
        if (device)
            device.pair();
    }

    function forgetDevice(device) {
        if (device)
            device.forget();
    }

    function openSettings() {
        Quickshell.execDetached(["blueman-manager"]);
    }

    // Снятие rfkill-блока перед включением адаптера.
    // Разрешение даётся ACL на /dev/rfkill, root не нужен.
    Process {
        id: unblockProc
        command: ["rfkill", "unblock", "bluetooth"]
        onExited: (code) => {
            if (code !== 0)
                console.warn("[BluetoothStatus] rfkill unblock exit=" + code);
            if (root.adapter && !root.adapter.enabled)
                root.adapter.enabled = true;
        }
    }

    // ==== Выключение адаптера один раз за загрузку ====
    // Маркер хранит boot_id, при котором адаптер уже выключали.
    // Перезапуск Quickshell в той же загрузке повторно не выключает.
    property string bootId: ""
    property bool bootPolicyDone: false

    function applyBootPolicy() {
        if (root.bootPolicyDone || root.bootId === "")
            return;
        if (!root.adapter)
            return;
        root.bootPolicyDone = true;
        if (bootStateData.bootId === root.bootId)
            return;
        bootStateData.bootId = root.bootId;
        if (root.adapter.enabled)
            root.adapter.enabled = false;
    }

    onAdapterChanged: root.applyBootPolicy()

    FileView {
        path: "/proc/sys/kernel/random/boot_id"
        watchChanges: false

        onLoadedChanged: {
            if (loaded) {
                root.bootId = String(text()).trim();
                root.applyBootPolicy();
            }
        }
    }

    FileView {
        id: bootState
        path: Quickshell.statePath("bluetooth-boot.json")
        watchChanges: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: bootStateData
            property string bootId: ""
        }
    }
}
