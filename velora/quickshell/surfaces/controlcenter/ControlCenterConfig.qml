// Внутренние размеры окна Control Center.
// Размер окна и боковые отступы — общие из theme/Style.qml.
// Здесь геометрия внутри и своё скругление окна. Значения в design-пикселях при 96 PPI.
import QtQuick

QtObject {
    // Верхняя строка: Bluetooth и батарея слева, лоток и питание справа
    readonly property int topInset: 8
    // Высота строки равна круглым кнопкам питания
    readonly property int topRowHeight: 22
    readonly property int topRowGap: 6
    readonly property int topGroupGap: 0
    readonly property int batteryIconSize: 15
    readonly property int batteryFontSize: 10
    readonly property int batteryGap: 4
    // Кнопка-пилюля верхней строки: батарея и Bluetooth
    readonly property int topChipHeight: 20
    readonly property int topChipRadius: 5
    readonly property int topChipPadding: 2
    readonly property int trayIconSize: 14
    readonly property int trayGap: 6
    // Сдвиг лотка влево от правого края, design px
    readonly property int trayRightOffset: 2

    // Промежуток между крупными секциями окна
    readonly property int sectionGap: 8

    readonly property int windowRadius: 5
    // Кнопки-блоки
    readonly property int blockHeight: 46
    readonly property int blockGap: 6
    readonly property int blockRadius: 5
    readonly property int blockPadding: 8
    readonly property int blockBadgeSize: 28
    readonly property int blockIconSize: 15
    readonly property int blockIconGap: 8
    readonly property int blockTitleFontSize: 11
    readonly property int blockSubtitleFontSize: 9
    readonly property real disabledOpacity: 0.45
    // Высота строки заголовка блока: текст и кнопки выровнены по ней
    readonly property int blockHeaderSize: 18

    // Круглые кнопки питания в верхней строке, справа от лотка
    readonly property int circleSize: 20
    readonly property int circleIconSize: 12
    readonly property int circleGap: 6

    // Блок громкости: на всю ширину окна, сразу под рядами блоков
    readonly property int soundHeight: 52
    readonly property int soundTitleFontSize: 11
    readonly property int soundIconSize: 12
    readonly property int soundIconGap: 6
    readonly property int sliderTrackHeight: 10
    readonly property int sliderKnobSize: 12

    // Блок плеера MPRIS
    readonly property int playerHeight: 72
    readonly property int playerPadding: 8
    readonly property int playerTitleHeight: 12
    readonly property int playerTitleFontSize: 10
    readonly property int playerArtistHeight: 9
    readonly property int playerArtistFontSize: 8
    readonly property int playerTimeFontSize: 8
    readonly property int playerTimeWidth: 58
    readonly property int playerSliderTrackHeight: 4
    readonly property int playerSliderKnobSize: 8
    readonly property int playerControlIconSize: 12
    readonly property int playerControlGap: 6
    readonly property int playerVolumeIconSize: 11
    readonly property int playerVolumeGap: 6
    readonly property int playerVolumeWidth: 70
    readonly property int playerVolumeTrackHeight: 3
    readonly property int playerVolumeKnobSize: 6

    // Блок уведомлений
    readonly property int notificationsHeaderFontSize: 11
    readonly property int notificationsIconSize: 14
    readonly property int notificationsIconGap: 6
    readonly property int notificationsPadding: 8
    readonly property int notificationsEmptyFontSize: 10
    // Строка списка уведомлений
    readonly property int notificationsRowHeight: 30
    readonly property int notificationsRowGap: 4
    readonly property int notificationsRowIconSize: 14
    readonly property int notificationsCloseSize: 14
    readonly property int notificationsExpandSize: 14
    readonly property int notificationsExpandIconSize: 12
    readonly property int notificationsSummaryFontSize: 10
    readonly property int notificationsBodyFontSize: 9

    // Попап одного уведомления
    readonly property int notificationPopupIconSize: 22
    readonly property int notificationPopupHeaderHeight: 44
    readonly property int notificationPopupTitleFontSize: 12
    readonly property int notificationPopupMetaFontSize: 9
    readonly property int notificationPopupBodyFontSize: 10

    // Попап Wi-Fi
    readonly property int wifiGap: 6
    readonly property int wifiTopHeight: 40
    // 5 строк сетей по 22 плюс заголовок и отступ
    readonly property int wifiMiddleHeight: 132
    readonly property int wifiVpnHeight: 63
    readonly property int wifiRowHeight: 22
    readonly property int wifiRowRadius: 5
    readonly property int wifiRowFontSize: 10
    readonly property int wifiMetaFontSize: 8
    readonly property int wifiIconSize: 13
    readonly property int wifiSectionFontSize: 9
    readonly property int wifiTopIconSize: 16
    readonly property int wifiTopTitleFontSize: 12
    readonly property int wifiTopSubtitleFontSize: 9
    readonly property int wifiPasswordHeight: 58

    // Попап Bluetooth
    readonly property int bluetoothGap: 6
    readonly property int bluetoothTopHeight: 40
    readonly property int bluetoothBottomHeight: 30
    readonly property int bluetoothRowHeight: 22
    readonly property int bluetoothRowRadius: 5
    readonly property int bluetoothRowFontSize: 10
    readonly property int bluetoothMetaFontSize: 8
    readonly property int bluetoothIconSize: 13
    readonly property int bluetoothSectionFontSize: 9
    readonly property int bluetoothTopIconSize: 16
    readonly property int bluetoothTopTitleFontSize: 12
    readonly property int bluetoothTopSubtitleFontSize: 9

    // Попап Audio
    readonly property int audioGap: 6
    readonly property int audioTopHeight: 40
    readonly property int audioTopIconSize: 16
    readonly property int audioTopTitleFontSize: 11
    readonly property int audioTopSubtitleFontSize: 9
    readonly property int audioSectionHeight: 38
    readonly property int audioSectionExpandedHeight: 78
    readonly property int audioSectionGap: 4
    readonly property int audioHeaderHeight: 16
    readonly property int audioSliderHeight: 18
    readonly property int audioDeviceRowHeight: 18
    readonly property int audioAppRowHeight: 20
    readonly property int audioIconSize: 13
    readonly property int audioTitleFontSize: 10
    readonly property int audioMetaFontSize: 8

    // Попап Power
    readonly property int powerTopHeight: 40
    readonly property int powerTopIconSize: 22
    readonly property int powerPercentFontSize: 18
    readonly property int powerSubtitleFontSize: 9
    readonly property int powerSectionGap: 10
    readonly property int powerLabelFontSize: 9
    readonly property int powerLabelHeight: 13
    readonly property int powerProfileHeight: 36
    readonly property int powerProfileRadius: 5
    readonly property int powerProfileGap: 4
    readonly property int powerProfileIconSize: 13
    readonly property int powerProfileFontSize: 8

    // Попап Display
    readonly property int displayCardHeight: 108
    readonly property int displayCardRadius: 5
    readonly property int displayCardPadding: 8
    readonly property int displayCardGap: 8
    readonly property int displayBadgeSize: 24
    readonly property int displayIconSize: 14
    readonly property int displayNameFontSize: 12
    readonly property int displayMetaFontSize: 9
    readonly property int displayLabelFontSize: 9
    readonly property int displayScaleFontSize: 8
    readonly property int displayScaleHeight: 16
    readonly property int displayScaleGap: 3
    readonly property int displayMainButtonSize: 18
    readonly property int displayMainButtonIconSize: 11
    readonly property int displayRowGap: 6
    readonly property int displayResolutionHeight: 14
    readonly property int displayArrowSize: 18

    // Яркость в карточке монитора
    readonly property int displayBrightnessHeight: 18
    readonly property int displayBrightnessIconSize: 13
    readonly property int displayBrightnessFontSize: 8
    readonly property int displayBrightnessValueWidth: 26
    readonly property int displayBrightnessGap: 6
    readonly property int displaySliderTrackHeight: 6
    readonly property int displaySliderKnobSize: 10

    // Раскрытый список режимов: 4 строки, остальное прокручивается
    readonly property int displayExpandedGap: 6
    readonly property int displayModeVisibleRows: 4
    readonly property int displayModeRowHeight: 18
    readonly property int displayModeFontSize: 9
    readonly property int displayModeGap: 2
    readonly property int displayModePadding: 6
    readonly property int displayModeListHeight:
        displayModeVisibleRows * displayModeRowHeight
        + (displayModeVisibleRows - 1) * displayModeGap

    // Карта расположения мониторов
    readonly property int displayMapHeight: 82
    readonly property int displayMapGap: 8
    readonly property int displayMapPadding: 6
    readonly property int displayMapLabelHeight: 10
    readonly property int displayMapLabelGap: 4
    readonly property int displayMapLabelFontSize: 8
    readonly property int displayMapArrowIconSize: 13

    // Блок ночного режима
    readonly property int displayNightPadding: 4
    readonly property int displayNightTitleHeight: 14
    readonly property int displayNightTitleFontSize: 10
    readonly property int displayNightRowHeight: 16
    readonly property int displayNightGap: 2
    readonly property int displayNightValueWidth: 34
    readonly property int displayNightValueFontSize: 8
    readonly property int displayNightButtonSize: 14
    readonly property int displayNightButtonIconSize: 11
    readonly property int displayNightSliderTrackHeight: 6
    readonly property int displayNightSliderKnobSize: 12
    readonly property int displayMapNameFontSize: 8
    readonly property int displayMapTileGap: 6
    readonly property int displayMapTileMaxWidth: 72
    readonly property int displayMapTileMaxHeight: 40

    // Кнопка поворота
    readonly property int displayRotationButtonSize: 16
    readonly property int displayRotationButtonWidth: 20
    readonly property int displayRotationHeight: 16
    readonly property int displayRotationGap: 2
    readonly property int displayRotationIconSize: 13
    readonly property int displayRotationFontSize: 7
    readonly property int displayRotationRowWidth:
        4 * displayRotationButtonWidth + 3 * displayRotationGap
}
