import QtQuick
import Quickshell
import qs.components
import qs.theme

// Round icon button of the settings window's header.
Rectangle {
    id: head

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback

    property string icon
    property string name

    signal clicked

    width: 32
    height: 32
    radius: 16
    color: headArea.containsMouse ? head.theme.color.surface3 : "transparent"
    Accessible.role: Accessible.Button
    Accessible.name: name

    Icon {
        anchors.centerIn: parent
        name: head.icon
        size: 20
    }

    MouseArea {
        id: headArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: head.clicked()
    }
}
