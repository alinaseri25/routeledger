pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import "../theme" as Style

ColumnLayout {
    id: choice
    required property Style.LedgerTheme theme
    required property string label
    required property var options
    property string selectedId: ""
    property string originalName: ""
    signal manage()
    readonly property var current: options.find(row => row.id === selectedId)
    Label { text: choice.label; color: choice.theme.muted }
    RowLayout {
        Button {
            id: toggle
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            checkable: true
            text: choice.current?.name ?? (choice.originalName || qsTr("Select..."))
            contentItem: Label {
                text: toggle.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                color: choice.theme.ink
                rightPadding: 20
                Label { anchors.right: parent.right; text: toggle.checked ? "▴" : "▾" }
            }
            onClicked: {
                filter.clear()
                if (checked)
                    filter.forceActiveFocus()
            }
        }
        Button {
            text: "+"
            Layout.preferredWidth: 44
            Accessible.name: qsTr("Manage %1").arg(choice.label)
            onClicked: {
                toggle.checked = false
                choice.manage()
            }
        }
    }
    TextField {
        id: filter
        visible: toggle.checked
        Layout.fillWidth: true
        placeholderText: qsTr("Search %1").arg(choice.label)
    }
    ListView {
        id: matches
        visible: toggle.checked
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(180, Math.max(44, count * 44))
        clip: true
        model: choice.options.filter(row =>
            [row.name, row.address, row.description].join(" ").toLocaleLowerCase()
            .includes(filter.text.trim().toLocaleLowerCase()))
        ScrollBar.vertical: ScrollBar {}
        Label {
            visible: matches.count === 0
            text: qsTr("No matches. Use + to add one.")
            color: choice.theme.muted
        }
        delegate: ItemDelegate {
            id: option
            required property var modelData
            width: matches.width
            height: 44
            highlighted: modelData.id === choice.selectedId
            contentItem: Label {
                text: [option.modelData.name, option.modelData.address || option.modelData.description]
                      .filter(value => value).join("  ·  ")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }
            onClicked: {
                choice.selectedId = modelData.id
                toggle.checked = false
            }
        }
    }
}
