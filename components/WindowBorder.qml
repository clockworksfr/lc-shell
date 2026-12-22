import QtQuick
import Quickshell
import qs.services
import qs.theme

// The border of a shell window (settings, detail panels), like Hyprland's
// window borders: their width (general:border_size) and their color
// (HyprBorders.active: the theme's, or the chosen accent). Laid over
// the window's content, following its corners.
Rectangle {
    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback

    anchors.fill: parent
    color: "transparent"
    border.width: HyprBorders.borderSize
    border.color: HyprBorders.enabled ? HyprBorders.active(theme.color) : theme.color.line
}
