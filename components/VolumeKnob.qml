import QtQuick
import Quickshell
import qs.components.dashboard
import qs.theme

// A rotary knob: Façade's amplifier (brushed metal, a notch, a ring of
// cells), Modulaire's potentiometer (black cap, cream index, a ring of
// LEDs). Turn it (press and drag around it), wheel, arrow keys; middle
// click mutes. As Slider, it never writes `value`: handle `moved(value)`.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    property real value: 0
    property real to: 1
    property bool muted: false
    property real wheelStep: 0.05

    signal moved(real value)
    signal pressedCenter

    readonly property real ratio: Math.max(0, Math.min(1, value / to))
    // 270 degrees, the gap at the bottom.
    readonly property real turn: -135 + 270 * ratio
    readonly property bool mod: theme.style.module === "modulaire"
    readonly property int cells: mod ? 21 : 28

    implicitWidth: 112
    implicitHeight: 112

    function step(by: real): void {
        moved(Math.max(0, Math.min(to, value + by)));
    }

    activeFocusOnTab: true
    Keys.onLeftPressed: step(-wheelStep)
    Keys.onDownPressed: step(-wheelStep)
    Keys.onRightPressed: step(wheelStep)
    Keys.onUpPressed: step(wheelStep)
    Accessible.role: Accessible.Dial
    Accessible.onIncreaseAction: step(wheelStep)
    Accessible.onDecreaseAction: step(-wheelStep)

    Repeater {
        model: root.cells

        Item {
            required property int index
            readonly property bool on: !root.muted && root.ratio > 0 && index / (root.cells - 1) <= root.ratio + 0.001
            anchors.centerIn: parent
            height: root.height
            width: 4
            rotation: -135 + 270 * index / (root.cells - 1)

            Rectangle {
                width: root.mod ? 5 : 4
                height: root.mod ? 5 : 9
                radius: root.mod ? 2.5 : 1
                antialiasing: true
                color: root.mod ? (parent.on ? "#E8742A" : root.theme.color.ledOff ?? "#3A2C22") : parent.on ? root.theme.color.ink : Qt.alpha(root.theme.color.ink, 0.16)
            }
        }
    }

    Ring {
        visible: root.mod
        anchors.centerIn: parent
        width: root.width - 26
        height: width
        value: root.ratio
        opacity: root.muted ? 0.6 : 1
    }

    // The skirt and the cap.
    Rectangle {
        visible: !root.mod
        anchors.centerIn: parent
        width: root.width - 30
        height: width
        radius: width / 2
        color: root.theme.color.keyEdge ?? "black"

        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: width / 2
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: root.theme.color.keyTop ?? "#5A5E61"
                }
                GradientStop {
                    position: 1
                    color: root.theme.color.keyBottom ?? "#3A3E41"
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 9
            radius: width / 2
            border.width: 1
            border.color: root.theme.color.keyHighlight ?? "transparent"
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: root.theme.color.keyBottom ?? "#3A3E41"
                }
                GradientStop {
                    position: 1
                    color: root.theme.color.keyTop ?? "#5A5E61"
                }
            }
        }

        // The notch.
        Item {
            anchors.fill: parent
            rotation: root.turn

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 7
                width: 4
                height: parent.height * 0.24
                radius: 2
                antialiasing: true
                color: root.muted ? root.theme.color.ledOff ?? "#222222" : root.theme.color.ledOn ?? root.theme.color.accent
            }
        }
    }

    FocusRing {
        control: root
        gap: 3
        radius: root.width / 2
    }

    MouseArea {
        id: area

        property real last: 0
        property real held: 0

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        function angleAt(x: real, y: real): real {
            return Math.atan2(y - height / 2, x - width / 2) * 180 / Math.PI;
        }

        onPressed: mouse => {
            last = angleAt(mouse.x, mouse.y);
            held = root.value;
        }
        // By how much the hand turned: the notch never jumps to it.
        onPositionChanged: mouse => {
            if (!(mouse.buttons & Qt.LeftButton))
                return;
            const now = angleAt(mouse.x, mouse.y);
            const delta = ((now - last + 540) % 360) - 180;
            last = now;
            held = Math.max(0, Math.min(root.to, held + delta / 270 * root.to));
            root.moved(held);
        }
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                root.pressedCenter();
        }
        onWheel: wheel => root.step(wheel.angleDelta.y > 0 ? root.wheelStep : -root.wheelStep)
    }
}
