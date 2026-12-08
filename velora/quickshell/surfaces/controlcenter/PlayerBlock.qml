// Блок плеера MPRIS под блоком Sound.
// Показывается, пока открыт трек: играет или на паузе.
import QtQuick
import qs.services.system
import qs.theme

Rectangle {
    id: root

    property real factor: 1

    ControlCenterConfig { id: config }

    readonly property int pad: Math.round(config.playerPadding * root.factor)
    readonly property real ratio: PlayerStatus.length > 0
        ? Math.max(0, Math.min(1,
            PlayerStatus.position / PlayerStatus.length))
        : 0

    // Перетаскивание прогресса: до отпускания показываем выбранную точку
    property real dragRatio: -1
    readonly property bool seeking: root.dragRatio >= 0
    readonly property real shownRatio: root.seeking ? root.dragRatio : root.ratio
    readonly property real shownPosition: root.seeking
        && PlayerStatus.length > 0
        ? root.dragRatio * PlayerStatus.length : PlayerStatus.position

    radius: config.blockRadius
    color: Theme.selectionBackground
    clip: true

    function two(value) {
        return value < 10 ? "0" + value : "" + value;
    }

    function formatTime(seconds) {
        if (!seconds || seconds <= 0)
            return "0:00";
        const total = Math.floor(seconds);
        const minutes = Math.floor(total / 60);
        const rest = total % 60;
        if (minutes < 60)
            return minutes + ":" + root.two(rest);
        return Math.floor(minutes / 60) + ":"
            + root.two(minutes % 60) + ":" + root.two(rest);
    }

    Text {
        id: title

        anchors.top: parent.top
        anchors.topMargin: root.pad
        anchors.left: parent.left
        anchors.leftMargin: root.pad
        anchors.right: parent.right
        anchors.rightMargin: root.pad
        height: Math.round(config.playerTitleHeight * root.factor)
        text: PlayerStatus.title || "Unknown Title"
        color: Theme.foreground
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        font.family: Style.fontFamily
        font.pixelSize: Math.round(config.playerTitleFontSize * root.factor)
    }

    Text {
        id: artist

        anchors.top: title.bottom
        anchors.left: parent.left
        anchors.leftMargin: root.pad
        anchors.right: parent.right
        anchors.rightMargin: root.pad
        height: Math.round(config.playerArtistHeight * root.factor)
        text: PlayerStatus.artist
        color: Theme.selectionForeground
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        font.family: Style.fontFamily
        font.pixelSize: Math.round(config.playerArtistFontSize * root.factor)
    }

    Row {
        id: progressRow

        anchors.top: artist.bottom
        anchors.topMargin: Math.round(3 * root.factor)
        anchors.left: parent.left
        anchors.leftMargin: root.pad
        anchors.right: parent.right
        anchors.rightMargin: root.pad
        height: Math.round(Math.max(config.playerSliderTrackHeight,
            config.playerSliderKnobSize) * root.factor)
        spacing: Math.round(config.playerVolumeGap * root.factor)

        ControlCenterSlider {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - timeText.width - parent.spacing
            height: parent.height
            factor: root.factor
            value: root.shownRatio
            interactive: PlayerStatus.canSeek
                && PlayerStatus.positionSupported
                && PlayerStatus.length > 0
            wheelEnabled: false
            trackHeight: config.playerSliderTrackHeight
            knobSize: config.playerSliderKnobSize
            onMoved: (value) => root.dragRatio = value
            onReleased: (value) => {
                root.dragRatio = -1;
                PlayerStatus.seekTo(value * PlayerStatus.length);
            }
        }

        Text {
            id: timeText

            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(config.playerTimeWidth * root.factor)
            horizontalAlignment: Text.AlignRight
            text: root.formatTime(root.shownPosition)
                + " / " + root.formatTime(PlayerStatus.length)
            color: Theme.selectionForeground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.playerTimeFontSize * root.factor)
        }
    }

    // Свободное место слева от громкости: кнопки центрируются в нём
    Item {
        id: transportArea

        anchors.top: progressRow.bottom
        anchors.topMargin: Math.round(config.playerControlGap * root.factor)
        anchors.left: parent.left
        anchors.leftMargin: root.pad
        anchors.right: volumeIcon.left
        anchors.rightMargin: Math.round(config.playerVolumeGap * root.factor)
        height: Math.round(20 * root.factor)

        Row {
            id: controls

            anchors.centerIn: parent
            spacing: Math.round(config.playerControlGap * root.factor)

            ControlCenterCircle {
                factor: root.factor
                glyph: "skip_previous"
                iconSize: config.playerControlIconSize
                interactive: PlayerStatus.canGoPrevious
                onClicked: PlayerStatus.previous()
            }

            ControlCenterCircle {
                factor: root.factor
                glyph: PlayerStatus.playing ? "pause" : "play_arrow"
                iconSize: config.playerControlIconSize
                interactive: PlayerStatus.canTogglePlaying
                onClicked: PlayerStatus.togglePlaying()
            }

            ControlCenterCircle {
                factor: root.factor
                glyph: "skip_next"
                iconSize: config.playerControlIconSize
                interactive: PlayerStatus.canGoNext
                onClicked: PlayerStatus.next()
            }
        }
    }

    Text {
        id: volumeIcon

        anchors.right: volumeSlider.left
        anchors.rightMargin: Math.round(config.playerVolumeGap * root.factor)
        anchors.verticalCenter: transportArea.verticalCenter
        text: PlayerStatus.volume <= 0.001 ? "volume_off" : "volume_up"
        color: Theme.selectionForeground
        font.family: Style.iconFamily
        font.pixelSize: Math.round(config.playerVolumeIconSize * root.factor)
        font.variableAxes: ({
            "FILL": 0,
            "wght": 400,
            "GRAD": 0,
            "opsz": 24
        })
    }

    ControlCenterSlider {
        id: volumeSlider

        anchors.right: parent.right
        anchors.rightMargin: root.pad
        anchors.verticalCenter: transportArea.verticalCenter
        width: Math.round(config.playerVolumeWidth * root.factor)
        height: Math.round(Math.max(config.playerVolumeTrackHeight,
            config.playerVolumeKnobSize) * root.factor)
        factor: root.factor
        value: PlayerStatus.volume
        interactive: PlayerStatus.volumeSupported && PlayerStatus.canControl
        trackHeight: config.playerVolumeTrackHeight
        knobSize: config.playerVolumeKnobSize
        onMoved: (value) => PlayerStatus.setVolume(value)
    }
}
