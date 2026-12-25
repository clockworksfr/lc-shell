import QtQuick
import qs.widgets
import qs.components
import qs.services
import qs.theme

// One zone of the bar (left/start, center, right/end): a row (horizontal
// bar) or column (vertical bar) of groups; each group is an island in
// "islands" style. Entries: a list of blocks (one group) or a list of
// lists (several groups). In edit mode the zone is outlined and ends with a
// "+" target that opens a new group.
Item {
    id: zone

    // The Bar window this zone belongs to.
    required property var host
    // "left" | "center" | "right"
    required property string name
    property var entries: []

    readonly property var look: host.look
    readonly property var theme: host.theme
    readonly property bool islands: host.islands
    readonly property bool vertical: host.vertical
    readonly property bool editing: BarEditor.editing
    readonly property var groups: BarEditor.groups(entries)
    readonly property bool empty: groups.every(g => g.length === 0)
    // Gap between islands (or between groups of a full bar).
    // In a frame, room for both notches' ends and some wallpaper.
    readonly property int groupGap: islands ? (host.framed ? 2 * (host.flare + host.notchRadius) + 24 : look.margin || theme.space.s) : look.spacing * 2
    readonly property real endRadius: host.framed ? host.notchRadius : look.radius
    // Notches of the frame under this zone's islands (see Bar.notches). At
    // the bar's ends, they reach the screen's edge.
    readonly property var notches: {
        const out = [];
        if (!islands || !host.framed || !visible)
            return out;
        const at = host.frameShift + (vertical ? y : x);
        for (let i = 0; i < islandsList.count; i++) {
            const g = islandsList.itemAt(i);
            if (!g?.visible)
                continue;
            const start = at + (vertical ? row.y + g.y : row.x + g.x);
            out.push({ start: start - host.flare - g.growStart, end: start + g.length + host.flare + g.growEnd });
        }
        if (out.length && host.frameLength === 0) {
            if (name === "left")
                out[0].start = 0;
            if (name === "right")
                out[out.length - 1].end = host.edgeLength;
        }
        return out;
    }
    // Modulaire: each group on an aluminium plate: 74 %
    // of the bar thick, 19 px padding at its ends, radius 6 (4 if the bar
    // is rounded).
    readonly property bool plates: !!look.plates
    readonly property real plateInset: plates ? (theme.style.module === "facade" ? 15 : 19) : 0
    readonly property real plateRadius: Math.min(look.radius > 0 ? look.radius : 6, host.thickness * 0.37)
    readonly property Item plus: plusTarget

    visible: !empty || editing
    width: vertical ? host.thickness : row.implicitWidth
    height: vertical ? row.implicitHeight : host.thickness

    // Edit mode: tinted, outlined zone.
    Rectangle {
        anchors.fill: parent
        anchors.margins: zone.vertical ? 2 : 0
        visible: zone.editing
        radius: zone.theme.radius.control
        color: Qt.alpha(zone.theme.color.accent, 0.07)
        border.width: 1
        border.color: Qt.alpha(zone.theme.color.accent, 0.55)
    }

    Grid {
        id: row

        anchors.centerIn: parent
        // One row (or column) of the shown items only: a fixed column count
        // kept room for the hidden edit "+" and empty groups (a gap at
        // the zone's end).
        rows: zone.vertical ? -1 : 1
        columns: zone.vertical ? 1 : -1
        spacing: zone.groupGap
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Repeater {
            id: islandsList
            model: zone.groups

            Item {
                id: group

                required property var modelData
                required property int index
                readonly property bool hasBlocks: blocks.implicitWidth > 0 && blocks.implicitHeight > 0

                visible: hasBlocks
                implicitWidth: zone.vertical ? zone.host.thickness : blocks.implicitWidth + (zone.islands ? zone.look.padding * 2 : 0) + zone.plateInset * 2
                implicitHeight: zone.vertical ? blocks.implicitHeight + (zone.islands ? zone.look.padding * 2 : 0) + zone.plateInset * 2 : zone.host.thickness

                // Under an open drawer coming out of this island, its
                // background grows (not its content) so the drawer and its
                // fillets hang from a straight edge: one shape.
                readonly property var span: zone.host.drawerSpan
                readonly property bool carries: !!span && span.slot?.zoneName === zone.name && span.slot?.groupIndex === group.index
                // mapToItem isn't reactive: reading span and the positions makes
                // it recompute when a drawer opens or the layout moves.
                readonly property real startOnBar: {
                    void [span, group.x, group.y, zone.x, zone.y, zone.width, zone.height];
                    const p = group.mapToItem(zone.host.contentItem, 0, 0);
                    return zone.vertical ? p.y : p.x;
                }
                readonly property real length: zone.vertical ? group.height : group.width
                property real growStart: carries && !span.squareLow ? Math.max(0, startOnBar - zone.host.flare - (span.start - zone.endRadius)) : 0
                property real growEnd: carries && !span.squareHigh ? Math.max(0, (span.end + zone.endRadius) - (startOnBar + length + zone.host.flare)) : 0
                // Corners on the drawer's side turn square where the drawer
                // continues the island's end (case B).
                readonly property bool squareLow: carries && !!span.squareLow
                readonly property bool squareHigh: carries && !!span.squareHigh
                readonly property string edge: zone.host.edge

                Behavior on growStart {
                    NumberAnimation {
                        duration: Motion.reduced ? 0 : zone.theme.motion.duration
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on growEnd {
                    NumberAnimation {
                        duration: Motion.reduced ? 0 : zone.theme.motion.duration
                        easing.type: Easing.OutCubic
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: zone.vertical ? 0 : -group.growStart - zone.host.flare
                    anchors.rightMargin: zone.vertical ? 0 : -group.growEnd - zone.host.flare
                    anchors.topMargin: zone.vertical ? -group.growStart - zone.host.flare : 0
                    anchors.bottomMargin: zone.vertical ? -group.growEnd - zone.host.flare : 0
                    // In a frame, FrameWindow draws the notch; only a case
                    // with its own metal goes on top of it.
                    readonly property bool framed: zone.host.framed
                    visible: zone.islands && (!framed || !!zone.theme.color.caseTop || !!zone.look.rails)
                    radius: zone.endRadius
                    topLeftRadius: (framed && (group.edge === "top" || group.edge === "left")) || (group.edge === "bottom" && group.squareLow) || (group.edge === "right" && group.squareLow) ? 0 : radius
                    topRightRadius: (framed && (group.edge === "top" || group.edge === "right")) || (group.edge === "bottom" && group.squareHigh) || (group.edge === "left" && group.squareLow) ? 0 : radius
                    bottomLeftRadius: (framed && (group.edge === "bottom" || group.edge === "left")) || (group.edge === "top" && group.squareLow) || (group.edge === "right" && group.squareHigh) ? 0 : radius
                    bottomRightRadius: (framed && (group.edge === "bottom" || group.edge === "right")) || (group.edge === "top" && group.squareHigh) || (group.edge === "left" && group.squareHigh) ? 0 : radius
                    color: Qt.alpha(zone.look.caseColor || zone.theme.color.surface, zone.look.opacity)
                    // Façade: each island its own metal case.
                    gradient: zone.theme.color.caseTop ? islandCase : null
                    border.width: framed ? 0 : zone.look.border
                    border.color: zone.theme.color.caseEdge ?? (zone.look.caseColor ? "black" : zone.theme.color.line)

                    Gradient {
                        id: islandCase
                        orientation: zone.vertical ? Gradient.Horizontal : Gradient.Vertical
                        GradientStop {
                            position: 0
                            color: zone.theme.color.caseTop ?? "transparent"
                        }
                        GradientStop {
                            position: 0.55
                            color: zone.theme.color.caseMid ?? "transparent"
                        }
                        GradientStop {
                            position: 1
                            color: zone.theme.color.caseBottom ?? "transparent"
                        }
                    }
                    clip: !!zone.look.rails && radius > 0

                    Glass {
                        visible: theme.style.glass === true && !parent.framed
                    }

                    BarRails {
                        visible: !!zone.look.rails
                        anchors.fill: parent
                        vertical: zone.vertical
                        radius: parent.radius
                    }
                }

                // Modulaire: the group's aluminium plate.
                Rectangle {
                    visible: zone.plates
                    anchors.centerIn: parent
                    width: zone.vertical ? zone.host.thickness * 0.74 : blocks.implicitWidth + zone.plateInset * 2
                    height: zone.vertical ? blocks.implicitHeight + zone.plateInset * 2 : zone.host.thickness * 0.74
                    radius: zone.plateRadius
                    // Modulaire: aluminium; Façade: a flat plate.
                    color: zone.theme.color.plate ?? zone.theme.color.surface
                    gradient: zone.theme.style.module === "modulaire" ? aluPlate : null

                    Gradient {
                        id: aluPlate
                        GradientStop {
                            position: 0
                            color: zone.theme.color.surface
                        }
                        GradientStop {
                            position: 1
                            color: zone.theme.color.surface2
                        }
                    }
                }

                Grid {
                    id: blocks

                    anchors.centerIn: parent
                    columns: zone.vertical ? 1 : Math.max(1, group.modelData.length)
                    // Editing: room for each widget's badges.
                    spacing: zone.look.spacing + (zone.editing ? 14 : 0)
                    horizontalItemAlignment: Grid.AlignHCenter
                    verticalItemAlignment: Grid.AlignVCenter

                    Repeater {
                        model: group.modelData

                        WidgetSlot {
                            required property var modelData
                            required property int index
                            entry: modelData
                            screen: zone.host.screen
                            vertical: zone.vertical
                            host: zone.host
                            zoneName: zone.name
                            groupIndex: group.index
                            widgetIndex: index
                            // Room a block may use across the bar.
                            crossSize: zone.host.thickness - zone.theme.space.s * 2
                        }
                    }
                }
            }
        }

        // Edit mode: drop here to start a new group (island).
        Rectangle {
            id: plusTarget

            visible: zone.editing
            implicitWidth: 28
            implicitHeight: 28
            radius: zone.theme.radius.full
            color: zone.host.dropTarget?.zone === zone.name && zone.host.dropTarget?.group === -1 ? zone.theme.color.accent : Qt.alpha(zone.theme.color.accent, 0.15)

            ThemedText {
                anchors.centerIn: parent
                text: "+"
                color: zone.host.dropTarget?.zone === zone.name && zone.host.dropTarget?.group === -1 ? zone.theme.color.onAccent : zone.theme.color.accent
                font.weight: Font.DemiBold
            }
        }
    }
}
