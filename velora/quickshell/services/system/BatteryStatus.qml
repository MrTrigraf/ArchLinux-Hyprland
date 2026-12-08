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

    // Секунды до опустошения или полного заряда; 0 — время неизвестно
    readonly property real timeToEmpty: root.available
        ? root.device.timeToEmpty : 0

    readonly property real timeToFull: root.available
        ? root.device.timeToFull : 0

    // Источник питания и здоровье батареи
    readonly property bool onBattery: UPower.onBattery
    readonly property bool healthSupported: root.available
        && root.device.healthSupported
    readonly property int health: root.healthSupported
        ? Math.round(root.device.healthPercentage) : 0

    // Значок заряда: заполненность иконки по проценту
    readonly property string glyph: {
        if (!root.available)
            return "battery_unknown";
        if (root.charging)
            return "battery_charging_full";
        const p = root.percentage;
        if (p >= 95)
            return "battery_full";
        if (p >= 80)
            return "battery_6_bar";
        if (p >= 65)
            return "battery_5_bar";
        if (p >= 50)
            return "battery_4_bar";
        if (p >= 35)
            return "battery_3_bar";
        if (p >= 20)
            return "battery_2_bar";
        return "battery_1_bar";
    }
}
