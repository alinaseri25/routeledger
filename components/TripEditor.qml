import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import "../theme" as Style

ScrollView {
    id: editor
    required property var backend
    required property Style.LedgerTheme theme
    required property var draft
    required property bool persian
    required property bool busy
    required property string error
    readonly property var trip: draft.trip ?? ({})
    readonly property var stop: draft.stop ?? ({})
    readonly property bool finishing: draft.action === "finish"
    readonly property bool whole: draft.action === "create" || draft.action === "edit"
    property var places: []
    property var activities: []
    signal managePlaces()
    signal manageActivities()
    signal cancel()
    signal submit(var data)
    signal readFailed()
    function refresh(): void {
        backend.searchPlaces("")
        backend.searchActivities("")
    }
    Component.onCompleted: refresh()
    Connections {
        target: editor.backend
        enabled: editor.visible
        function onPlacesLoaded(rows, success) {
            if (success)
                editor.places = rows
            else
                editor.readFailed()
        }
        function onActivitiesLoaded(rows, success) {
            if (success)
                editor.activities = rows
            else
                editor.readFailed()
        }
    }
    clip: true
    contentWidth: availableWidth
    ColumnLayout {
        width: Math.min(editor.availableWidth, 520)
        x: (editor.availableWidth - width) / 2
        enabled: !editor.busy
        spacing: 10
        RowLayout {
            Label {
                Layout.fillWidth: true
                font.bold: true
                font.pixelSize: 20
                wrapMode: Text.Wrap
                text: editor.finishing ? (editor.trip.end == null ? qsTr("Finish trip") : qsTr("Edit arrival"))
                    : editor.whole ? (editor.trip.id ? qsTr("Edit trip") : qsTr("New trip"))
                    : editor.stop.id ? qsTr("Edit stop") : qsTr("Add stop")
            }
            Button { text: qsTr("Cancel"); onClicked: editor.cancel() }
        }
        Label {
            visible: !!editor.trip.id
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            text: editor.trip.id ? editor.trip.originName + " → " + editor.trip.destinationName : ""
        }
        SearchChoice {
            id: place
            visible: !editor.finishing
            theme: editor.theme
            label: editor.whole ? qsTr("Origin") : qsTr("Stop")
            options: editor.places
            selectedId: (editor.whole ? editor.trip.origin : editor.stop.place) ?? ""
            originalName: (editor.whole ? editor.trip.originName : editor.stop.placeName) ?? ""
            onManage: editor.managePlaces()
        }
        SearchChoice {
            id: destination
            visible: editor.whole
            theme: editor.theme
            label: qsTr("Destination")
            options: editor.places
            selectedId: editor.trip.destination ?? ""
            originalName: editor.trip.destinationName ?? ""
            onManage: editor.managePlaces()
        }
        SearchChoice {
            id: activity
            visible: !editor.finishing
            theme: editor.theme
            label: qsTr("Activity starting here")
            options: editor.activities
            selectedId: (editor.whole ? editor.trip.activity : editor.stop.activity) ?? ""
            originalName: (editor.whole ? editor.trip.activityName : editor.stop.activityName) ?? ""
            onManage: editor.manageActivities()
        }
        Label {
            text: editor.finishing ? qsTr("Arrival time") : editor.whole ? qsTr("Departure time") : qsTr("Stop time")
            color: editor.theme.muted
        }
        TripCalendar {
            id: calendar
            Layout.fillWidth: true
            backend: editor.backend
            theme: editor.theme
            persian: editor.persian
            initial: (editor.finishing ? editor.trip.end : editor.whole ? editor.trip.start : editor.stop.time)
                     ?? Math.floor(Date.now() / 1000)
        }
        Label {
            visible: !!editor.error
            text: editor.error
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }
        Button {
            Layout.fillWidth: true
            highlighted: true
            text: editor.finishing && editor.trip.end == null ? qsTr("Finish trip") : qsTr("Save")
            enabled: !!calendar.timestamp && (editor.finishing ||
                     (!!place.selectedId && !!activity.selectedId && (!editor.whole || !!destination.selectedId)))
            onClicked: editor.submit({trip: editor.trip.id ?? "", stop: editor.stop.id ?? "",
                time: calendar.timestamp, place: place.selectedId, destination: destination.selectedId,
                activity: activity.selectedId})
        }
        Item { implicitHeight: 12 }
    }
}
