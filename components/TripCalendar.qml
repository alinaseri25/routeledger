pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../theme" as Style

ColumnLayout {
    id: picker
    required property var backend
    required property Style.LedgerTheme theme
    required property bool persian
    required property double initial
    property double anchorTime: initial
    property int offset: 0
    readonly property var monthData: backend.calendarMonth(anchorTime, persian, offset)
    property int day: monthData.day
    readonly property string timestamp: backend.localTime(monthData.year, monthData.month, day,
                                                          hours.value, minutes.value, persian)
    function shift(delta: int): void {
        const previousDay = day
        offset += delta
        day = Math.min(previousDay, monthData.days)
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: body.implicitHeight + 20
        color: picker.theme.paper
        radius: picker.theme.corner
        border.color: picker.theme.line
        ColumnLayout {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            RowLayout {
                Button {
                    text: "‹"
                    Layout.preferredWidth: 40
                    Accessible.name: qsTr("Previous month")
                    onClicked: picker.shift(-1)
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    font.bold: true
                    text: picker.monthData.title
                    color: picker.theme.ink
                }
                Button {
                    text: "›"
                    Layout.preferredWidth: 40
                    Accessible.name: qsTr("Next month")
                    onClicked: picker.shift(1)
                }
            }
            GridLayout {
                columns: 7
                columnSpacing: 2
                rowSpacing: 2
                Layout.fillWidth: true
                Repeater {
                    model: picker.monthData.weekdays
                    delegate: Label {
                        required property string modelData
                        text: modelData
                        horizontalAlignment: Text.AlignHCenter
                        color: picker.theme.muted
                        Layout.fillWidth: true
                    }
                }
                Repeater {
                    model: picker.monthData.padding + picker.monthData.days
                    delegate: Button {
                        id: cell
                        required property int index
                        readonly property int dateNumber: index - picker.monthData.padding + 1
                        enabled: dateNumber > 0
                        text: enabled ? String(dateNumber) : ""
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 36
                        padding: 0
                        background: Rectangle {
                            radius: 9
                            color: cell.dateNumber === picker.day ? picker.theme.accent
                                 : cell.hovered || cell.visualFocus ? picker.theme.line : "transparent"
                        }
                        contentItem: Label {
                            text: cell.text
                            color: cell.dateNumber === picker.day ? picker.theme.accentInk : picker.theme.ink
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: picker.day = dateNumber
                    }
                }
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                SpinBox {
                    id: hours
                    from: 0
                    to: 23
                    editable: true
                    wrap: true
                    value: picker.monthData.hour
                    Accessible.name: qsTr("Hour")
                    Layout.preferredWidth: 110
                }
                Label { text: ":" }
                SpinBox {
                    id: minutes
                    from: 0
                    to: 59
                    editable: true
                    wrap: true
                    value: picker.monthData.minute
                    Accessible.name: qsTr("Minute")
                    Layout.preferredWidth: 110
                }
            }
            Button {
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("Use current time")
                onClicked: {
                    picker.anchorTime = Math.floor(Date.now() / 1000)
                    picker.offset = 0
                    picker.day = picker.monthData.day
                    hours.value = picker.monthData.hour
                    minutes.value = picker.monthData.minute
                }
            }
        }
    }
    Label {
        text: picker.timestamp ? picker.backend.displayTime(Number(picker.timestamp), picker.persian)
                               : qsTr("Invalid or ambiguous local time")
        color: picker.theme.accent
        font.bold: true
    }
}
