// Состояние Wi-Fi: наличие устройства, включение, подключение, сигнал.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    // Первое Wi-Fi устройство
    readonly property var wifiDevice: {
        const list = Networking.devices.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i].type === DeviceType.Wifi)
                return list[i];
        }
        return null;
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

    // Сигнал 0.0..1.0
    readonly property real signalStrength: {
        if (!root.connectedNetwork)
            return 0;
        const s = root.connectedNetwork.signalStrength;
        return s === undefined ? 0 : s;
    }
}
