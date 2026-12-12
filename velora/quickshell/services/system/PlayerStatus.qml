// Плеер MPRIS: Omatunes, Firefox и любой другой MPRIS-клиент.
// Блок в Control Center показывается, пока открыт трек.
// Позиция обновляется раз в секунду: quickshell не следит за ней сам.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    // Пересчёт выбора игрока: MPRIS может появиться после старта оболочки
    property int revision: 0

    // Активный игрок: сначала играющий с названием, потом пауза
    readonly property var player: {
        root.revision;
        const list = Mpris.players.values;
        let paused = null;
        for (let i = 0; i < list.length; i++) {
            const item = list[i];
            if (!item.trackTitle)
                continue;
            if (item.playbackState === MprisPlaybackState.Playing)
                return item;
            if (paused === null
                    && item.playbackState === MprisPlaybackState.Paused)
                paused = item;
        }
        return paused;
    }

    readonly property bool available: root.player !== null
    readonly property bool playing: root.player
        ? root.player.playbackState === MprisPlaybackState.Playing : false

    readonly property string title: root.player ? root.player.trackTitle : ""
    readonly property string artist: root.player ? root.player.trackArtist : ""

    readonly property real position: root.player ? root.player.position : 0
    readonly property real length: root.player ? root.player.length : 0
    readonly property real volume: root.player ? root.player.volume : 0

    readonly property bool volumeSupported: root.player
        ? root.player.volumeSupported : false
    readonly property bool positionSupported: root.player
        ? root.player.positionSupported : false
    readonly property bool canSeek: root.player
        ? root.player.canSeek : false
    readonly property bool canControl: root.player
        ? root.player.canControl : false
    readonly property bool canGoNext: root.player
        ? root.player.canGoNext : false
    readonly property bool canGoPrevious: root.player
        ? root.player.canGoPrevious : false
    readonly property bool canTogglePlaying: root.player
        ? root.player.canTogglePlaying : false

    function togglePlaying() {
        if (root.player !== null && root.player.canTogglePlaying)
            root.player.togglePlaying();
    }

    function next() {
        if (root.player !== null && root.player.canGoNext)
            root.player.next();
    }

    function previous() {
        if (root.player !== null && root.player.canGoPrevious)
            root.player.previous();
    }

    function setVolume(value) {
        if (root.player === null || !root.player.canControl
                || !root.player.volumeSupported)
            return;
        root.player.volume = Math.max(0, Math.min(1, value));
    }

    function seekTo(seconds) {
        if (root.player === null || !root.player.canSeek
                || !root.player.positionSupported)
            return;
        const limit = root.player.length > 0
            ? root.player.length : seconds;
        root.player.position = Math.max(0, Math.min(limit, seconds));
        root.player.positionChanged();
    }

    // Пока игрока нет, раз в секунду проверяем, не появился ли он
    Timer {
        interval: 1000
        repeat: true
        running: root.player === null
        onTriggered: root.revision = root.revision + 1
    }

    // Раз в секунду просим игрока сообщить позицию
    Timer {
        interval: 1000
        repeat: true
        running: root.playing

        onTriggered: {
            if (root.player !== null && root.player.positionSupported)
                root.player.positionChanged();
        }
    }
}
