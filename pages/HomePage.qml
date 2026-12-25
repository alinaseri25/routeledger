pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../theme" as Style
import "../components" as Parts

Item {
    id: page
    required property Style.LedgerTheme theme
    required property bool storageReady
    required property var backend
    required property bool persian
    signal placesRequested()
    signal activitiesRequested()
    signal languageRequested()
    signal transferRequested(int index)
    signal message(string text)
    property var draft: null
    property bool busy: false
    property string error: ""
    property bool loading: true
    property string expandedTripId: ""
    function cancel(): void {
        if (!busy) {
            draft = null
            error = ""
        }
    }
    function submit(action: string, data: var): void {
        busy = true
        error = ""
        backend.changeTrip(action, data)
    }
    onStorageReadyChanged: if (storageReady) backend.loadTrips()
    onVisibleChanged: {
        if (visible && storageReady) {
            backend.loadTrips()
            if (form.item) {
                const current = form.item as Parts.TripEditor
                current.refresh()
            }
        }
    }
    Connections {
        target: page.backend
        function onTripsLoaded(rows, success) {
            page.loading = false
            if (success) {
                const keepY = journal.contentY
                journal.model = rows
                Qt.callLater(() => {
                    journal.contentY = Math.min(keepY, Math.max(0, journal.contentHeight - journal.height))
                })
            } else {
                page.error = qsTr("Could not read trips.")
            }
        }
        function onTripChanged(reason) {
            page.busy = false
            if (reason) {
                page.error = reason
                return
            }
            page.message(page.draft ? qsTr("Trip saved") : qsTr("Removed"))
            page.cancel()
        }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        visible: !page.draft
        enabled: !page.busy
        spacing: 8
        RowLayout {
            Label {
                text: qsTr("My trips")
                font.pixelSize: 26
                font.bold: true
                Layout.fillWidth: true
            }
            Button {
                text: qsTr("+ New trip")
                highlighted: true
                enabled: page.storageReady
                onClicked: {
                    page.error = ""
                    page.draft = {action: "create"}
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 4
            Button { text: qsTr("Places"); enabled: page.storageReady; onClicked: page.placesRequested() }
            Button { text: qsTr("Activities"); enabled: page.storageReady; onClicked: page.activitiesRequested() }
            Button { text: qsTr("Trips JSON"); enabled: page.storageReady; onClicked: page.transferRequested(3) }
            Button { text: qsTr("Database JSON"); enabled: page.storageReady; onClicked: page.transferRequested(0) }
            Button {
                text: page.persian ? qsTr("FA · Jalali") : qsTr("EN · Gregorian")
                Accessible.name: qsTr("Switch date language")
                onClicked: page.languageRequested()
            }
        }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            visible: !page.storageReady || !!page.error || journal.count === 0
            text: !page.storageReady ? qsTr("Could not open local storage. Check free space and restart.")
                  : page.error || (page.loading ? qsTr("Loading trips...") : qsTr("Create your first trip to start a journal."))
        }
        ListView {
            id: journal
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12
            clip: true
            ScrollBar.vertical: ScrollBar {}
            delegate: Parts.TripCard {
                id: card
                required property var modelData
                width: journal.width
                theme: page.theme
                backend: page.backend
                persian: page.persian
                trip: modelData
                expanded: page.expandedTripId === card.trip.id
                onToggled: open => {
                    page.expandedTripId = open ? card.trip.id : ""
                }
                onRequest: (action, stop) => {
                    page.error = ""
                    if (action === "deleteTrip" || action === "deleteStop") {
                        confirm.tripId = card.trip.id
                        confirm.stopId = stop?.id ?? ""
                        confirm.open()
                    } else {
                        page.expandedTripId = card.trip.id
                        page.draft = {action: action, trip: card.trip, stop: stop}
                    }
                }
            }
        }
    }
    Loader {
        anchors.fill: parent
        anchors.margins: 14
        active: !!page.draft
        id: form
        sourceComponent: Parts.TripEditor {
            id: editor
            draft: page.draft ?? ({})
            theme: page.theme
            backend: page.backend
            persian: page.persian
            busy: page.busy
            error: page.error
            onReadFailed: page.error = qsTr("Could not load places or activities.")
            onManagePlaces: page.placesRequested()
            onManageActivities: page.activitiesRequested()
            onCancel: page.cancel()
            onSubmit: data => page.submit(page.draft.action, data)
        }
    }
    Dialog {
        id: confirm
        property string tripId
        property string stopId
        anchors.centerIn: parent
        width: Math.min(340, page.width - 24)
        modal: true
        title: stopId ? qsTr("Delete this stop?") : qsTr("Delete trip and its stops?")
        standardButtons: Dialog.Yes | Dialog.No
        onAccepted: {
            if (!stopId && page.expandedTripId === tripId)
                page.expandedTripId = ""
            page.submit(stopId ? "deleteStop" : "deleteTrip", {trip: tripId, stop: stopId})
        }
    }
}
