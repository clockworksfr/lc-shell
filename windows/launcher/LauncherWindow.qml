import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.launcher
import qs.theme

// Launcher overlay on the focused screen.
// Keys: Up/Down (or Ctrl+K/J), Enter, Shift+Enter (alternate action),
// Tab (next mode), Escape. Click outside to close.
PanelWindow {
    id: win

    property var theme: Themes.fallback

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lc-launcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    MouseArea {
        anchors.fill: parent
        onClicked: Launcher.close()
    }

    LauncherPanel {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.2
    }
}
