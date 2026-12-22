import QtQuick
import Quickshell
import qs.components
import qs.components.dashboard
import qs.i18n
import qs.theme

// The volume / mic / brightness popup's content, in the theme's language:
// its module frame, its gauge (pill, comet, VFD cells, LEDs, dots) and the
// value in its display. The value's room is that of "100": nothing moves.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    readonly property string look: theme.style.module ?? "classic"
    readonly property bool hardware: look === "facade" || look === "modulaire"
    // Text on the frame (Façade's ink is its phosphor).
    readonly property color plain: look === "facade" ? theme.color.cardInk ?? theme.color.ink : theme.color.ink
    readonly property color dim: look === "facade" ? theme.color.cardSoft ?? theme.color.soft : theme.color.soft

    property string kind
    property real value: 0
    property bool muted: false
    property string label

    function figure(n: int): string {
        return hardware ? String(n) : I18n.percent(n / 100);
    }

    implicitWidth: 380
    implicitHeight: hardware ? 92 : 80

    ModulePanel {
        anchors.fill: parent
    }

    Icon {
        id: icon
        x: 22
        anchors.verticalCenter: parent.verticalCenter
        name: root.kind === "brightness" ? "light_mode" : root.kind === "mic" ? (root.muted ? "mic_off" : "mic") : root.muted ? "volume_off" : "volume_up"
        size: 26
        color: root.muted ? root.dim : root.plain
    }

    Column {
        anchors.left: icon.right
        anchors.leftMargin: 16
        anchors.right: readout.left
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.hardware ? 6 : 10

        ThemedText {
            width: parent.width
            elide: Text.ElideRight
            text: root.muted ? `${I18n.tr(`osd.${root.kind}`)} · ${I18n.tr("common.muted")}` : root.label || (root.kind ? I18n.tr(`osd.${root.kind}`) : "")
            font.pixelSize: root.theme.font.sizeS + 1
            color: root.dim
        }

        Display {
            width: parent.width
            height: gauge.height + inset * 2
            screen: root.look === "facade"

            Gauge {
                id: gauge
                width: parent.width
                height: root.look === "classic" ? 8 : root.look === "modulaire" ? 12 : implicitHeight
                value: root.value
                instant: true
                oneInk: true
                color: root.muted ? root.theme.color.soft : root.value > 1 ? root.theme.color.urgent : root.theme.color.vivid ?? root.theme.color.accent
            }
        }
    }

    Item {
        id: readout
        anchors.right: parent.right
        anchors.rightMargin: 22
        anchors.verticalCenter: parent.verticalCenter
        width: widest.implicitWidth
        height: widest.implicitHeight

        Figure {
            id: widest
            visible: false
            text: root.figure(100)
            inDisplay: true
            pixelSize: root.look === "facade" ? 26 : root.look === "modulaire" ? 36 : 28
        }

        Figure {
            // A window of one size; else against the right edge.
            x: root.hardware ? 0 : parent.width - width
            width: root.hardware ? parent.width : implicitWidth
            text: root.muted ? "--" : root.figure(Math.round(root.value * 100))
            inDisplay: true
            pixelSize: widest.pixelSize
            color: root.muted ? root.theme.color.soft : root.value > 1 ? root.theme.color.urgent : root.theme.color.nixie ?? root.theme.color.ink
        }
    }
}
