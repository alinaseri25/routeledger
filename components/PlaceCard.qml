import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../theme" as Style

Rectangle {
    id: card
    required property Style.LedgerTheme theme
    required property var place
    signal editRequested()
    signal deleteRequested()
    radius: theme.corner
    color: theme.paper
    border.color: theme.line
    implicitHeight: body.implicitHeight + 28
    ColumnLayout {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 6
        Label {
            Layout.fillWidth: true
            text: card.place.name
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.bold: true
            font.pixelSize: 19
            color: card.theme.ink
        }
        Label {
            Layout.fillWidth: true
            text: [card.place.address, card.place.description,
                   card.place.latitude ? card.place.latitude + ", " + card.place.longitude : ""]
                  .filter(value => value).join("\n")
            textFormat: Text.PlainText
            visible: text.length > 0
            wrapMode: Text.Wrap
            color: card.theme.muted
        }
        RowLayout {
            Button { text: qsTr("Edit"); onClicked: card.editRequested() }
            Button { text: qsTr("Delete"); onClicked: card.deleteRequested() }
        }
    }
}
