import QtQuick
import QtQuick.Shapes

// A four-pointed star (Constellation), drawn: the shape never depends on a
// font. `halo` puts a soft disc behind it.
Item {
    id: root

    property color color: "white"
    property bool halo: false
    // Waist: 0 needle-thin, 1 a diamond.
    property real waist: 0.18
    readonly property real r: width / 2
    readonly property real k: r * waist

    implicitWidth: 16
    implicitHeight: width

    Rectangle {
        visible: root.halo
        anchors.centerIn: parent
        width: parent.width * 1.5
        height: width
        radius: width / 2
        color: Qt.alpha(root.color, 0.18)
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.color
            strokeColor: "transparent"
            startX: root.r
            startY: 0
            PathQuad { x: root.r * 2; y: root.r; controlX: root.r + root.k; controlY: root.r - root.k }
            PathQuad { x: root.r; y: root.r * 2; controlX: root.r + root.k; controlY: root.r + root.k }
            PathQuad { x: 0; y: root.r; controlX: root.r - root.k; controlY: root.r + root.k }
            PathQuad { x: root.r; y: 0; controlX: root.r - root.k; controlY: root.r - root.k }
        }
    }
}
