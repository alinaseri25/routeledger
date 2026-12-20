import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../theme" as Style

ScrollView {
    id: editor
    required property Style.LedgerTheme theme
    required property var record
    required property bool busy
    required property string error
    signal submitted(var data)
    signal cancelled()
    contentWidth: availableWidth
    clip: true
    ColumnLayout {
        width: editor.availableWidth
        spacing: 12
        enabled: !editor.busy
        Label {
            text: editor.record.id ? qsTr("Edit activity") : qsTr("New activity")
            color: editor.theme.ink
            font.pixelSize: 24
            font.bold: true
        }
        Label { text: qsTr("Name *") }
        TextField {
            id: activityName
            Layout.fillWidth: true
            text: editor.record.name ?? ""
            Accessible.name: qsTr("Activity name")
            placeholderText: qsTr("Walking, waiting for a bus...")
        }
        Label { text: qsTr("Description") }
        TextArea {
            id: notes
            Layout.fillWidth: true
            Layout.minimumHeight: 90
            text: editor.record.description ?? ""
            wrapMode: TextEdit.Wrap
            Accessible.name: qsTr("Description")
        }
        Label {
            text: editor.error
            visible: text.length > 0
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }
        RowLayout {
            Button { text: qsTr("Cancel"); onClicked: editor.cancelled() }
            Button {
                text: qsTr("Save activity")
                highlighted: true
                enabled: activityName.text.trim().length > 0
                onClicked: editor.submitted({
                    id: editor.record.id ?? "", name: activityName.text, description: notes.text
                })
            }
        }
    }
}
