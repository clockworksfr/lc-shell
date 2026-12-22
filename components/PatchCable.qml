import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.theme

// Modulaire's sound card: a patch cable from the mix to the output in use,
// two jacks and their silk icons. Muted: the plug hangs, out of its jack.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    property string from: "music_note"
    property string to: "speaker"
    property bool plugged: true
    property color color: "#E8742A"

    readonly property real jackY: 20
    readonly property point start: Qt.point(20, jackY)
    property real endX: plugged ? width - 20 : width * 0.62
    property real endY: plugged ? jackY : height - 14

    Behavior on endX {
        enabled: !Motion.reduced
        NumberAnimation {
            duration: Motion.ms(root.theme, "slow", "")
            easing.type: Easing.OutCubic
        }
    }
    Behavior on endY {
        enabled: !Motion.reduced
        NumberAnimation {
            duration: Motion.ms(root.theme, "slow", "")
            easing.type: Easing.OutCubic
        }
    }

    implicitHeight: 92

    Repeater {
        model: [{ x: 20, icon: root.from }, { x: root.width - 20, icon: root.to }]

        Item {
            id: jack
            required property var modelData
            x: modelData.x
            y: root.jackY

            // Nut, hole.
            Rectangle {
                anchors.centerIn: parent
                width: 26
                height: 26
                radius: 13
                color: "#8A8F92"
                border.width: 1
                border.color: "#60000000"
            }
            Rectangle {
                anchors.centerIn: parent
                width: 14
                height: 14
                radius: 7
                color: "#0B0B0C"
            }
            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 48
                name: jack.modelData.icon
                size: 20
                color: root.theme.color.ink
            }
        }
    }

    // The cable: a shadow, the sheath, a light along it.
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        component Strand: ShapePath {
            property real dy: 0
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            startX: root.start.x
            startY: root.start.y + dy
            PathCubic {
                control1X: root.start.x + root.width * 0.12
                control1Y: root.height * 0.98
                control2X: root.endX - root.width * 0.12
                control2Y: root.height * (root.plugged ? 0.98 : 0.8)
                x: root.endX
                y: root.endY
            }
        }

        Strand {
            dy: 3
            strokeWidth: 6
            strokeColor: "#50000000"
        }
        Strand {
            strokeWidth: 6
            strokeColor: root.color
        }
        Strand {
            dy: -1
            strokeWidth: 1.5
            strokeColor: "#50FFFFFF"
        }
    }

    // Plugs.
    Repeater {
        model: [{ x: root.start.x, y: root.start.y }, { x: root.endX, y: root.endY }]

        Rectangle {
            required property var modelData
            x: modelData.x - 8
            y: modelData.y - 8
            width: 16
            height: 16
            radius: 8
            color: "#1B1C1E"
            border.width: 2
            border.color: root.color
        }
    }
}
