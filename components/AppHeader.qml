import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../theme" as Style

ToolBar {
    id: bar
    required property Style.LedgerTheme theme
    signal themeRequested()
    background: Rectangle { color: bar.theme.paper }
    horizontalPadding: theme.gutter
    verticalPadding: 8
    contentItem: RowLayout {
        Label {
            text: qsTr("RouteLedger")
            font.bold: true
            font.pixelSize: 20
            color: bar.theme.ink
            Layout.fillWidth: true
        }
        Button {
            text: bar.theme.dark ? qsTr("Light mode") : qsTr("Dark mode")
            onClicked: bar.themeRequested()
        }
    }
}
