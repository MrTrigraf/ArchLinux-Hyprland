// Правая секция главного бара: раскладка, Wi-Fi, Control Center.
// Порядок слева направо: раскладка, Wi-Fi, Control Center у правого края.
import QtQuick
import qs.surfaces.bar.widgets

Row {
    id: section

    // Сигнал наружу: кнопка Control Center. Открывает окно Control Center.
    signal controlCenterClicked()

    // Множитель размера экрана, передаёт BarMain
    property real factor: 1

    // Глиф Control Center, задаётся в MainBarConfig
    property string controlCenterGlyph: "settings"

    // Промежуток между элементами секции, design px
    property int contentGap: 8

    spacing: Math.round(contentGap * factor)

    LayoutIndicator {
        factor: section.factor
        anchors.verticalCenter: parent.verticalCenter
    }

    WifiIndicator {
        factor: section.factor
        anchors.verticalCenter: parent.verticalCenter
    }

    IconButton {
        factor: section.factor
        glyph: section.controlCenterGlyph
        anchors.verticalCenter: parent.verticalCenter
        onClicked: section.controlCenterClicked()
    }
}
