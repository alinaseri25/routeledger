pragma ComponentBehavior: Bound
import QtQuick
import QtCore
import QtPositioning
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
    property bool locating: false
    property string locationError: ""
    contentWidth: availableWidth
    clip: true

    function locate(): void {
        locationError = ""
        locating = true
        if (permission.status === Qt.Granted)
            sourceLoader.active = true
        else if (permission.status === Qt.Undetermined)
            permission.request()
        else
            fail(qsTr("Location access denied. Enter coordinates manually or enable access in Settings."))
    }
    function fail(reason: string): void {
        locating = false
        sourceLoader.active = false
        locationError = reason
    }
    LocationPermission {
        id: permission
        accuracy: LocationPermission.Precise
        availability: LocationPermission.WhenInUse
        onStatusChanged: {
            if (editor.locating && status !== Qt.Undetermined)
                editor.locate()
        }
    }
    Loader {
        id: sourceLoader
        active: false
        sourceComponent: PositionSource {
            id: gps
            Component.onCompleted: {
                if (valid)
                    update(20000)
                else
                    editor.fail(qsTr("Location unavailable. Enter coordinates manually."))
            }
            onPositionChanged: {
                if (editor.locating && position.latitudeValid && position.longitudeValid) {
                    latitude.text = position.coordinate.latitude.toFixed(7)
                    longitude.text = position.coordinate.longitude.toFixed(7)
                    editor.locating = false
                    sourceLoader.active = false
                }
            }
            onSourceErrorChanged: {
                if (editor.locating && sourceError !== PositionSource.NoError)
                    editor.fail(qsTr("Could not get your location. Try again or enter coordinates."))
            }
        }
    }
    Timer {
        running: sourceLoader.active
        interval: 22000
        onTriggered: editor.fail(qsTr("Location request timed out."))
    }
    ColumnLayout {
        width: editor.availableWidth
        spacing: 10
        Label {
            text: editor.record.id ? qsTr("Edit place") : qsTr("New place")
            font.pixelSize: 24
            font.bold: true
            color: editor.theme.ink
        }
        Label { text: qsTr("Name *") }
        TextField {
            id: placeName
            text: editor.record.name ?? ""
            Layout.fillWidth: true
            Accessible.name: qsTr("Place name")
            placeholderText: qsTr("Home, office, bus stop...")
        }
        Label { text: qsTr("Address") }
        TextField {
            id: address
            text: editor.record.address ?? ""
            Layout.fillWidth: true
            Accessible.name: qsTr("Address")
        }
        Label { text: qsTr("Description") }
        TextArea {
            id: notes
            text: editor.record.description ?? ""
            Layout.fillWidth: true
            Layout.minimumHeight: 72
            wrapMode: TextEdit.Wrap
            Accessible.name: qsTr("Description")
        }
        Button {
            text: editor.locating ? qsTr("Finding location...") : qsTr("Use current location")
            enabled: !editor.locating && !editor.busy
            onClicked: editor.locate()
        }
        RowLayout {
            TextField {
                id: latitude
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: editor.record.latitude ?? ""
                placeholderText: qsTr("Latitude")
                Accessible.name: placeholderText
                readOnly: editor.locating
            }
            TextField {
                id: longitude
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: editor.record.longitude ?? ""
                placeholderText: qsTr("Longitude")
                Accessible.name: placeholderText
                readOnly: editor.locating
            }
        }
        Label {
            Layout.fillWidth: true
            text: editor.error || editor.locationError
            visible: text.length > 0
            wrapMode: Text.Wrap
        }
        RowLayout {
            Button {
                text: qsTr("Cancel")
                enabled: !editor.busy
                onClicked: editor.cancelled()
            }
            Button {
                text: qsTr("Save place")
                highlighted: true
                enabled: !editor.busy && !editor.locating && placeName.text.trim().length > 0
                onClicked: editor.submitted({
                    id: editor.record.id ?? "", name: placeName.text,
                    address: address.text, description: notes.text,
                    latitude: latitude.text, longitude: longitude.text
                })
            }
        }
        Item { implicitHeight: 12 }
    }
}
