import QtQuick

QtObject {
    property string mode: "system"
    readonly property bool dark: mode === "system"
                                 ? Application.styleHints.colorScheme === Qt.Dark
                                 : mode === "dark"
    function toggle(): void { mode = dark ? "light" : "dark" }
    readonly property color canvas: dark ? "#111B19" : "#F3F5EF"
    readonly property color paper: dark ? "#1B2926" : "#FFFFFF"
    readonly property color paperSelected: dark ? "#24362F" : "#EAF3EC"
    readonly property color ink: dark ? "#F1F5EB" : "#182D25"
    readonly property color muted: dark ? "#B1C4B9" : "#50665A"
    readonly property color line: dark ? "#394E43" : "#CDD8CD"
    readonly property color accent: dark ? "#A5E6AF" : "#21643F"
    readonly property color accentInk: dark ? "#102C1B" : "#FFFFFF"
    readonly property int gutter: 20
    readonly property int corner: 16
}
