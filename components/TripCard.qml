pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../theme" as Style

Rectangle {
    id: card
    required property var trip
    required property var backend
    required property bool persian
    required property Style.LedgerTheme theme
    signal request(string action, var stop)
    signal toggled(bool open)
    property bool expanded: false
    color: expanded ? theme.paperSelected : theme.paper
    border.color: expanded ? theme.accent : theme.line
    border.width: expanded ? 2 : 1
    radius: theme.corner
    implicitHeight: body.implicitHeight + 28
    MouseArea {
        anchors.fill: parent
        onClicked: card.toggled(!card.expanded)
    }
    ColumnLayout {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 8
        Label {
            text: card.trip.end == null ? qsTr("IN PROGRESS") : qsTr("COMPLETED")
            color: card.theme.accent
            font.bold: true
            font.letterSpacing: 1.3
        }
        Label {
            text: card.trip.originName + " → " + card.trip.destinationName
            textFormat: Text.PlainText
            font.pixelSize: 20
            font.bold: true
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        Label {
            text: card.backend.displayTime(card.trip.start, card.persian) + "  ·  " + card.trip.activityName
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        Label {
            visible: card.trip.end != null
            text: visible ? qsTr("Arrived: %1").arg(card.backend.displayTime(card.trip.end, card.persian)) : ""
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Button {
                visible: card.trip.end == null
                highlighted: true
                text: qsTr("+ Add stop")
                onClicked: card.request("addStop", null)
            }
            Button {
                text: card.trip.end == null ? qsTr("Finish trip") : qsTr("Edit arrival")
                onClicked: card.request("finish", null)
            }
            Button {
                id: more
                text: card.expanded ? qsTr("Hide details") : qsTr("Details (%1)").arg(card.trip.stops.length)
                onClicked: card.toggled(!card.expanded)
            }
        }
        ColumnLayout {
            visible: card.expanded
            Layout.fillWidth: true
            Repeater {
                model: card.expanded ? card.trip.stops : []
                delegate: ColumnLayout {
                    id: entry
                    required property var modelData
                    Layout.fillWidth: true
                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: card.theme.line }
                    Label {
                        text: card.backend.displayTime(entry.modelData.time, card.persian)
                        color: card.theme.muted
                    }
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        text: entry.modelData.placeName + "  ·  " + entry.modelData.activityName
                    }
                    RowLayout {
                        Button { text: qsTr("Edit"); onClicked: card.request("editStop", entry.modelData) }
                        Button { text: qsTr("Delete"); onClicked: card.request("deleteStop", entry.modelData) }
                    }
                }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: card.theme.line }
            RowLayout {
                Button { text: qsTr("Edit trip"); onClicked: card.request("edit", null) }
                Button { text: qsTr("Delete trip"); onClicked: card.request("deleteTrip", null) }
            }
        }
    }
}
