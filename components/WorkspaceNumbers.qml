import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.theme

// Classic: the workspaces' numbers in cells of one width, the active one on
// an accent pill that slides to the next. Occupied in ink, urgent in red.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    property var workspaces: []
    property bool vertical: false
    property string screenName
    readonly property int cell: 26
    readonly property int activeIndex: workspaces.findIndex(w => w.active)

    implicitWidth: vertical ? cell : cell * workspaces.length
    implicitHeight: vertical ? cell * workspaces.length : cell

    Rectangle {
        id: pill

        // Not on the first placement.
        property bool placed: false
        readonly property int at: Math.max(0, root.activeIndex) * root.cell

        visible: root.activeIndex >= 0
        x: root.vertical ? 0 : at
        y: root.vertical ? at : 0
        width: root.cell
        height: root.cell
        radius: 9
        color: root.theme.color.accent
        onVisibleChanged: if (visible) Qt.callLater(() => pill.placed = true)
        Component.onCompleted: Qt.callLater(() => pill.placed = true)

        Behavior on x {
            enabled: pill.placed && !Motion.reduced
            NumberAnimation {
                duration: Motion.ms(root.theme, "base", root.screenName)
                easing.type: Easing.OutCubic
            }
        }
        Behavior on y {
            enabled: pill.placed && !Motion.reduced
            NumberAnimation {
                duration: Motion.ms(root.theme, "base", root.screenName)
                easing.type: Easing.OutCubic
            }
        }
    }

    Repeater {
        // A count, not the list: the cells stay when a workspace changes.
        model: root.workspaces.length

        Item {
            id: slot

            required property int index
            readonly property var ws: root.workspaces[index] ?? null
            readonly property bool active: ws?.active ?? false

            x: root.vertical ? 0 : index * root.cell
            y: root.vertical ? index * root.cell : 0
            width: root.cell
            height: root.cell

            ThemedText {
                anchors.centerIn: parent
                text: slot.ws?.name ?? ""
                font.pixelSize: 14
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: slot.active ? root.theme.color.onAccent : slot.ws?.urgent ? root.theme.color.urgent : root.theme.color.ink
            }

            MouseArea {
                anchors.centerIn: parent
                width: root.vertical ? Math.max(parent.width, root.theme.hit) : parent.width
                height: root.vertical ? parent.height : Math.max(parent.height, root.theme.hit)
                cursorShape: Qt.PointingHandCursor
                onClicked: if (slot.ws) Hyprland.dispatch(`hl.dsp.focus({ workspace = ${slot.ws.id} })`)
                onWheel: wheel => Hyprland.dispatch(`hl.dsp.focus({ workspace = "${wheel.angleDelta.y > 0 ? "m-1" : "m+1"}" })`)
            }
        }
    }
}
