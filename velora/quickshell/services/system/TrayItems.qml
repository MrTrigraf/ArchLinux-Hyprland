// Элементы системного лотка. Модель отдаётся как есть:
// Repeater принимает ObjectModel, обновления приходят автоматически.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Singleton {
    readonly property var items: SystemTray.items
    readonly property int count: SystemTray.items.values.length
}
