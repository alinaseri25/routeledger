import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Dialogs as Files

Dialog {
    id: panel
    required property var backend
    signal imported(string layout)
    property bool busy: false
    property bool importing: false
    property var conflicts: []
    property var answers: []
    property string status: ""
    readonly property string scope: ["all", "places", "travel_activities", "trips", "trip_stops", "ui_settings"][scopeBox.currentIndex]
    readonly property var conflict: conflicts[answers.length] ?? null
    function choose(index: int): void {
        scopeBox.currentIndex = index
        status = ""
        open()
    }
    function decide(add: bool): void {
        answers = answers.concat([add])
        if (!conflict)
            backend.resolveImport(answers)
    }
    anchors.centerIn: parent
    width: Math.min(parent.width - 24, 440)
    height: Math.min(parent.height - 20, body.implicitHeight + 40)
    modal: true
    closePolicy: busy ? Popup.NoAutoClose : Popup.CloseOnEscape
    contentItem: ScrollView {
        id: viewport
        contentWidth: availableWidth
        clip: true
        ColumnLayout {
            id: body
            width: viewport.availableWidth
            spacing: 10
            Label {
                text: qsTr("JSON transfer")
                font.pixelSize: 20
                font.bold: true
            }
            ComboBox {
                id: scopeBox
                Layout.fillWidth: true
                enabled: !panel.busy
                model: [qsTr("Entire database"), qsTr("Places"), qsTr("Activities"),
                        qsTr("Trips"), qsTr("Trip stops"), qsTr("UI settings")]
            }
            Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                visible: !panel.busy
                text: panel.scope === "all" ? qsTr("Merge all tables, including deleted rows. Imported settings override matching keys.")
                    : panel.scope === "trips" ? qsTr("Trips include referenced places and activities. Stops are separate. Import adds new trips.")
                    : panel.scope === "trip_stops" ? qsTr("Stops include their linked trips, places and activities. Missing parents will be added.")
                      : panel.scope === "ui_settings" ? qsTr("Imported settings override matching keys.")
                      : qsTr("Includes deleted rows. Duplicate names require approval.")
            }
            RowLayout {
                visible: !panel.busy
                Button { text: qsTr("Import"); onClicked: { panel.importing = true; reader.open() } }
                Button { text: qsTr("Export"); onClicked: { panel.importing = false; writer.open() } }
            }
            Label {
                Layout.fillWidth: true
                visible: panel.busy && !panel.conflict
                text: qsTr("Processing...")
            }
            Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: panel.conflict ? qsTr("%1 of %2 · %3 already exists. Add another copy?\n%4\n%5")
                    .arg(panel.answers.length + 1).arg(panel.conflicts.length)
                    .arg(panel.conflict.table === "places" ? qsTr("Place") : qsTr("Activity"))
                    .arg(panel.conflict.name).arg(panel.conflict.detail) : panel.status
                visible: !!text
            }
            Button {
                visible: !!panel.conflict
                text: qsTr("Add another copy")
                onClicked: panel.decide(true)
            }
            Button {
                visible: !!panel.conflict
                text: qsTr("Use existing")
                onClicked: panel.decide(false)
            }
            Button {
                visible: !panel.busy || !!panel.conflict
                text: panel.busy ? qsTr("Cancel import") : qsTr("Close")
                onClicked: {
                    if (panel.busy) {
                        panel.conflicts = []
                        panel.backend.resolveImport([])
                    } else {
                        panel.close()
                    }
                }
            }
        }
    }
    function start(file: url): void {
        busy = true
        status = ""
        answers = []
        conflicts = []
        backend.transfer(file, scope, importing)
    }
    Files.FileDialog {
        id: reader
        fileMode: Files.FileDialog.OpenFile
        nameFilters: [qsTr("JSON files (*.json)"), qsTr("All files (*)")]
        onAccepted: panel.start(selectedFile)
    }
    Files.FileDialog {
        id: writer
        fileMode: Files.FileDialog.SaveFile
        defaultSuffix: "json"
        nameFilters: [qsTr("JSON files (*.json)")]
        onAccepted: panel.start(selectedFile)
    }
    Connections {
        target: panel.backend
        function onDuplicatesFound(conflicts) { panel.conflicts = conflicts }
        function onTransferDone(error, layout) {
            panel.busy = false
            panel.conflicts = []
            panel.status = error || (panel.importing ? qsTr("Import complete.") : qsTr("Export complete."))
            if (!error && panel.importing)
                panel.imported(layout)
        }
    }
}
