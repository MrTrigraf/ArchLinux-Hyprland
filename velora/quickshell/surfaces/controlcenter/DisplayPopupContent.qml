// Содержимое попапа Display: карточки мониторов.
// Масштаб меняется на карточке, разрешение раскрывается стрелкой.
import QtQuick
import Quickshell.Hyprland
import qs.services.desktop
import qs.services.system
import qs.theme

Item {
    id: root

    property real factor: 1

    // Какой монитор раскрыт: пустая строка — все карточки свёрнуты
    property string expandedOutput: ""

    // У какой карточки раскрыты кнопки поворота
    property string rotationOutput: ""

    readonly property var monitors: {
        const list = Hyprland.monitors.values;
        return list ? list : [];
    }
    readonly property int cardGap: Math.round(config.displayCardGap * root.factor)

    // Отключённые мониторы: Hyprland не отдаёт их в active monitors.
    readonly property var disabledMonitors: {
        const result = [];
        const map = DisplayManager.settings;
        for (const key in map) {
            if (map[key] && map[key].disabled)
                result.push(key);
        }
        result.sort();
        return result;
    }

    ControlCenterConfig {
        id: config
    }

    function hasMonitor(name) {
        for (let i = 0; i < root.monitors.length; i++) {
            if (root.monitors[i].name === name)
                return true;
        }
        return false;
    }

    // Главный монитор: сохранённый, иначе текущий в фокусе
    function ensureMain() {
        const list = root.monitors;
        if (list.length === 0)
            return;
        if (MainMonitor.name !== "") {
            for (let i = 0; i < list.length; i++) {
                if (list[i].name === MainMonitor.name)
                    return;
            }
        }
        let pick = list[0].name;
        for (let i = 0; i < list.length; i++) {
            if (list[i].focused) {
                pick = list[i].name;
                break;
            }
        }
        MainMonitor.setMonitor(pick);
    }

    Component.onCompleted: root.ensureMain()

    Timer {
        interval: 300
        running: true
        repeat: false
        onTriggered: root.ensureMain()
    }

    // Монитор исчез: свёрнуть его карточку
    onMonitorsChanged: {
        if (root.expandedOutput !== "" && !root.hasMonitor(root.expandedOutput))
            root.expandedOutput = "";
        if (root.rotationOutput !== "" && !root.hasMonitor(root.rotationOutput))
            root.rotationOutput = "";
        root.ensureMain();
    }

    DisplayLayoutMap {
        id: layoutMap

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        factor: root.factor
        monitors: root.monitors
        mainName: MainMonitor.name

        onLayoutRequested: (entries) => {
            DisplayManager.applyLayout(entries);
        }
    }

    Flickable {
        id: listFlick

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: layoutMap.top
        anchors.bottomMargin: Math.round(config.displayMapGap * root.factor)
        clip: true
        contentWidth: width
        contentHeight: listColumn.height
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        // Клик по свободному месту закрывает раскрытый список режимов
        TapHandler {
            acceptedButtons: Qt.LeftButton
            onTapped: {
                if (root.expandedOutput !== "")
                    root.expandedOutput = "";
                if (root.rotationOutput !== "")
                    root.rotationOutput = "";
            }
        }

        Column {
            id: listColumn

            width: listFlick.width
            spacing: root.cardGap

            Repeater {
                model: root.monitors

                DisplayMonitorCard {
                    required property var modelData

                    width: listColumn.width
                    monitor: modelData
                    factor: root.factor
                    isMain: MainMonitor.name === modelData.name
                    expanded: root.expandedOutput === modelData.name
                    rotationExpanded: root.rotationOutput === modelData.name
                    canDisable: root.monitors.length > 1

                    onExpandRequested: {
                        const opening = root.expandedOutput !== modelData.name;
                        root.expandedOutput = opening ? modelData.name : "";
                        if (opening)
                            root.rotationOutput = "";
                    }
                    onRotationRequested: {
                        const opening = root.rotationOutput !== modelData.name;
                        root.rotationOutput = opening ? modelData.name : "";
                        if (opening)
                            root.expandedOutput = "";
                    }
                    onRotationApplied: ControlCenterState.close()
                    onCollapseRequested: {
                        root.expandedOutput = "";
                        root.rotationOutput = "";
                    }
                    onMainRequested: MainMonitor.setMonitor(modelData.name)
                    onToggleDisabledRequested: DisplayManager.disableOutput(
                        modelData.name)
                }
            }

            Repeater {
                model: root.disabledMonitors

                DisplayDisabledMonitor {
                    required property var modelData

                    width: listColumn.width
                    factor: root.factor
                    name: modelData

                    onEnableRequested: DisplayManager.enableOutput(modelData)
                }
            }

            // Последний блок списка: ночной режим
            DisplayNightMode {
                width: listColumn.width
                factor: root.factor
            }
        }
    }

    Text {
        anchors.centerIn: listFlick
        visible: root.monitors.length === 0
        text: "Нет мониторов"
        color: Theme.selectionForeground
        font.family: Style.fontFamily
        font.pixelSize: Math.round(config.displayLabelFontSize * root.factor)
    }
}
