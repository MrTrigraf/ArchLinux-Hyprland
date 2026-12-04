// Ползунок громкости: пилюля с заливкой и круглым бегунком.
// Значение задаётся снаружи, изменения отдаются сигналом moved.
import QtQuick
import qs.theme

Item {
    id: root

    property real factor: 1

    // 0.0 .. 1.0
    property real value: 0.5

    property int trackHeight: 6
    property int knobSize: 10

    // Интерактивность: перетаскивание и колесо
    property bool interactive: true

    // Колесо отдельно: перемотке оно не нужно
    property bool wheelEnabled: true

    signal moved(real value)

    // Отпускание бегунка: используется для перемотки и подобных действий
    signal released(real value)

    implicitHeight: Math.round(Math.max(root.trackHeight, root.knobSize) * root.factor)

    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Math.round(root.trackHeight * root.factor)
        radius: height / 2
        color: Theme.background
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: knob.x + knob.width / 2
        height: track.height
        radius: track.radius
        color: Theme.accent
    }

    Rectangle {
        id: knob

        width: Math.round(root.knobSize * root.factor)
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(parent.width - width,
            Math.round(parent.width * root.value - width / 2)))
        color: Theme.background
        border.width: Math.round(root.factor)
        border.color: Theme.accent
    }

    function valueAt(px) {
        if (root.width <= 0)
            return 0;
        return Math.max(0, Math.min(1, px / root.width));
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor

        onPressed: (mouse) => root.moved(root.valueAt(mouse.x))
        onPositionChanged: (mouse) => {
            if (pressed)
                root.moved(root.valueAt(mouse.x));
        }
        onReleased: (mouse) => root.released(root.valueAt(mouse.x))
        onCanceled: root.released(root.value)
    }

    WheelHandler {
        enabled: root.interactive && root.wheelEnabled
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            const step = event.angleDelta.y > 0 ? 0.05 : -0.05;
            root.moved(Math.max(0, Math.min(1, root.value + step)));
        }
    }
}
