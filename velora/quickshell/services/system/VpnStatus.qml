// VPN-профили NetworkManager.
// Список читается через nmcli, обновляется по nmcli monitor.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var profiles: []
    readonly property var activeProfiles: root.profiles.filter(p => p.active)
    readonly property bool anyActive: root.activeProfiles.length > 0

    function parseConnections(stdout) {
        const lines = stdout.split("\n").filter(s => s.length > 0);
        const allowedTypes = ["vpn", "wireguard"];
        const result = [];
        for (let i = 0; i < lines.length; i++) {
            const safe = lines[i].replace(/\\:/g, "\x00");
            const fields = safe.split(":").map(function(part) {
                return part.replace(/\x00/g, ":");
            });
            if (fields.length < 4)
                continue;
            const name = fields[0];
            const uuid = fields[1];
            const type = fields[2];
            const device = fields[3];
            if (allowedTypes.indexOf(type) < 0)
                continue;
            result.push({
                name: name,
                uuid: uuid,
                type: type,
                active: device.length > 0,
                device: device
            });
        }
        return result;
    }

    Process {
        id: listProc
        command: ["nmcli", "-t", "-f", "NAME,UUID,TYPE,DEVICE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: root.profiles = root.parseConnections(text)
        }
    }

    function refresh() {
        listProc.running = true;
    }

    Component.onCompleted: root.refresh()

    // Живые обновления профилей
    Process {
        id: monitorProc
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: root.refresh()
        }
    }

    function connectProfile(uuid) {
        if (!uuid)
            return;
        Quickshell.execDetached(["nmcli", "connection", "up", "uuid", uuid]);
    }

    function disconnectProfile(uuid) {
        if (!uuid)
            return;
        Quickshell.execDetached(["nmcli", "connection", "down", "uuid", uuid]);
    }

    // Редактор профилей: открывает список подключений и форму создания
    function openEditor() {
        Quickshell.execDetached(["nm-connection-editor"]);
    }
}
