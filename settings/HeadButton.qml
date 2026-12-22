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

    width: Math.max(32, theme.hit)
    height: width
    radius: width / 2
    activeFocusOnTab: true
    Keys.onSpacePressed: clicked()
    Keys.onReturnPressed: clicked()
    Accessible.onPressAction: clicked()
    color: headArea.containsMouse ? head.theme.color.surface3 : "transparent"
    Accessible.role: Accessible.Button
    Accessible.name: name

    FocusRing {
        gap: 0
        radius: head.radius
    }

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
