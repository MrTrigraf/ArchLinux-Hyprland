// Значок Wi-Fi со степенью сигнала.
import QtQuick
import qs.services.system
import qs.theme

Text {
    id: root

    // Множитель размера экрана
    property real factor: 1

    // Размер значка в design-пикселях при 96 PPI
    readonly property int iconSize: 16

    // Глиф по состоянию сети: кабель, Wi-Fi или нет связи
    readonly property string glyph: {
        if (NetworkStatus.wiredPrimary)
            return "lan";
        if (!NetworkStatus.available)
            return "signal_wifi_off";
        if (!NetworkStatus.enabled)
            return "wifi_off";
        if (!NetworkStatus.connected)
            return "signal_wifi_0_bar";

        const s = NetworkStatus.signalStrength;
        if (s >= 0.75)
            return "signal_wifi_4_bar";
        if (s >= 0.50)
            return "network_wifi_3_bar";
        if (s >= 0.25)
            return "network_wifi_2_bar";
        return "network_wifi_1_bar";
    }

    text: glyph
    color: Theme.foreground
    font.family: Style.iconFamily
    font.pixelSize: Math.round(iconSize * factor)
    font.variableAxes: ({
        "FILL": 0,
        "wght": 400,
        "GRAD": 0,
        "opsz": 24
    })
}
