pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../components" as Parts
import "../theme" as Style

Item {
    id: page
    required property Style.LedgerTheme theme
    required property var backend
    signal backRequested()
    signal transferRequested()
    signal message(string text)
    property var selected: null
    property bool busy: false
    property bool loading: true
    property string error: ""
    function refresh(): void {
        loading = true
        backend.searchActivities(search.text)
    }
    function back(): void {
        if (busy)
            return
        if (selected) {
            selected = null
            error = ""
        } else {
            backRequested()
        }
    }
    Component.onCompleted: refresh()
    Connections {
        target: page.backend
        function onActivitiesLoaded(activities, success) {
            page.loading = false
            if (success && !page.selected)
                page.error = ""
            list.model = activities
            if (!success)
                page.error = qsTr("Could not read activities.")
        }
        function onActivityChanged(error) {
            page.busy = false
            page.error = error
            if (!error) {
                page.message(page.selected ? qsTr("Activity saved") : qsTr("Activity removed"))
                page.selected = null
                page.refresh()
            }
        }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: page.theme.gutter
        spacing: 12
        visible: !page.selected
        RowLayout {
            Button { text: qsTr("Back"); enabled: !page.busy; onClicked: page.back() }
            Item { Layout.fillWidth: true }
            Button { text: qsTr("JSON"); enabled: !page.busy; onClicked: page.transferRequested() }
            Button {
                text: qsTr("+ New activity")
                highlighted: true
                enabled: !page.busy
                onClicked: {
                    page.error = ""
                    page.selected = {}
                }
            }
        }
        Label {
            text: qsTr("Travel activities")
            font.pixelSize: 28
            font.bold: true
            color: page.theme.ink
        }
        TextField {
            id: search
            Layout.fillWidth: true
            placeholderText: qsTr("Search by name or description")
            Accessible.name: placeholderText
            onTextChanged: debounce.restart()
            Timer { id: debounce; interval: 180; onTriggered: page.refresh() }
        }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            visible: !!page.error || list.count === 0
            text: page.error || (page.loading ? qsTr("Loading activities...")
                  : search.text ? qsTr("No matching activities.") : qsTr("Add an activity to get started."))
        }
        ListView {
            id: list
            Layout.fillHeight: true
            Layout.fillWidth: true
            clip: true
            spacing: 10
            enabled: !page.busy
            ScrollBar.vertical: ScrollBar {}
            delegate: Parts.PlaceCard {
                required property var modelData
                place: modelData
                width: list.width
                theme: page.theme
                onEditRequested: {
                    page.error = ""
                    page.selected = modelData
                }
                onDeleteRequested: {
                    confirm.record = modelData
                    confirm.open()
                }
            }
        }
    }
    Loader {
        anchors.fill: parent
        anchors.margins: page.theme.gutter
        active: !!page.selected
        sourceComponent: Parts.ActivityEditor {
            record: page.selected ?? ({})
            theme: page.theme
            busy: page.busy
            error: page.error
            onCancelled: page.back()
            onSubmitted: data => {
                page.busy = true
                page.backend.saveActivity(data)
            }
        }
    }
    Dialog {
        id: confirm
        property var record: ({})
        modal: true
        anchors.centerIn: parent
        width: Math.min(page.width - 24, 380)
        title: qsTr("Delete activity?")
        standardButtons: Dialog.Yes | Dialog.No
        contentItem: Label {
            text: qsTr("Remove %1 from your activities?").arg(confirm.record.name ?? "")
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
        }
        onAccepted: {
            page.busy = true
            page.backend.removeActivity(record.id)
        }
    }
}
