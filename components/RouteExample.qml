pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../theme" as Style

Rectangle {
    id: card
    required property Style.LedgerTheme theme
    color: theme.paper
    border.color: theme.line
    radius: theme.corner
    implicitHeight: body.implicitHeight + 2 * theme.gutter
    ColumnLayout {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: card.theme.gutter }
        spacing: 10
        Label {
            text: qsTr("EXAMPLE ROUTE")
            color: card.theme.accent
            font.bold: true
            font.letterSpacing: 1.4
        }
        Label {
            text: qsTr("Home to office")
            font.pixelSize: 23
            color: card.theme.ink
        }
        Label {
            text: qsTr("48 min  /  Bus and metro  /  6,000 toman")
            color: card.theme.muted
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }
        Button {
            id: details
            checkable: true
            text: checked ? qsTr("Hide itinerary") : qsTr("View itinerary")
        }
        Repeater {
            model: details.checked ? [
                qsTr("08:12   Leave home on foot"), qsTr("08:19   Wait at the bus stop"),
                qsTr("08:22   Board bus 18"), qsTr("08:35   Walk from Ghane station"),
                qsTr("08:40   Wait at Sayyad Shirazi station"), qsTr("08:45   Board the metro"),
                qsTr("08:55   Walk from Taleghani station"), qsTr("09:00   Arrive at the office")
            ] : []
            delegate: Label {
                required property string modelData
                text: modelData
                color: card.theme.ink
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
        }
    }
}
