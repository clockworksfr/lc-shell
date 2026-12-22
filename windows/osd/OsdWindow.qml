import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.theme

// Volume / mic / brightness popup. Config (layout.json, module "osd"):
//   position: "bottom" | "top", margin: distance from the edge in px
PanelWindow {
    id: win

    property var theme: Themes.fallback

    property var config: ({})
    // Extra distance when the bar sits on the same edge.
    property int edgeOffset: 0

    readonly property bool atTop: config.position === "top"

    // Only one edge anchored: layer shell centers the window horizontally.
    anchors.top: atTop
    anchors.bottom: !atTop
    margins.top: atTop ? (config.margin ?? 80) + edgeOffset : 0
    margins.bottom: atTop ? 0 : (config.margin ?? 80) + edgeOffset

    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight
    color: "transparent"

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lc-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    // Click-through: an empty input region.
    mask: Region {}

    Rectangle {
        id: osdBody

        // Entrance: from its screen edge, with a fade.
        width: parent.width
        height: parent.height
        opacity: 0
        y: win.atTop ? -Motion.travel(16) : Motion.travel(16)
        Component.onCompleted: osdEnter.start()

        ParallelAnimation {
            id: osdEnter
            NumberAnimation {
                target: osdBody
                property: "opacity"
                to: 1
                duration: Motion.ms(win.theme, "fast", win.screen?.name ?? "")
            }
            NumberAnimation {
                target: osdBody
                property: "y"
                to: 0
                duration: Motion.ms(win.theme, "base", win.screen?.name ?? "")
                easing.type: Motion.easing(win.theme)
                easing.overshoot: Motion.overshoot(win.theme)
            }
        }

        color: "transparent"

        OsdContent {
            id: content

            anchors.fill: parent
            kind: Osd.kind
            value: Osd.value
            muted: Osd.muted
            label: Osd.label
        }
    }
}
