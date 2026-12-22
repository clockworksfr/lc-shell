import QtQuick
import Quickshell
import qs.components
import qs.theme

// Titled group of fields on a settings page.
Column {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback

    property string title

    width: parent?.width ?? 0
    spacing: theme.space.s

    ThemedText {
        text: root.title
        label: true
        font.family: root.theme.font.title ?? root.theme.font.mono
        color: root.theme.color.soft
        topPadding: root.theme.space.m
    }
}
