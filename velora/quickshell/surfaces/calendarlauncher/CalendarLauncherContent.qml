// Окно календаря внутри бара: большие часы, дата, сетка месяца.
// Клавиши: Left/Right листают месяц, Escape закрывает.
import QtQuick
import Quickshell
import qs.services.desktop
import qs.theme

Item {
    id: root

    property real factor: 1

    // Неактивный контент не должен ловить ввод
    enabled: CalendarLauncherState.opened

    CalendarLauncherConfig {
        id: config
    }

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }

    readonly property var now: sysClock.date
    readonly property int todayYear: root.now.getFullYear()
    readonly property int todayMonth: root.now.getMonth()
    readonly property int todayDay: root.now.getDate()

    // Отображаемый месяц: при открытии сбрасывается на текущий
    property int viewYear: root.todayYear
    property int viewMonth: root.todayMonth

    readonly property var monthNames: [
        "Январь", "Февраль", "Март", "Апрель", "Май", "Июнь",
        "Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь"
    ]
    readonly property var monthNamesGenitive: [
        "января", "февраля", "марта", "апреля", "мая", "июня",
        "июля", "августа", "сентября", "октября", "ноября", "декабря"
    ]
    readonly property var weekDays: ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

    function pad2(value) {
        return value < 10 ? "0" + value : "" + value;
    }

    // Пример: 01 декабря 2026
    readonly property string dateLine: root.pad2(root.todayDay) + " "
        + root.monthNamesGenitive[root.todayMonth] + " " + root.todayYear

    // 42 ячейки: хвост прошлого месяца, текущий месяц, начало следующего
    readonly property var cells: {
        const first = new Date(root.viewYear, root.viewMonth, 1);
        // JS: 0 — воскресенье; приводим к понедельнику
        const lead = (first.getDay() + 6) % 7;
        const list = [];
        for (let i = 0; i < 42; i++) {
            const day = new Date(root.viewYear, root.viewMonth, i - lead + 1);
            list.push({
                day: day.getDate(),
                inMonth: day.getMonth() === root.viewMonth,
                today: day.getFullYear() === root.todayYear
                    && day.getMonth() === root.todayMonth
                    && day.getDate() === root.todayDay
            });
        }
        return list;
    }

    function resetView() {
        const date = new Date();
        root.viewYear = date.getFullYear();
        root.viewMonth = date.getMonth();
    }

    function shiftMonth(delta) {
        let month = root.viewMonth + delta;
        let year = root.viewYear;
        if (month < 0) {
            month = 11;
            year -= 1;
        } else if (month > 11) {
            month = 0;
            year += 1;
        }
        root.viewMonth = month;
        root.viewYear = year;
    }

    Component.onCompleted: {
        if (CalendarLauncherState.opened)
            root.resetView();
    }

    Connections {
        target: CalendarLauncherState

        function onOpenedChanged() {
            if (CalendarLauncherState.opened)
                root.resetView();
        }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: CalendarLauncherState.opened
        onActivated: CalendarLauncherState.close()
    }

    Shortcut {
        sequence: "Left"
        context: Qt.WindowShortcut
        enabled: CalendarLauncherState.opened
        onActivated: root.shiftMonth(-1)
    }

    Shortcut {
        sequence: "Right"
        context: Qt.WindowShortcut
        enabled: CalendarLauncherState.opened
        onActivated: root.shiftMonth(1)
    }

    Column {
        anchors.fill: parent
        anchors.margins: Math.round(config.padding * root.factor)
        spacing: Math.round(config.gap * root.factor)

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(sysClock.date, "HH:mm")
            color: Theme.foreground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.clockFontSize * root.factor)
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.dateLine
            color: Theme.selectionForeground
            font.family: Style.fontFamily
            font.pixelSize: Math.round(config.dateFontSize * root.factor)
        }

        // Заголовок месяца с кнопками листания назад и вперёд
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.round(config.navGap * root.factor)

            Item {
                width: Math.round(config.navIconSize * root.factor)
                height: width

                Text {
                    anchors.centerIn: parent
                    text: "chevron_left"
                    color: leftHover.hovered ? Theme.accent : Theme.selectionForeground
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(config.navIconSize * root.factor)
                    font.variableAxes: ({ "FILL": 0, "wght": 400, "GRAD": 0, "opsz": 24 })
                }

                HoverHandler {
                    id: leftHover
                    cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shiftMonth(-1)
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.monthNames[root.viewMonth] + " " + root.viewYear
                color: Theme.foreground
                font.family: Style.fontFamily
                font.pixelSize: Math.round(config.monthFontSize * root.factor)
            }

            Item {
                width: Math.round(config.navIconSize * root.factor)
                height: width

                Text {
                    anchors.centerIn: parent
                    text: "chevron_right"
                    color: rightHover.hovered ? Theme.accent : Theme.selectionForeground
                    font.family: Style.iconFamily
                    font.pixelSize: Math.round(config.navIconSize * root.factor)
                    font.variableAxes: ({ "FILL": 0, "wght": 400, "GRAD": 0, "opsz": 24 })
                }

                HoverHandler {
                    id: rightHover
                    cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shiftMonth(1)
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.round(config.dayGap * root.factor)

            Repeater {
                model: root.weekDays

                Text {
                    required property string modelData
                    width: Math.round(config.dayCellWidth * root.factor)
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: Theme.selectionForeground
                    font.family: Style.fontFamily
                    font.pixelSize: Math.round(config.weekHeaderFontSize * root.factor)
                }
            }
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 7
            columnSpacing: Math.round(config.dayGap * root.factor)
            rowSpacing: Math.round(config.dayGap * root.factor)

            Repeater {
                model: root.cells

                Item {
                    id: cell
                    required property var modelData

                    width: Math.round(config.dayCellWidth * root.factor)
                    height: Math.round(config.dayCellHeight * root.factor)

                    // Сегодняшняя дата: заливка акцентом
                    Rectangle {
                        anchors.fill: parent
                        radius: Math.round(config.dayRadius * root.factor)
                        color: cell.modelData.today ? Theme.accent : "transparent"
                    }

                    Text {
                        anchors.centerIn: parent
                        text: cell.modelData.day
                        color: cell.modelData.today
                            ? Theme.background
                            : (cell.modelData.inMonth
                                ? Theme.foreground
                                : Theme.selectionForeground)
                        font.family: Style.fontFamily
                        font.pixelSize: Math.round(config.dayFontSize * root.factor)
                    }
                }
            }
        }
    }
}
