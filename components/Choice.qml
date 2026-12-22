import QtQuick
import Quickshell
import qs.theme

// Segmented choice: one of a few options, side by side.
// Wraps on several rows past maxWidth (a Field gives its own width).
// model: [{ value, label }]; emits picked(value), doesn't change `value`.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback

    property var model: []
    property var value

    signal picked(var value)

    property real maxWidth: Infinity
    readonly property real rowHeight: Math.max(theme.hit, 32)
    // The options side by side, and the 3 px margins.
    readonly property real natural: {
        let total = 6 - row.spacing;
        for (let i = 0; i < options.count; i++)
            total += (options.itemAt(i)?.width ?? 0) + row.spacing;
        return Math.max(0, total);
    }
    readonly property bool wrapped: natural > maxWidth
    implicitWidth: Math.min(natural, maxWidth)
    implicitHeight: wrapped ? row.implicitHeight + 6 : rowHeight

    Rectangle {
        anchors.fill: parent
        // Pill themes: no pill around several rows.
        radius: Math.min(root.theme.radius.control, root.rowHeight / 2)
        color: root.theme.color.surface2
    }

    Flow {
        id: row

        x: 3
        y: 3
        // Half a pixel spare: rounding must not wrap the last one.
        width: root.wrapped ? root.maxWidth - 6 : root.natural
        spacing: 3

        Repeater {
            id: options
            model: root.model

            Rectangle {
                required property var modelData
                readonly property bool selected: modelData.value === root.value

                width: Math.max(label.implicitWidth + root.theme.space.m * 2, 48)
                height: root.rowHeight - 6
                radius: root.theme.radius.control - 2
                color: selected ? root.theme.color.accent : area.containsMouse ? root.theme.color.surface3 : "transparent"

                ThemedText {
                    id: label
                    anchors.centerIn: parent
                    text: parent.modelData.label
                    color: parent.selected ? root.theme.color.onAccent : root.theme.color.ink
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(parent.modelData.value)
                }
            }
        }
    }
}
