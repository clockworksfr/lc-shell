import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.theme

// Keyboard focus around a control (pointers never give it: controls don't
// take the focus on a click). In each theme's language: classic a line,
// constellation a line and its halo, facade and modulaire a lamp-colored
// line, matrix a ring of dots.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    readonly property string look: theme.style.module ?? "classic"

    // The control, and the corners of its shape.
    property Item control: parent
    property real radius: theme.radius.control
    property real gap: 3
    readonly property color line: look === "facade" ? theme.color.ledOn ?? theme.color.accent : theme.color.vivid ?? theme.color.accent
    readonly property real corner: Math.min(radius + gap, height / 2)

    visible: control?.activeFocus ?? false
    anchors.fill: parent
    anchors.margins: -gap

    Rectangle {
        visible: root.look === "constellation"
        anchors.fill: parent
        anchors.margins: -3
        radius: root.corner + 3
        color: "transparent"
        border.width: 3
        border.color: Qt.alpha(root.line, 0.25)
    }

    Rectangle {
        visible: root.look !== "matrix"
        anchors.fill: parent
        radius: root.corner
        color: "transparent"
        border.width: 2
        border.color: root.line
    }

    Loader {
        active: root.visible && root.look === "matrix"
        anchors.fill: parent

        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.line
                strokeWidth: 2
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                strokeStyle: ShapePath.DashLine
                dashPattern: [0.05, 2.2]

                PathRectangle {
                    x: 0
                    y: 0
                    width: root.width
                    height: root.height
                    radius: root.corner
                }
            }
        }
    }
}
