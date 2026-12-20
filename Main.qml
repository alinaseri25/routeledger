pragma ComponentBehavior: Bound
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
    required property var backend
    property bool storageReady: false
    Component.onCompleted: backend.loadLayout()
    Connections {
        target: window.backend
        function onLayoutLoaded(json, ready) {
            window.storageReady = ready
            window.restoreLayout(json)
        }
        function onLayoutFailed() { toast.showMessage(qsTr("Could not save settings.")) }
    }
    function restoreLayout(stored: string): void {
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
    palette.base: style.paper
    palette.text: style.ink
    palette.placeholderText: style.muted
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
            if (window.storageReady)
                window.backend.saveLayout(JSON.stringify(window.layoutConfig))
            toast.showMessage(style.dark ? qsTr("Dark theme enabled") : qsTr("Light theme enabled"))
        }
    }
    Pages.HomePage {
        id: home
        onTransferRequested: index => transferPanel.choose(index)
        backend: window.backend
        persian: (window.layoutConfig.dateLanguage ?? Qt.locale().name.slice(0, 2)) === "fa"
        onLanguageRequested: {
            window.layoutConfig = Object.assign({}, window.layoutConfig, {dateLanguage: persian ? "en" : "fa"})
            if (window.storageReady)
                window.backend.saveLayout(JSON.stringify(window.layoutConfig))
        }
        onMessage: text => toast.showMessage(text)
        anchors.fill: parent
        visible: !places.active && !activities.active
        theme: style
        storageReady: window.storageReady
        onPlacesRequested: places.active = true
        onActivitiesRequested: activities.active = true
    }
    Loader {
        id: activities
        anchors.fill: parent
        active: false
        sourceComponent: Pages.ActivitiesPage {
            onTransferRequested: transferPanel.choose(2)
            theme: style
            backend: window.backend
            onBackRequested: activities.active = false
            onMessage: text => toast.showMessage(text)
        }
    }
    Loader {
        id: places
        anchors.fill: parent
        active: false
        sourceComponent: Pages.PlacesPage {
            onTransferRequested: transferPanel.choose(1)
            theme: style
            backend: window.backend
            onBackRequested: places.active = false
            onMessage: text => toast.showMessage(text)
        }
    }
    Parts.JsonTransfer {
        id: transferPanel
        backend: window.backend
        onImported: layout => {
            if (layout)
                window.restoreLayout(layout)
            window.backend.loadTrips()
            if (places.item) {
                const catalog = places.item as Pages.PlacesPage
                catalog.refresh()
            }
            if (activities.item) {
                const catalog = activities.item as Pages.ActivitiesPage
                catalog.refresh()
            }
        }
    }
    onClosing: close => {
        if (transferPanel.visible) {
            close.accepted = false
            if (!transferPanel.busy)
                transferPanel.close()
            return
        }
        if (Qt.platform.os === "android" && activities.item) {
            close.accepted = false
            const activityPage = activities.item as Pages.ActivitiesPage
            activityPage.back()
        } else if (Qt.platform.os === "android" && places.item) {
            close.accepted = false
            const currentPage = places.item as Pages.PlacesPage
            currentPage.back()
        } else if (Qt.platform.os === "android" && home.draft) {
            close.accepted = false
            home.cancel()
        }
    }
    Parts.Toast {
        id: toast
        theme: style
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: style.gutter
        z: 1
    }
}
