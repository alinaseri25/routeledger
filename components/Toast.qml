import QtQuick
import QtQuick.Controls.Basic
import "../theme" as Style

Rectangle {
    id: toast
    required property Style.LedgerTheme theme
    property string message: ""
    function showMessage(text: string): void {
        if (!text.trim())
            return
        message = text
        expiry.restart()
        Accessible.announce(text, Accessible.Polite)
    }
    opacity: expiry.running ? 1 : 0
    visible: opacity > 0
    width: Math.max(0, Math.min(parent ? parent.width - 24 : 360, 480, label.implicitWidth + 32))
    height: label.implicitHeight + 20
    radius: theme.corner
    color: theme.accent
    Behavior on opacity { NumberAnimation { duration: 150 } }
    Timer { id: expiry; interval: 4000 }
    Label {
        id: label
        anchors.centerIn: parent
        width: Math.max(0, parent.width - 32)
        text: toast.message
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        color: toast.theme.accentInk
    }
}
