import QtQuick
import Quickshell
import qs.theme

// On/off switch with a label. Like Slider, it doesn't change `checked`
// itself: handle `toggled()` and let the source flow back. In each theme's
// language: classic a pill, constellation a small sky with its planet,
// facade a sliding metal key uncovering an amber lamp, modulaire a lever
// beside its LED, matrix an outlined pill with a trail of dots.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    readonly property string look: theme.style.module ?? "classic"

    property string text
    property bool checked: false
    // Greyed out and inert when false (`enabled` is Item's own).
    property bool available: true

    signal toggled

    width: parent?.width ?? 0
    implicitHeight: Math.max(theme.hit, label.implicitHeight)
    opacity: available ? 1 : 0.5

    activeFocusOnTab: available
    Keys.onSpacePressed: event => {
        if (!event.isAutoRepeat)
            toggled();
    }
    Keys.onReturnPressed: toggled()
    Accessible.role: Accessible.CheckBox
    Accessible.name: text || (parent?.parent?.label ?? "")
    Accessible.checkable: true
    Accessible.checked: checked
    Accessible.onToggleAction: if (available) toggled()

    ThemedText {
        id: label
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
    }

    // Modulaire: the LED.
    Rectangle {
        visible: root.look === "modulaire"
        anchors.right: track.left
        anchors.rightMargin: 7
        anchors.verticalCenter: parent.verticalCenter
        width: 7
        height: 7
        radius: 3.5
        color: root.checked ? root.theme.color.ledOk ?? root.theme.color.ok : "#3B2A24"
        border.width: 1
        border.color: Qt.alpha("black", 0.5)

        Rectangle {
            visible: root.checked
            anchors.centerIn: parent
            width: 15
            height: 15
            radius: 7.5
            color: Qt.alpha(parent.color, 0.25)
        }
    }

    Rectangle {
        id: track

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: root.look === "facade" ? 44 : 40
        height: 22
        radius: root.look === "facade" ? 3 : root.theme.radius.full
        color: root.look === "matrix" ? (root.checked ? root.theme.color.accent : "transparent")
            : root.look === "facade" ? "#0B0C0D"
            : root.look === "modulaire" ? "#111111"
            : root.checked ? root.theme.color.accent : root.theme.color.surface3
        border.width: root.look === "matrix" ? (root.checked ? 0 : 1) : root.look === "facade" || root.look === "modulaire" ? 1 : 0
        border.color: root.look === "matrix" ? Qt.alpha(root.theme.color.ink, 0.45) : Qt.alpha("black", 0.6)
        gradient: root.look === "constellation" && root.checked ? sky : null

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

        // Facade: the lamp the key uncovers.
        Rectangle {
            visible: root.look === "facade"
            x: 5
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 8
            radius: 1
            color: root.checked ? root.theme.color.ledOn ?? "#FF9D3A" : "transparent"
        }

        // Matrix: dots on the free side. Constellation: two stars.
        Repeater {
            model: root.look === "matrix" ? 3 : root.look === "constellation" && !root.checked ? 2 : 0

            Rectangle {
                required property int index
                readonly property bool star: root.look === "constellation"
                width: 2
                height: 2
                radius: 1
                x: star ? 24 + index * 7 : (root.checked ? 6 : 22) + index * 5
                y: star ? 6 + index * 7 : 10
                color: star ? root.theme.color.star : root.checked ? root.theme.color.onAccent : Qt.alpha(root.theme.color.ink, 0.5)
            }
        }

        Rectangle {
            id: knob

            readonly property bool metal: root.look === "facade" || root.look === "modulaire"

            x: root.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: root.look === "facade" ? 20 : 16
            height: 16
            radius: root.look === "facade" ? 2 : 8
            color: root.look === "constellation" ? (root.checked ? "white" : root.theme.color.soft) : root.checked ? root.theme.color.onAccent : root.theme.color.soft
            gradient: metal ? steel : null

            Gradient {
                id: steel
                GradientStop {
                    position: 0
                    color: root.look === "facade" ? root.theme.color.keyTop ?? "#5A5E61" : "#DDDDDD"
                }
                GradientStop {
                    position: 1
                    color: root.look === "facade" ? root.theme.color.keyBottom ?? "#3A3E41" : "#888888"
                }
            }

            // Facade: the key's grip.
            Repeater {
                model: root.look === "facade" ? 3 : 0

                Rectangle {
                    required property int index
                    x: 6 + index * 3.5
                    y: 4
                    width: 1
                    height: 8
                    color: Qt.alpha("black", 0.45)
                }
            }

            Behavior on x {
                NumberAnimation {
                    duration: Motion.reduced ? 0 : Motion.ms(root.theme, "fast", "")
                    easing.type: Easing.OutCubic
                }
            }
        }

        FocusRing {
            control: root
            radius: track.radius
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.available
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
