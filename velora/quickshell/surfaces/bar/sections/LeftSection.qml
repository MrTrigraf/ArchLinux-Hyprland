// Левая секция главного бара: кнопка Arch и workspaces.
import QtQuick
import qs.surfaces.bar.widgets

Row {
    id: section

    // Сигнал наружу: кнопка Arch. Попап подключим отдельным шагом.
    signal archClicked()

    // Множитель размера экрана, передаёт BarMain
    property real factor: 1

    // Диапазон workspace главного бара
    property int firstWorkspace: 1
    property int lastWorkspace: 5

    // Промежуток между элементами секции, design px
    property int contentGap: 8

    spacing: Math.round(contentGap * factor)

    ArchButton {
        factor: section.factor
        anchors.verticalCenter: parent.verticalCenter
        onClicked: section.archClicked()
    }

    Workspaces {
        factor: section.factor
        first: section.firstWorkspace
        last: section.lastWorkspace
        anchors.verticalCenter: parent.verticalCenter
    }
}
