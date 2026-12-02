// Центральная секция главного бара: часы.
import QtQuick
import qs.surfaces.bar.widgets

Item {
    id: section

    // Сигнал наружу: часы. Открывает окно календаря.
    signal clockClicked()

    // Множитель размера экрана, передаёт BarMain
    property real factor: 1

    implicitWidth: clock.implicitWidth
    implicitHeight: clock.implicitHeight

    Clock {
        id: clock
        anchors.centerIn: parent
        factor: section.factor
        onClicked: section.clockClicked()
    }
}
