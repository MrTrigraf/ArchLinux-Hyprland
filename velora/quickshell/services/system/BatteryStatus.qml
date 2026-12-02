// Состояние аккумулятора через UPower.
// Модуль показывается только на машинах с настоящей батареей.
// UPowerDevice.percentage в Quickshell приходит долей 0.0..1.0,
// поэтому наружу отдаётся целый процент.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property var device: UPower.displayDevice

    // isLaptopBattery: тип Battery и powerSupply = true.
    // ready: у displayDevice статистика появляется не сразу.
    readonly property bool available: root.device !== null
        && root.device.ready && root.device.isLaptopBattery

    readonly property real fraction: root.available
        ? root.device.percentage : 0

    readonly property int percentage: root.available
        ? Math.round(root.fraction * 100) : 0

    readonly property bool charging: root.available
        && root.device.state === UPowerDeviceState.Charging
}
