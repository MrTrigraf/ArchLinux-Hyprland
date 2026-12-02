// Состояние сети: Wi-Fi, кабель, подключение и наличие интернета.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    // Первое Wi-Fi устройство: подключённое приоритетнее
    readonly property var wifiDevice: {
        const list = Networking.devices.values;
        let fallback = null;
        for (let i = 0; i < list.length; i++) {
            if (list[i].type !== DeviceType.Wifi)
                continue;
            if (list[i].connected)
                return list[i];
            if (!fallback)
                fallback = list[i];
        }
        return fallback;
    }

    readonly property bool available: wifiDevice !== null
    readonly property bool enabled: available && Networking.wifiEnabled

    // Подключённая сеть этого устройства
    readonly property var connectedNetwork: {
        if (!root.wifiDevice)
            return null;
        const nets = root.wifiDevice.networks.values;
        for (let i = 0; i < nets.length; i++) {
            if (nets[i].connected)
                return nets[i];
        }
        return null;
    }

    readonly property bool connected: connectedNetwork !== null

    // Первое проводное устройство: подключённое приоритетнее
    readonly property var wiredDevice: {
        const list = Networking.devices.values;
        let fallback = null;
        for (let i = 0; i < list.length; i++) {
            if (list[i].type !== DeviceType.Wired)
                continue;
            if (list[i].connected)
                return list[i];
            if (!fallback)
                fallback = list[i];
        }
        return fallback;
    }

    readonly property bool wiredConnected: root.wiredDevice !== null
        && root.wiredDevice.connected

    // Активное подключение: кабель приоритетнее Wi-Fi
    readonly property bool wiredPrimary: root.wiredConnected
    readonly property bool wifiPrimary: !root.wiredConnected && root.connected

    // Наличие интернета по проверке NetworkManager.
    // Full — выход в интернет есть. Portal и Limited — только локальная сеть.
    readonly property bool internet: Networking.connectivity === NetworkConnectivity.Full

    // Есть ли хоть какое-то подключение
    readonly property bool linkUp: root.wiredPrimary || root.wifiPrimary

    // Сигнал 0.0..1.0
    readonly property real signalStrength: {
        if (!root.connectedNetwork)
            return 0;
        const s = root.connectedNetwork.signalStrength;
        return s === undefined ? 0 : s;
    }

    // Доступные сети: активная сверху, остальные по силе сигнала
    readonly property var networks: root.wifiDevice
        ? root.wifiDevice.networks.values : []

    readonly property var sortedNetworks: {
        const arr = root.networks.slice();
        const active = root.connectedNetwork;
        arr.sort(function(a, b) {
            if (a === active)
                return -1;
            if (b === active)
                return 1;
            return (b.signalStrength || 0) - (a.signalStrength || 0);
        });
        return arr;
    }

    // Включение Wi-Fi
    function toggleWifi() {
        if (root.available)
            Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    // Сканирование сетей
    function setScanning(on) {
        if (root.wifiDevice)
            root.wifiDevice.scannerEnabled = on;
    }

    function connectNetwork(net) {
        if (net)
            net.connect();
    }

    function connectWithPsk(net, psk) {
        if (net && net.connectWithPsk)
            net.connectWithPsk(psk);
    }

    function disconnectWifi() {
        if (root.wifiDevice)
            root.wifiDevice.disconnect();
    }
}
