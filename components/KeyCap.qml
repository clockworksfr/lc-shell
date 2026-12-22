import QtQuick
import Quickshell
import qs.theme

// The face of a hardware key, for buttons and choices: facade a metal key
// with a LED, modulaire a molded key, lit in the lamp orange (`lit`).
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    readonly property bool metal: theme.style.module === "facade"

    property bool pressed: false
    property bool hovered: false
    // Facade: the LED on; modulaire: the key itself.
    property bool lit: false
    // Facade: whether the key has a LED (room for it: `ledRoom`).
    property bool led: false
    readonly property real ledRoom: metal && led ? 13 : 0
    readonly property color ink: metal ? theme.color.keyInk : lit ? theme.color.onVivid ?? theme.color.onAccent : theme.color.ink
    readonly property color face: lit ? theme.color.vivid ?? theme.color.accent : theme.color.surface
    readonly property bool light: theme.variant === "light"

    // The key's bottom edge, hidden when pressed.
    Rectangle {
        anchors.fill: parent
        radius: cap.radius
        color: root.metal ? root.theme.color.keyEdge ?? "black" : Qt.alpha("black", root.light ? 0.45 : 0.7)
    }

    Rectangle {
        id: cap

        x: 1
        y: root.pressed ? 2 : 1
        width: parent.width - 2
        height: parent.height - 3
        radius: root.metal ? 4 : 3
        gradient: Gradient {
            GradientStop {
                position: 0
                color: root.metal ? (root.pressed ? root.theme.color.keyPressed : root.hovered ? Qt.lighter(root.theme.color.keyTop, 1.08) : root.theme.color.keyTop) ?? "#5A5E61" : Qt.lighter(root.face, root.pressed ? 1 : (root.lit ? 1.12 : root.light ? 1.12 : 1.45) + (root.hovered ? 0.06 : 0))
            }
            GradientStop {
                position: 1
                color: root.metal ? root.theme.color.keyBottom ?? "#3A3E41" : Qt.darker(root.face, root.lit ? 1.04 : root.light ? 1.03 : 0.9)
            }
        }

        // Light on the top edge.
        Rectangle {
            visible: !root.pressed
            x: 2
            width: parent.width - 4
            height: 1
            color: root.metal ? root.theme.color.keyHighlight ?? "#33FFFFFF" : Qt.alpha("white", root.light ? 0.7 : 0.18)
        }

        Rectangle {
            visible: root.ledRoom > 0
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 6
            height: 6
            radius: 3
            color: root.lit ? root.theme.color.ledOn ?? "#FF9D3A" : root.theme.color.ledOff ?? "#222222"
            border.width: root.lit ? 0 : 1
            border.color: Qt.alpha("black", 0.4)

            Rectangle {
                visible: root.lit
                anchors.centerIn: parent
                width: 14
                height: 14
                radius: 7
                color: Qt.alpha(parent.color, 0.28)
            }
        }
    }
}
