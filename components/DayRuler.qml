import QtQuick
import Quickshell
import qs.theme

// Classic: the day as a graduated ruler, a tick per half hour (taller on
// the hours, taller still every six), the past in ink, the rest faint, and
// the present moment in the accent. Figures (0 6 12 18 24) under it.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    property date now
    property real figureSize: 11
    property bool figures: width >= 160
    // Half hours need 4 px each; else a tick per hour.
    readonly property int count: width >= 200 ? 48 : 24
    readonly property real part: (now.getHours() + now.getMinutes() / 60) / 24

    implicitHeight: 14 + (figures ? figureSize * 1.7 : 0)

    Repeater {
        model: root.count + 1

        Rectangle {
            required property int index
            readonly property int perHour: root.count / 24
            readonly property bool major: index % (6 * perHour) === 0
            x: Math.round(index / root.count * (root.width - width))
            y: 14 - height
            width: 1
            height: major ? 12 : index % perHour === 0 ? 8 : 5
            color: index / root.count <= root.part ? root.theme.color.soft : Qt.alpha(root.theme.color.soft, 0.4)
        }
    }

    Rectangle {
        x: Math.round(root.part * (root.width - width))
        width: 3
        height: 14
        radius: 1.5
        color: root.theme.color.accent
    }

    Repeater {
        model: root.figures ? [0, 6, 12, 18, 24] : []

        ThemedText {
            required property int modelData
            // The ends stay inside the ruler.
            x: Math.max(0, Math.min(root.width - width, modelData / 24 * root.width - width / 2))
            y: 14 + root.figureSize * 0.3
            text: modelData
            font.pixelSize: root.figureSize
            font.features: ({ "tnum": 1 })
            color: root.theme.color.soft
        }
    }
}
