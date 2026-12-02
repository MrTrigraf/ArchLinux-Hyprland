// Звук: общая громкость, устройства вывода и ввода, приложения.
// Основано на моделях kanagawa-paper, переписано под Velora.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    // ==== Устройства по умолчанию ====
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    readonly property real volume: root.sink?.audio?.volume ?? 0
    readonly property bool muted: root.sink?.audio?.muted ?? false
    readonly property real inputVolume: root.source?.audio?.volume ?? 0
    readonly property bool inputMuted: root.source?.audio?.muted ?? false

    // ==== Все устройства вывода ====
    readonly property var sinks: {
        const result = [];
        const list = Pipewire.nodes.values;
        for (let i = 0; i < list.length; i++) {
            const node = list[i];
            if (node.audio && node.isSink && !node.isStream)
                result.push(node);
        }
        return result;
    }

    // ==== Все устройства ввода ====
    readonly property var sources: {
        const result = [];
        const list = Pipewire.nodes.values;
        for (let i = 0; i < list.length; i++) {
            const node = list[i];
            if (node.audio && !node.isSink && !node.isStream)
                result.push(node);
        }
        return result;
    }

    // ==== Потоки воспроизведения ====
    readonly property var streams: {
        const result = [];
        const list = Pipewire.nodes.values;
        for (let i = 0; i < list.length; i++) {
            const node = list[i];
            if (node.isStream && node.audio
                && node.type === PwNodeType.AudioOutStream)
                result.push(node);
        }
        return result;
    }

    // ==== Приложения: потоки, сгруппированные по имени ====
    readonly property var appGroups: {
        const groups = {};
        const order = [];
        const list = root.streams;
        for (let i = 0; i < list.length; i++) {
            const node = list[i];
            const key = root.groupKey(node);
            if (!groups[key]) {
                groups[key] = { name: root.groupName(node), nodes: [] };
                order.push(key);
            }
            groups[key].nodes.push(node);
        }
        const result = [];
        for (let j = 0; j < order.length; j++)
            result.push(groups[order[j]]);
        return result;
    }

    function groupKey(node) {
        if (!node)
            return "__null";
        const props = node.properties || {};
        return props["application.name"]
            || node.description || node.name || "__unnamed";
    }

    function groupName(node) {
        return root.groupKey(node);
    }

    // ==== Удержание нод для записи ====
    PwObjectTracker {
        objects: {
            const list = [];
            if (root.sink)
                list.push(root.sink);
            for (let i = 0; i < root.sinks.length; i++)
                list.push(root.sinks[i]);
            if (root.source)
                list.push(root.source);
            for (let j = 0; j < root.sources.length; j++)
                list.push(root.sources[j]);
            for (let k = 0; k < root.streams.length; k++)
                list.push(root.streams[k]);
            return list;
        }
    }

    function clamp(value) {
        return Math.max(0, Math.min(1, value));
    }

    // ==== Вывод ====
    function setVolume(value) {
        if (root.sink?.audio)
            root.sink.audio.volume = root.clamp(value);
    }

    function toggleMute() {
        if (root.sink?.audio)
            root.sink.audio.muted = !root.sink.audio.muted;
    }

    function setDefaultSink(node) {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    // ==== Ввод ====
    function setInputVolume(value) {
        if (root.source?.audio)
            root.source.audio.volume = root.clamp(value);
    }

    function toggleInputMute() {
        if (root.source?.audio)
            root.source.audio.muted = !root.source.audio.muted;
    }

    function setDefaultSource(node) {
        if (node)
            Pipewire.preferredDefaultAudioSource = node;
    }

    // ==== Приложения ====
    function setGroupVolume(nodes, value) {
        if (!nodes || nodes.length === 0)
            return;
        const clamped = root.clamp(value);
        for (let i = 0; i < nodes.length; i++) {
            if (nodes[i]?.audio)
                nodes[i].audio.volume = clamped;
        }
    }

    function groupVolume(nodes) {
        if (!nodes || nodes.length === 0)
            return 0;
        return nodes[0]?.audio?.volume ?? 0;
    }

    function groupMuted(nodes) {
        if (!nodes || nodes.length === 0)
            return false;
        for (let i = 0; i < nodes.length; i++) {
            if (nodes[i]?.audio?.muted)
                return true;
        }
        return false;
    }

    function toggleGroupMute(nodes) {
        if (!nodes || nodes.length === 0)
            return;
        const next = !root.groupMuted(nodes);
        for (let i = 0; i < nodes.length; i++) {
            if (nodes[i]?.audio)
                nodes[i].audio.muted = next;
        }
    }
}
