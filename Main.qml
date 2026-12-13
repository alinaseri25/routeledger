import QtQuick
import QtQuick.Controls.Basic
import "theme" as Style
import "components" as Parts
import "pages" as Pages

ApplicationWindow {
    id: window
    width: 760
    height: 620
    minimumWidth: 300
    minimumHeight: 300
    visible: false
    property var layoutConfig: ({})
    Component.onCompleted: {
        const stored = myBackend.loadLayout()
        try {
            const config = JSON.parse(stored)
            if (config !== null && typeof config === "object" && !Array.isArray(config)) {
                window.layoutConfig = config
                if (["system", "light", "dark"].includes(config.themeMode))
                    style.mode = config.themeMode
            }
        } catch (error) {
            console.warn("Invalid UI layout JSON; using defaults.")
        }
        window.visible = true
    }
    title: qsTr("RouteLedger")
    color: style.canvas
    palette.window: style.canvas
    palette.windowText: style.ink
    palette.button: style.paper
    palette.buttonText: style.ink
    palette.highlight: style.accent
    palette.highlightedText: style.accentInk
    Style.LedgerTheme { id: style }
    header: Parts.AppHeader {
        theme: style
        onThemeRequested: {
            style.toggle()
            window.layoutConfig.themeMode = style.mode
            myBackend.saveLayout(JSON.stringify(window.layoutConfig))
            toast.showMessage(style.dark ? qsTr("Dark theme enabled") : qsTr("Light theme enabled"))
        }
    }
    Pages.HomePage { anchors.fill: parent; theme: style }
    Parts.Toast {
        id: toast
        theme: style
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: style.gutter
        z: 1
    }
}
