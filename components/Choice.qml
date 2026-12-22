import QtQuick
import Quickshell
import qs.theme

// Segmented choice: one of a few options, side by side.
// Wraps on several rows past maxWidth (a Field gives its own width).
// model: [{ value, label }]; emits picked(value), doesn't change `value`.
// One stop for Tab; arrows pick the next option. In each theme's language:
// classic segments in a tray, constellation the accents' gradient, matrix
// an outlined pill, facade and modulaire a row of keys (KeyCap).
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    readonly property string look: theme.style.module ?? "classic"
    readonly property bool hardware: look === "facade" || look === "modulaire"

    property var model: []
    property var value

    signal picked(var value)

    property real maxWidth: Infinity
    readonly property real rowHeight: Math.max(theme.hit, 32)
    // Around the options: the tray (keys sit side by side, without one).
    readonly property real inset: hardware ? 0 : 3
    // The options side by side, and the margins.
    readonly property real natural: {
        let total = inset * 2 - row.spacing;
        for (let i = 0; i < options.count; i++)
            total += (options.itemAt(i)?.width ?? 0) + row.spacing;
        return Math.max(0, total);
    }
    readonly property bool wrapped: natural > maxWidth
    implicitWidth: Math.min(natural, maxWidth)
    implicitHeight: wrapped ? row.implicitHeight + inset * 2 : rowHeight

    function step(by: int): void {
        const at = model.findIndex(o => o.value === value);
        const next = at < 0 ? 0 : Math.max(0, Math.min(model.length - 1, at + by));
        if (next !== at && model.length)
            picked(model[next].value);
    }

    activeFocusOnTab: true
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)
    Accessible.role: Accessible.PageTabList
    Accessible.name: parent?.parent?.label ?? ""

    Rectangle {
        visible: !root.hardware
        anchors.fill: parent
        // Pill themes: no pill around several rows.
        radius: Math.min(root.theme.radius.control, root.rowHeight / 2)
        color: root.look === "matrix" ? "transparent" : root.theme.color.surface2
        border.width: root.look === "matrix" ? 1 : 0
        border.color: Qt.alpha(root.theme.color.ink, 0.22)
    }

    Flow {
        id: row

        x: root.inset
        y: root.inset
        width: root.wrapped ? root.maxWidth - root.inset * 2 : root.natural
        spacing: root.hardware ? 2 : 3

        Repeater {
            id: options
            model: root.model

            Item {
                id: option

                required property var modelData
                readonly property bool selected: modelData.value === root.value

                width: Math.max(label.implicitWidth + root.theme.space.m * 2 + key.ledRoom, 48)
                height: root.rowHeight - root.inset * 2
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.label
                Accessible.checked: selected
                Accessible.onPressAction: root.picked(modelData.value)

                Rectangle {
                    visible: !root.hardware
                    anchors.fill: parent
                    radius: root.theme.radius.control - 2
                    color: option.selected ? root.theme.color.accent : area.containsMouse ? root.theme.color.surface3 : "transparent"
                    gradient: root.look === "constellation" && option.selected ? sky : null

                    Gradient {
                        id: sky
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0
                            color: root.theme.color.accent
                        }
                        GradientStop {
                            position: 1
                            color: root.theme.color.accent2
                        }
                    }
                }

                // The chosen key stays down.
                KeyCap {
                    id: key
                    visible: root.hardware
                    anchors.fill: parent
                    pressed: option.selected || area.pressed
                    hovered: area.containsMouse
                    lit: option.selected
                    led: true
                }

                ThemedText {
                    id: label
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: key.ledRoom / 2
                    text: option.modelData.label
                    color: root.hardware ? key.ink : option.selected ? root.theme.color.onAccent : root.theme.color.ink
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(option.modelData.value)
                }
            }
        }
    }

    FocusRing {
        control: root
        radius: root.hardware ? 4 : Math.min(root.theme.radius.control, root.rowHeight / 2)
    }
}
