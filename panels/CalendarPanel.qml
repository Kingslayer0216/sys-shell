import QtQuick
import Quickshell
import qs.components
import qs
import qs.services

// Month calendar, opens from the clock
PopupWindow
{
    id: root
    implicitWidth: 300
    implicitHeight: content.height + Theme.unit * 4
    color: "transparent"

    property var selectedDate: null
    property var hoverDate: null
    property int shownYear: new Date().getFullYear()
    property int shownMonth: new Date().getMonth()

    property var monthNames: ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE",
                              "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
    property var monthKanji: ["一月", "二月", "三月", "四月", "五月", "六月",
                              "七月", "八月", "九月", "十月", "十一月", "十二月"]
    
        // +1 = next month, -1 = previous
    function step(months)
    {
        const d = new Date(shownYear, shownMonth + months, 1)
        shownYear = d.getFullYear()
        shownMonth = d.getMonth()
    }
        // When the popup opens: back to this month, fetch commits
    onVisibleChanged:
    {
        if (!visible) return
        goToday()
        GitHub.refresh()
    }

    function goToday()
    {
        const now = new Date()
        shownYear = now.getFullYear()
        shownMonth = now.getMonth()
        selectedDate = null
    }
            // New day picked: empty the field and put the cursor in it
    onSelectedDateChanged:
    {
        newEvent.text = ""
        if (selectedDate) newEvent.forceActiveFocus()
    }

        // First square: the Monday on or before the 1st
    property var firstCell:
    {
        const first = new Date(shownYear, shownMonth, 1)
        const back = (first.getDay() + 6) % 7      // getDay: Sunday = 0, so shift to Monday = 0
        return new Date(shownYear, shownMonth, 1 - back)
    }

    // Square number i (0–41) as a date
    function dayAt(i)
    {
        return new Date(firstCell.getFullYear(), firstCell.getMonth(), firstCell.getDate() + i)
    }

    // ISO week number (Swedish weeks): week 1 holds the year's first Thursday
    function isoWeek(d)
    {
        const thursday = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7)
        const jan4 = new Date(thursday.getFullYear(), 0, 4)
        return 1 + Math.round(((thursday - jan4) / 86400000 - 3 + (jan4.getDay() + 6) % 7) / 7)
    }

    // Day names: Japanese, or English letters when labels are off
    property var dayKanji: Labels.style === "off" ? ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
                                                  : ["月", "火", "水", "木", "金", "土", "日"]
    property int cell: Theme.unit * 4       // size of one day square

        // Only ticks while the popup is open. Hours is enough to catch midnight.
    SystemClock
    {
        id: clock
        precision: SystemClock.Hours
        enabled: root.visible
    }
    property var today: clock.date

    function sameDay(a, b)
    {
        return a.getFullYear() === b.getFullYear()
            && a.getMonth() === b.getMonth()
            && a.getDate() === b.getDate()
    }

        // Commit level 0–4 → lime at 4 strengths (0 = empty)
    function heatColor(level, strength)
    {
        if (level === 0) return Theme.panel
        return Qt.rgba(Theme.ok.r, Theme.ok.g, Theme.ok.b, level / 4 * strength)
    }

    CutPanel
    {
        anchors.fill: parent
        fill: Theme.bg
        stroke: Theme.line
        cut: 10
    }

    Column
    {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        Item
        {
            width: parent.width
            height: title.height

            Text
            {
                id: title
                text: Labels.title("CALENDAR", "calendar")
                color: Theme.active
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.letterSpacing: 2
            }
            Text
            {
                anchors.right: parent.right
                text: Qt.formatDate(today, "yyyy-MM-dd")
                color: Theme.info
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }

        // --- Month row ---
        Item
        {
            width: parent.width
            height: prevButton.height

            CutButton
            {
                id: prevButton
                text: "<"
                onClicked: root.step(-1)
            }

            Row
            {
                anchors.centerIn: parent
                spacing: Theme.unit / 2

                Text
                {
                    text: monthNames[shownMonth] + " " + shownYear
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    anchors.verticalCenter: parent.verticalCenter
                }
                KanjiLabel
                {
                    text: Labels.style === "off" ? "" : monthKanji[shownMonth]
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            CutButton
            {
                anchors.right: parent.right
                text: ">"
                onClicked: root.step(1)
            }
        }
                // --- Grid: week number + 7 days, 6 rows ---
        Column
        {
                // Day names: 週 月 火 水 木 金 土 日
            Row
            {
                Text
                {
                    width: cell
                    text: Labels.get("week") || "WK"
                    color: Theme.dim
                    font.family: Theme.fontJp
                    font.pixelSize: Theme.fontSize - 2
                    horizontalAlignment: Text.AlignHCenter
                }
                Repeater
                {
                    model: dayKanji
                    delegate: Text
                    {
                        required property var modelData
                        required property int index
                        width: cell
                        text: modelData
                        // Japanese calendars: Saturday blue, Sunday red
                        color: index === 5 ? Theme.info : index === 6 ? Theme.warn : Theme.kanji
                        font.family: Theme.fontJp
                        font.pixelSize: Theme.fontSize - 2
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }

                // 6 weeks
            Repeater
            {
                model: 6
                delegate: Row
                {
                    id: week
                    required property int index

                    // Week number (from the Monday of this row)
                    Text
                    {
                        width: cell
                        height: cell
                        text: String(isoWeek(dayAt(week.index * 7))).padStart(2, "0")
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                        // 7 days
                    Repeater
                    {
                        model: 7
                        delegate: Item
                        {
                            id: day
                            required property int index
                            property var date: dayAt(week.index * 7 + index)
                            property bool isToday: sameDay(date, today)
                            property int level: GitHub.level(GitHub.countOn(date))      
                            property bool isSelected: root.selectedDate !== null && sameDay(date, root.selectedDate)
                            property bool hasEvents: Events.forDay(date).length > 0
                            width: cell
                            height: cell

                                // Commit heat behind the number                        
                            Rectangle
                            {
                                visible: day.level > 0
                                anchors.fill: parent
                                anchors.margins: 3
                                color: root.heatColor(day.level, 0.5)
                            }

                                // Lock-on frame on today
                            CutPanel
                            {
                                visible: day.isToday
                                anchors.fill: parent
                                anchors.margins: 3
                                fill: "transparent"
                                stroke: Theme.active
                                cut: 6
                            }

                            Text
                            {
                                anchors.centerIn: parent
                                text: String(day.date.getDate()).padStart(2, "0")
                                color: day.isToday ? Theme.active
                                     : day.index === 5 ? Theme.info
                                     : day.index === 6 ? Theme.warn
                                     : Theme.text
                                opacity: day.date.getMonth() === shownMonth ? 1 : 0.3
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                            }

                                                            // Selected day
                            CutPanel
                            {
                                visible: day.isSelected && !day.isToday
                                anchors.fill: parent
                                anchors.margins: 3
                                fill: "transparent"
                                stroke: Theme.info
                                cut: 6
                            }

                                // Has events
                            Rectangle
                            {
                                visible: day.hasEvents
                                width: 4
                                height: 4
                                color: Theme.active
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 3
                            }

                            TapHandler
                            {
                                onTapped: root.selectedDate = day.isSelected ? null : day.date
                            }

                            HoverHandler
                            {
                                onHoveredChanged:
                                {
                                    if (hovered) root.hoverDate = day.date
                                    else if (root.hoverDate === day.date) root.hoverDate = null
                                }
                            }
                        }
                    }
                }
            }
        }

                // --- Commit view (nothing selected) ---
        Column
        {
            visible: root.selectedDate === null
            width: parent.width
            spacing: Theme.unit

            Item
            {
                width: parent.width
                height: commitTitle.height

                Text
                {
                    id: commitTitle
                    text: Labels.title("COMMITS", "commits")
                    color: Theme.active
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.letterSpacing: 2
                }
                Text
                {
                    anchors.right: parent.right
                    // Hovering a day (grid or strip) shows its count, otherwise the year total
                    text: root.hoverDate ? Qt.formatDate(root.hoverDate, "yyyy-MM-dd") + " // "
                                           + String(GitHub.countOn(root.hoverDate)).padStart(2, "0")
                                         : String(GitHub.total).padStart(3, "0") + " / YEAR"
                    color: Theme.ok
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
            }

            Row
            {
                id: strip
                spacing: 1

                // Monday 52 weeks before this week's Monday = first column
                property var start:
                {
                    const monday = new Date(today.getFullYear(), today.getMonth(),
                                            today.getDate() - (today.getDay() + 6) % 7)
                    return new Date(monday.getFullYear(), monday.getMonth(), monday.getDate() - 52 * 7)
                }

                function dateAt(column, row)
                {
                    return new Date(start.getFullYear(), start.getMonth(), start.getDate() + column * 7 + row)
                }

                // One handler for the whole strip: the mouse position says which square
                HoverHandler
                {
                    onPointChanged:
                    {
                        const column = Math.floor(point.position.x / 5)
                        const row = Math.floor(point.position.y / 5)
                        const d = strip.dateAt(column, row)
                        root.hoverDate = hovered && d <= today ? d : null
                    }
                    onHoveredChanged: if (!hovered) root.hoverDate = null
                }

                Repeater
                {
                    model: 53
                    delegate: Column
                    {
                        id: column
                        required property int index
                        spacing: 1

                        Repeater
                        {
                            model: 7
                            delegate: Rectangle
                            {
                                required property int index
                                property var date: strip.dateAt(column.index, index)

                                width: 4
                                height: 4
                                visible: date <= today        // no squares in the future
                                color: sameDay(date, today) ? Theme.active
                                     : root.heatColor(GitHub.level(GitHub.countOn(date)), 1)
                            }
                        }
                    }
                }
            }
        }

                // --- Event view (a day is selected) ---
        Column
        {
            visible: root.selectedDate !== null
            width: parent.width
            spacing: Theme.unit / 2

            // Header: date + that day's commits
            Item
            {
                width: parent.width
                height: dayTitle.height

                Text
                {
                    id: dayTitle
                    text: root.selectedDate ? Labels.title(Qt.formatDate(root.selectedDate, "yyyy-MM-dd"), "events") : ""
                    color: Theme.info
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                Text
                {
                    anchors.right: parent.right
                    text: root.selectedDate ? GitHub.countOn(root.selectedDate) + " COMMITS" : ""
                    color: Theme.ok
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
            }

            // The events
            Repeater
            {
                model: root.selectedDate ? Events.forDay(root.selectedDate) : []
                delegate: Item
                {
                    id: event
                    required property var modelData
                    required property int index
                    width: parent.width
                    height: deleteButton.height

                    HoverHandler { id: eventHover }

                    Text
                    {
                        anchors.left: parent.left
                        anchors.right: deleteButton.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "▸ " + event.modelData
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                    CutButton
                    {
                        id: deleteButton
                        anchors.right: parent.right
                        opacity: eventHover.hovered ? 1 : 0
                        text: "DELETE"
                        selected: true
                        accent: Theme.warn
                        onClicked:
                        {
                            const date = root.selectedDate      // remember it while the question is open
                            Prompt.confirm(Labels.title("CALENDAR", "delete"), "DELETE \"" + event.modelData + "\"?", "",
                                           () => Events.remove(date, event.index))
                        }
                    }
                }
            }

            // Type a new event: Enter adds it, Escape goes back
            Item
            {
                width: parent.width
                height: Theme.unit * 3

                CutPanel
                {
                    anchors.fill: parent
                    fill: Theme.panel
                    stroke: newEvent.activeFocus ? Theme.info : Theme.line
                }
                Text
                {
                    id: promptMark
                    text: ">"
                    color: Theme.active
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.unit
                    anchors.verticalCenter: parent.verticalCenter
                }
                TextInput
                {
                    id: newEvent
                    anchors.left: promptMark.right
                    anchors.right: parent.right
                    anchors.margins: Theme.unit
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize

                    onAccepted:
                    {
                        if (text.trim() !== "") Events.add(root.selectedDate, text.trim())
                        text = ""
                    }
                    Keys.onEscapePressed: root.selectedDate = null

                    // Placeholder while empty
                    Text
                    {
                        visible: newEvent.text === ""
                        text: "NEW EVENT, ENTER TO ADD"
                        color: Theme.dim
                        font: newEvent.font
                    }
                }
            }
        }
    }
}
