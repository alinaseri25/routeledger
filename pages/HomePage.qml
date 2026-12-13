import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../theme" as Style
import "../components" as Parts

ScrollView {
    id: page
    required property Style.LedgerTheme theme
    contentWidth: availableWidth
    clip: true
    ColumnLayout {
        width: Math.min(page.availableWidth, 760)
        x: (page.availableWidth - width) / 2
        spacing: 14
        Item { implicitHeight: 8 }
        Label {
            Layout.leftMargin: page.theme.gutter
            text: qsTr("TRAVEL JOURNAL")
            font.bold: true
            font.letterSpacing: 1.6
            color: page.theme.accent
        }
        Label {
            Layout.leftMargin: page.theme.gutter
            text: qsTr("My trips")
            font.pixelSize: 36
            font.bold: true
            color: page.theme.ink
        }
        Label {
            Layout.fillWidth: true
            Layout.leftMargin: page.theme.gutter
            Layout.rightMargin: page.theme.gutter
            text: qsTr("No recorded trips yet. Explore the example below to see the stops, travel time and fares for a trip.")
            color: page.theme.muted
            wrapMode: Text.Wrap
        }
        Parts.RouteExample {
            theme: page.theme
            Layout.fillWidth: true
            Layout.leftMargin: page.theme.gutter
            Layout.rightMargin: page.theme.gutter
        }
        Item { implicitHeight: page.theme.gutter }
    }
}
