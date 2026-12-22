import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.i18n
import qs.theme

// Workspaces of the screen the block is on (special workspaces excluded).
// Click to focus, wheel to move to the previous/next one.
// Look follows theme.style.workspaces: "labels" | "dots" (the active dot
// is a pill, lying on a horizontal bar, standing on a vertical one).
// Matrix: that pill slides from a workspace to the next.
Grid {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback

    property ShellScreen screen
    property var options: ({})
    property bool vertical: false
    property int crossSize: 0

    readonly property var workspaces: Hyprland.workspaces.values
        .filter(ws => ws.id > 0 && ws.monitor?.name === root.screen?.name)
        .sort((a, b) => a.id - b.id)

    // "stars" (Constellation): drawn stars joined in a figure.
    readonly property bool stars: theme.style.workspaces === "stars"
    // "numbers" (Classic): the numbers, the active one on a sliding pill.
    readonly property bool numbers: theme.style.workspaces === "numbers"
    readonly property bool dots: theme.style.workspaces === "dots" || theme.style.workspaces === "numbered" || stars
    // "numbered" (Matrix): a dot and its number per workspace, empty ones
    // in between (and up to five) shown dim; dots only on a vertical bar.
    readonly property bool numbered: (theme.style.workspaces === "numbered" || sequencer) && !vertical
    // "sequencer" (Modulaire): a sequencer step per
    // workspace, a round LED (active orange, urgent red, occupied dim
    // amber, empty brown) and its number in Barlow Condensed.
    readonly property bool slides: numbered && !sequencer
    readonly property int activeIndex: numberedIds.findIndex(id => workspaces.find(w => w.id === id)?.active ?? false)
    readonly property Item activeItem: numberedItems.count > 0 && activeIndex >= 0 ? numberedItems.itemAt(activeIndex) : null
    readonly property bool sequencer: theme.style.workspaces === "sequencer"
    // "segments" (Façade): a silk "CANAL" label, then a
    // VFD window with one 7-segment digit per workspace (active lit,
    // occupied dim, empty unlit, urgent amber).
    readonly property bool segments: theme.style.workspaces === "segments" && !vertical
    readonly property var segmentIds: numberedIds
    readonly property var numberedIds: {
        const ids = workspaces.map(ws => ws.id);
        if (!ids.length)
            return [];
        const first = Math.min(...ids);
        const last = Math.max(Math.max(...ids), first + 4);
        return Array.from({ length: last - first + 1 }, (_, i) => first + i);
    }
    readonly property int cell: (crossSize > 0 ? crossSize : theme.bar.height - theme.space.s)

    spacing: stars ? 0 : sequencer ? 16 : numbered ? 10 : dots ? theme.space.s : theme.space.xs
    columns: vertical || numbers ? 1 : segments ? 2 : Math.max(1, numbered ? numberedIds.length : workspaces.length)
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter

    Repeater {
        id: numberedItems

        // A count, not the list: the items (and the sliding pill) stay when
        // a workspace appears or goes.
        model: root.numbered ? root.numberedIds.length : 0

        Item {
            id: numberedItem

            required property int index
            readonly property int modelData: root.numberedIds[index] ?? 0
            readonly property var ws: root.workspaces.find(w => w.id === modelData) ?? null
            readonly property bool active: ws?.active ?? false
            readonly property color ink: ws?.urgent ? root.theme.color.urgent
                : active ? root.theme.color.accent
                : ws ? root.theme.color.ink
                : root.theme.color.line
            readonly property color led: ws?.urgent ? "#FF3B30" : active ? "#E8742A" : ws ? "#7A4A2A" : "#3B2A24"

            // The pill lies in the first item (a child of the grid would take
            // a cell), over the others.
            z: index === 0 ? 1 : 0

            Rectangle {
                id: slider

                readonly property Item target: numberedItem.index === 0 && root.slides ? root.activeItem : null
                property bool placed: false

                visible: !!target
                x: target ? target.x - numberedItem.x : 0
                y: (parent.height - height) / 2
                width: 13
                height: 6
                radius: 3
                color: target?.ink ?? "transparent"
                onTargetChanged: if (target) Qt.callLater(() => slider.placed = true)

                // Its halo: a blurred copy behind it.
                Rectangle {
                    z: -1
                    anchors.fill: parent
                    visible: Qt.color(root.theme.color.glow ?? "#00000000").a > 0
                    radius: parent.radius
                    color: parent.color
                    layer.enabled: visible
                    layer.effect: MultiEffect {
                        autoPaddingEnabled: true
                        shadowEnabled: true
                        shadowColor: root.theme.color.glow ?? "transparent"
                        shadowBlur: 0.9
                        blurMax: 14
                        shadowHorizontalOffset: 0
                        shadowVerticalOffset: 0
                    }
                }

                Behavior on x {
                    enabled: slider.placed && !Motion.reduced
                    NumberAnimation {
                        duration: Motion.ms(root.theme, "slow", root.screen?.name ?? "")
                        easing.type: Easing.OutCubic
                    }
                }
            }

            implicitWidth: numberedRow.implicitWidth
            implicitHeight: numberedRow.implicitHeight

            // Halo of the active (or urgent) dot where the theme glows
            // (Matrix in dark): a blurred copy behind it, outside the row
            // (a layer inside the row looped its layout).
            Rectangle {
                z: -1
                visible: ((numberedItem.active && !root.slides) || (!!numberedItem.ws?.urgent && !numberedItem.active)) && (root.sequencer || Qt.color(root.theme.color.glow ?? "#00000000").a > 0)
                x: numberedRow.x + dotSlot.x + dot.x
                y: numberedRow.y + dotSlot.y + dot.y
                width: dot.width
                height: dot.height
                radius: dot.radius
                color: dot.color
                layer.enabled: visible
                layer.effect: MultiEffect {
                    autoPaddingEnabled: true
                    shadowEnabled: true
                    shadowColor: root.sequencer ? numberedItem.led : numberedItem.ws?.urgent ? root.theme.color.urgent : root.theme.color.glow ?? "transparent"
                    shadowBlur: 0.9
                    blurMax: 14
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                }
            }

            Row {
            id: numberedRow
            spacing: root.sequencer ? 5 : 6

            // The pill's width whether it's there or not: nothing moves.
            Item {
                id: dotSlot
                anchors.verticalCenter: parent.verticalCenter
                width: root.sequencer ? 14 : 13
                height: dot.height

            Rectangle {
                id: dot
                anchors.centerIn: parent
                visible: root.sequencer || !numberedItem.active
                width: root.sequencer ? 14 : 6
                height: root.sequencer ? 14 : 6
                radius: height / 2
                color: root.sequencer ? numberedItem.led : numberedItem.ink
                border.width: root.sequencer ? 1 : 0
                border.color: "#66000000"
            }
            }

            ThemedText {
                anchors.verticalCenter: parent.verticalCenter
                text: numberedItem.modelData
                // The same width in bold: nothing moves.
                width: root.sequencer ? implicitWidth : Math.ceil(font.pixelSize * 0.62 * String(numberedItem.modelData).length)
                color: root.sequencer ? root.theme.color.ink : numberedItem.ink
                font.family: root.sequencer ? root.theme.font.family : root.theme.font.mono
                font.pixelSize: root.sequencer ? 18 : 12
                font.weight: root.sequencer ? Font.DemiBold : numberedItem.active ? Font.Bold : Font.Normal
            }
            }

            MouseArea {
                width: parent.width + 12
                height: Math.max(parent.height, root.theme.hit)
                x: -6
                y: (parent.height - height) / 2
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${numberedItem.modelData} })`)
                onWheel: wheel => Hyprland.dispatch(`hl.dsp.focus({ workspace = "${wheel.angleDelta.y > 0 ? "m-1" : "m+1"}" })`)
            }
        }
    }

    Repeater {
        model: root.numbered || root.segments || root.stars || root.numbers ? [] : root.workspaces

        Rectangle {
            id: item

            required property HyprlandWorkspace modelData

            readonly property color dotColor: modelData.urgent ? root.theme.color.urgent
                : modelData.active ? root.theme.color.accent
                : root.theme.color.soft
            readonly property int pill: modelData.active ? 27 : 8

            implicitWidth: root.dots ? (root.vertical ? 8 : pill) : Math.max(root.cell, label.implicitWidth + root.theme.space.s * 2)
            implicitHeight: root.dots ? (root.vertical ? pill : 8) : Math.min(root.cell, 32)
            radius: root.dots ? root.theme.radius.full : root.theme.radius.control
            color: root.dots ? dotColor : modelData.active ? root.theme.color.surface2 : "transparent"

            // The active dot glows where the theme glows (Matrix in dark).
            layer.enabled: root.dots && modelData.active && Qt.color(root.theme.color.glow ?? "#00000000").a > 0
            layer.effect: MultiEffect {
                autoPaddingEnabled: true
                shadowEnabled: true
                shadowColor: root.theme.color.glow ?? "transparent"
                shadowBlur: 0.94
                blurMax: 18
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 0
            }

            Behavior on implicitWidth {
                NumberAnimation {
                    duration: Motion.reduced ? 0 : root.theme.motion.duration
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on implicitHeight {
                NumberAnimation {
                    duration: Motion.reduced ? 0 : root.theme.motion.duration
                    easing.type: Easing.OutCubic
                }
            }

            ThemedText {
                id: label
                visible: !root.dots
                anchors.centerIn: parent
                text: item.modelData.name
                color: item.modelData.urgent ? root.theme.color.urgent
                     : item.modelData.active ? root.theme.color.ink
                     : root.theme.color.soft
            }

            MouseArea {
                // Dots are small: keep a comfortable hit area.
                anchors.centerIn: parent
                width: Math.max(parent.width, root.theme.hit)
                height: Math.max(parent.height, root.theme.hit)
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${item.modelData.id} })`)
                onWheel: wheel => Hyprland.dispatch(`hl.dsp.focus({ workspace = "${wheel.angleDelta.y > 0 ? "m-1" : "m+1"}" })`)
            }
        }
    }

    WorkspaceNumbers {
        visible: root.numbers
        workspaces: root.numbers ? root.workspaces : []
        vertical: root.vertical
        screenName: root.screen?.name ?? ""
    }

    // --- Constellation: the module's figure, small ---

    HoverHandler {
        id: over
        enabled: root.stars
    }

    Repeater {
        model: root.stars ? root.workspaces.length : 0

        Item {
            id: starItem

            required property int index
            readonly property var ws: root.workspaces[index] ?? null
            readonly property bool active: ws?.active ?? false
            readonly property int windows: ws ? Hyprland.toplevels.values.filter(t => t.workspace === ws).length : 0
            readonly property color ink: ws?.urgent ? root.theme.color.urgent : active ? root.theme.color.accent : windows > 0 ? root.theme.color.ink : root.theme.color.soft
            function at(i: int): point {
                const shift = [0.2, -0.7, 0.5, -0.3, 0.8, -0.5, 0.1, -0.9, 0.4][i % 9] * 6;
                return root.vertical ? Qt.point(width / 2 + shift, height / 2) : Qt.point(width / 2, height / 2 + shift);
            }

            implicitWidth: 25
            implicitHeight: 25

            StarLink {
                readonly property point next: starItem.at(starItem.index + 1)
                visible: starItem.index < root.workspaces.length - 1 && width > 0 && !over.hovered
                from: starItem.at(starItem.index)
                to: root.vertical ? Qt.point(next.x, next.y + starItem.height) : Qt.point(next.x + starItem.width, next.y)
                gap: 8
                color: Qt.alpha(root.theme.color.accent, 0.5)
            }

            Star {
                visible: !over.hovered
                x: starItem.at(starItem.index).x - width / 2
                y: starItem.at(starItem.index).y - height / 2
                width: starItem.active ? 17 : starItem.windows > 0 ? 8 + Math.min(starItem.windows, 4) * 0.8 : 5
                height: width
                waist: starItem.active || starItem.windows > 0 ? 0.18 : 0.6
                color: starItem.ink

                Behavior on width {
                    enabled: !Motion.reduced
                    NumberAnimation {
                        duration: Motion.ms(root.theme, "base", root.screen?.name ?? "")
                        easing.type: Easing.OutCubic
                    }
                }
            }

            ThemedText {
                visible: over.hovered
                anchors.centerIn: parent
                text: starItem.ws?.name ?? ""
                font.pixelSize: 14
                font.weight: starItem.active ? Font.DemiBold : Font.Normal
                color: starItem.ink
            }

            MouseArea {
                anchors.centerIn: parent
                width: root.vertical ? Math.max(parent.width, root.theme.hit) : parent.width
                height: root.vertical ? parent.height : Math.max(parent.height, root.theme.hit)
                cursorShape: Qt.PointingHandCursor
                onClicked: if (starItem.ws) Hyprland.dispatch(`hl.dsp.focus({ workspace = ${starItem.ws.id} })`)
                onWheel: wheel => Hyprland.dispatch(`hl.dsp.focus({ workspace = "${wheel.angleDelta.y > 0 ? "m-1" : "m+1"}" })`)
            }
        }
    }

    // --- Façade: "CANAL" and the VFD digits ---

    ThemedText {
        visible: root.segments
        text: I18n.tr("bar.channel")
        font.family: root.theme.font.family
        font.weight: Font.Bold
        font.pixelSize: 12
        font.letterSpacing: 1.9
        font.capitalization: Font.AllUppercase
        color: root.theme.color.silk ?? root.theme.color.soft
        opacity: 0.8
    }

    Rectangle {
        visible: root.segments
        implicitWidth: digitRow.implicitWidth + 20
        implicitHeight: digitRow.implicitHeight + 6
        radius: 4
        color: root.theme.color.screen ?? "#030505"
        border.width: root.theme.variant === "light" ? 1 : 2
        border.color: root.theme.color.screenEdge ?? "#000000"

        Row {
            id: digitRow
            anchors.centerIn: parent
            spacing: 11

            Repeater {
                model: root.segments ? root.segmentIds : []

                Item {
                    id: digit

                    required property int modelData
                    readonly property var ws: root.workspaces.find(w => w.id === modelData) ?? null
                    readonly property bool active: ws?.active ?? false
                    implicitWidth: lit.implicitWidth
                    implicitHeight: lit.implicitHeight

                    // The unlit segments.
                    Text {
                        anchors.fill: lit
                        text: String(digit.modelData).replace(/[0-9]/g, "8")
                        font: lit.font
                        color: root.theme.color.ghost ?? "transparent"
                    }

                    Text {
                        id: lit
                        text: digit.modelData
                        font.family: root.theme.font.display
                        font.weight: Font.Bold
                        font.italic: !!root.theme.font.displayItalic
                        font.pixelSize: 20
                        color: digit.ws?.urgent ? (root.theme.color.warn ?? root.theme.color.urgent)
                            : digit.active ? root.theme.color.ink
                            : digit.ws ? Qt.alpha(root.theme.color.ink, 0.42)
                            : "transparent"

                        layer.enabled: (digit.active || !!digit.ws?.urgent) && Qt.color(root.theme.color.glow ?? "#00000000").a > 0
                        layer.effect: MultiEffect {
                            autoPaddingEnabled: true
                            shadowEnabled: true
                            shadowColor: digit.ws?.urgent ? (root.theme.color.warn ?? "transparent") : (root.theme.color.glow ?? "transparent")
                            shadowBlur: 0.5
                            blurMax: 10
                            shadowHorizontalOffset: 0
                            shadowVerticalOffset: 0
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -5
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${digit.modelData} })`)
                        onWheel: wheel => Hyprland.dispatch(`hl.dsp.focus({ workspace = "${wheel.angleDelta.y > 0 ? "m-1" : "m+1"}" })`)
                    }
                }
            }
        }
    }
}
