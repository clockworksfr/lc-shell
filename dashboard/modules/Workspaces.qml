import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.components
import qs.components.dashboard
import qs.i18n
import qs.theme

// Workspaces of this screen: those Hyprland puts
// on it by its rules, plus any other open there, and empty ones (dimmed)
// up to 6 to keep the bearings. Tap: go there. In each theme's language:
//   classic        tiles; the active one filled; a dot per window
//   constellation  connected stars (active large with a halo, busy by windows, empty a point)
//   facade         7-segment figures in display cells (unlit / busy / lit)
//   modulaire      hardware keys with a LED (busy green, active orange)
//   matrix         outlined pills with a LED (active: a glowing bar)
// tiny: the active one alone. Big cells: cards (3 × 2), each with its
// number, its window count and a map of its windows in the screen's
// proportions with their app icons (never their titles); poster: the
// apps' names under it.
ModuleBase {
    id: root

    readonly property string look: theme.style.module ?? "classic"
    readonly property var monitor: Hyprland.monitorFor(screen)
    property var ruled: []
    readonly property var open: Hyprland.workspaces.values.filter(ws => ws.id > 0 && ws.monitor?.name === screen?.name)
    // { id, name, ws (HyprlandWorkspace or null) }, by id.
    readonly property var slots: {
        const ids = new Set([...ruled, ...open.map(w => w.id)]);
        // At least 6, continuing after the last one (empty, for bearings).
        const taken = new Set(Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name !== screen?.name).map(w => w.id));
        let next = ids.size ? Math.max(...ids) + 1 : 1;
        while (ids.size < 6 && next < 100) {
            if (!taken.has(next))
                ids.add(next);
            next++;
        }
        return [...ids].sort((a, b) => a - b).map(id => {
            const ws = open.find(w => w.id === id) ?? null;
            return { id: id, name: ws?.name ?? `${id}`, ws: ws };
        });
    }
    readonly property int count: Math.max(1, slots.length)
    readonly property int columns: shape === "narrow" ? 1 : shape === "wide" || shape === "strip" ? count : shape === "tiny" ? 1 : Math.min(count, ratio < 0.8 ? 2 : 3)
    readonly property var activeSlot: slots.find(s => s.ws?.active) ?? slots[0] ?? null

    function windowsOn(id: int): int {
        return Hyprland.toplevels.values.filter(t => t.workspace?.id === id).length;
    }

    // The workspaces Hyprland's rules put on this monitor.
    Process {
        running: !!root.monitor
        command: ["hyprctl", "workspacerules", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const desc = root.monitor?.lastIpcObject?.description ?? "";
                    const name = root.screen?.name ?? "";
                    root.ruled = JSON.parse(text).filter(r => r.monitor === name || (desc && r.monitor === `desc:${desc}`)).map(r => parseInt(r.workspaceString)).filter(n => n > 0);
                } catch (e) {
                    root.ruled = [];
                }
            }
        }
    }

    // Constellation: how high each star sits, -1..1, the same figure always.
    function figureShift(index: int): real {
        return [0.2, -0.7, 0.5, -0.3, 0.8, -0.5, 0.1, -0.9, 0.4][index % 9];
    }

    Grid {
        id: grid

        visible: !root.large
        readonly property int rows: Math.ceil((root.shape === "tiny" ? 1 : root.count) / columns)

        anchors.fill: parent
        columns: root.columns
        spacing: root.gap / 1.5

        Repeater {
            model: root.shape === "tiny" ? (root.activeSlot ? [root.activeSlot] : []) : root.slots

            Item {
                id: cell

                required property var modelData
                required property int index
                readonly property bool active: !!modelData.ws?.active
                readonly property bool urgent: !!modelData.ws?.urgent
                readonly property int windows: root.windowsOn(modelData.id)
                readonly property bool busy: windows > 0
                // Façade: DSEG7 is 0.82 em wide; the digits fill their window.
                readonly property real figureSize: root.look === "facade" ? Math.min(height * 0.56, width * 0.72 / (0.82 * Math.max(...root.slots.map(s => String(s.name).length))), root.heroMax) : Math.min(height * 0.42, width * 0.42) * root.hk

                width: (grid.width - grid.spacing * (grid.columns - 1)) / grid.columns
                height: (grid.height - grid.spacing * (grid.rows - 1)) / grid.rows

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${cell.modelData.id} })`)
                }

                // classic: a tile.
                Rectangle {
                    visible: root.look === "classic"
                    anchors.fill: parent
                    radius: root.theme.radius.tile
                    color: cell.active ? root.theme.color.accent : cell.busy ? root.theme.color.surface2 : "transparent"
                    // Empty: an outline.
                    border.width: cell.active || cell.busy ? 0 : 1
                    border.color: root.theme.color.line
                }

                // facade: a display cell.
                Rectangle {
                    visible: root.look === "facade"
                    anchors.fill: parent
                    radius: 3
                    color: root.theme.color.screen ?? "#030505"
                    border.width: 1
                    border.color: root.theme.color.screenEdge ?? "#000000"
                }

                // modulaire: a hardware key.
                Rectangle {
                    visible: root.look === "modulaire"
                    anchors.fill: parent
                    radius: 4
                    border.width: 1
                    border.color: "#000000"
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: "#3A3B3D"
                        }
                        GradientStop {
                            position: 1
                            color: "#202123"
                        }
                    }

                    Rectangle {
                        x: 2
                        y: 1
                        width: parent.width - 4
                        height: 1
                        color: "#33FFFFFF"
                    }
                }

                // matrix: an outlined pill.
                Rectangle {
                    id: wsPill
                    visible: root.look === "matrix"
                    anchors.centerIn: parent
                    height: Math.min(parent.height, Math.max(56, Math.min(96, parent.height * 0.7)))
                    width: Math.min(parent.width, height * 1.6)
                    radius: height / 2
                    color: "transparent"
                    border.width: 1
                    border.color: cell.urgent ? "#E5323A" : cell.active && !root.slides ? root.theme.color.ink : root.theme.color.line
                }

                // LED (modulaire, matrix).
                Rectangle {
                    visible: root.look === "modulaire" || (root.look === "matrix" && !(cell.active && root.slides))
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.look === "matrix" ? wsPill.y + wsPill.height * 0.16 : parent.height * 0.14
                    // Modulaire: the active step's LED is a bar (a shape, not only a color).
                    width: cell.active ? (root.look === "matrix" ? 22 : Math.min(28, cell.width * 0.5)) : root.look === "matrix" ? 8 : 10
                    height: root.look === "matrix" ? 8 : 10
                    radius: height / 2
                    // Modulaire: a sequencer step: active
                    // orange, urgent red, occupied dim amber, empty brown.
                    color: root.look === "modulaire"
                        ? (cell.urgent ? "#FF3B30" : cell.active ? "#E8742A" : cell.busy ? "#7A4A2A" : "#3B2A24")
                        : (cell.urgent ? "#E5323A" : cell.active ? root.theme.color.ink : cell.busy ? root.theme.color.soft : root.theme.color.line)

                    layer.enabled: (root.look === "modulaire" && (cell.active || cell.urgent)) || (root.look === "matrix" && cell.active && Qt.color(root.theme.color.glow ?? "#00000000").a > 0)
                    layer.effect: MultiEffect {
                        autoPaddingEnabled: true
                        shadowEnabled: true
                        shadowColor: root.look === "matrix" ? (root.theme.color.glow ?? "transparent") : cell.urgent ? "#EEFF3B30" : "#EEE8742A"
                        shadowBlur: 0.81
                        blurMax: 15
                        shadowHorizontalOffset: 0
                        shadowVerticalOffset: 0
                    }
                }

                // constellation: one drawn figure, the same as in the bar. The
                // more windows, the bigger the star; empty: a faint point.
                readonly property bool lone: grid.columns === 1 && root.shape !== "tiny"
                function starAt(i: int, slot: var): point {
                    const shift = root.shape === "tiny" ? 0 : root.figureShift(i);
                    return lone ? Qt.point(width * 0.42 + shift * Math.min(width * 0.14, 24), height / 2)
                        : Qt.point(width / 2, height * (root.shape === "tiny" ? 0.38 : 0.42) + shift * Math.min(height * 0.15, width * 0.25));
                }
                readonly property point here: starAt(index, modelData)
                readonly property bool linked: root.look === "constellation" && index < root.slots.length - 1 && (lone || index % grid.columns < grid.columns - 1) && root.shape !== "tiny"
                readonly property real starSize: Math.min(height, width) * (active ? 0.36 : busy ? 0.2 + 0.03 * Math.min(windows, 4) : 0.07)

                StarLink {
                    readonly property point next: cell.starAt(cell.index + 1, null)
                    readonly property bool lit: (cell.busy || cell.active) && root.windowsOn(root.slots[cell.index + 1]?.id ?? -1) > 0
                    visible: cell.linked && width > 0
                    from: cell.here
                    to: cell.lone ? Qt.point(next.x, next.y + cell.height + grid.spacing) : Qt.point(next.x + cell.width + grid.spacing, next.y)
                    gap: Math.min(cell.height, cell.width) * 0.2
                    color: Qt.alpha(root.theme.color.accent, lit ? 0.65 : 0.25)
                }

                Star {
                    visible: root.look === "constellation"
                    x: cell.here.x - width / 2
                    y: cell.here.y - height / 2
                    width: Math.max(5, cell.starSize)
                    height: width
                    waist: cell.busy || cell.active ? 0.18 : 0.6
                    halo: cell.active
                    color: cell.urgent ? root.theme.color.urgent : cell.active ? root.theme.color.accent : cell.busy ? root.theme.color.ink : root.theme.color.soft
                }

                // The number.
                Item {
                    anchors.fill: parent

                    // facade: unlit segments, busy dim, active lit.
                    HeroText {
                        visible: root.look === "facade"
                        anchors.centerIn: parent
                        // Slanted digits lean right of their box.
                        anchors.horizontalCenterOffset: -cell.figureSize * 0.05
                        text: cell.modelData.name
                        pixelSize: cell.figureSize
                        ghost: false
                        color: cell.urgent ? (root.theme.color.caution ?? root.theme.color.urgent) : cell.active ? root.theme.color.ink : cell.busy ? Qt.alpha(root.theme.color.ink, 0.45) : Qt.alpha(root.theme.color.ink, 0.2)
                    }

                    ThemedText {
                        visible: root.look !== "facade"
                        anchors.horizontalCenter: parent.horizontalCenter
                        // Constellation: under its star (beside it in a column).
                        anchors.horizontalCenterOffset: root.look === "constellation" && cell.lone ? cell.width * 0.2 : 0
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: root.look === "constellation" ? (cell.lone ? 0 : cell.here.y - cell.height / 2 + Math.max(cell.starSize * 0.75, Math.min(cell.height, cell.width) * 0.2) + font.pixelSize * 0.7) : root.look === "modulaire" ? cell.height * 0.12 : root.look === "matrix" ? wsPill.height * 0.11 : 0
                        text: cell.modelData.name
                        font.family: root.look === "classic" ? root.theme.font.display : root.look === "modulaire" ? root.theme.font.family : root.look === "matrix" ? root.theme.font.display : root.theme.font.family
                        font.weight: root.look === "constellation" ? Font.Light : root.look === "modulaire" ? Font.DemiBold : Font.Bold
                        font.pixelSize: root.look === "constellation" ? Math.max(12, Math.min(cell.figureSize * 0.55, 30)) : root.look === "modulaire" ? Math.min(cell.height * 0.42, cell.width * 0.5, 64) : root.look === "matrix" ? Math.min(wsPill.height * 0.5, wsPill.width * 0.5) : cell.figureSize
                        color: root.look === "classic" ? (cell.active ? root.theme.color.onAccent : cell.urgent ? root.theme.color.urgent : cell.busy ? root.theme.color.ink : root.theme.color.soft)
                            : root.look === "modulaire" ? Qt.alpha("#EFEDE6", cell.active || cell.urgent ? 1 : cell.busy ? 0.7 : 0.3)
                            : root.look === "matrix" ? (cell.active || cell.busy ? root.theme.color.ink : root.theme.color.soft)
                            : root.look === "constellation" && (cell.active || cell.busy) ? root.theme.color.ink
                            : root.theme.color.soft
                    }
                }

                // classic: a dot per window.
                Row {
                    visible: root.look === "classic"
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: cell.height * 0.1
                    spacing: 4

                    Repeater {
                        model: Math.min(cell.windows, 6)

                        Rectangle {
                            width: Math.max(5, cell.height * 0.05)
                            height: width
                            radius: width / 2
                            color: cell.active ? root.theme.color.onAccent : root.theme.color.soft
                        }
                    }
                }
            }
        }
    }

    // Matrix: the active outline and its light slide to the new workspace.
    readonly property bool slides: look === "matrix" && !large && shape !== "tiny"

    Rectangle {
        id: activePill

        readonly property int index: root.slides ? root.slots.findIndex(s => s.ws?.active) : -1
        readonly property int line: Math.floor(Math.max(0, index) / root.columns)
        readonly property int column: Math.max(0, index) % root.columns
        readonly property real cellW: (grid.width - grid.spacing * (root.columns - 1)) / root.columns
        readonly property real cellH: (grid.height - grid.spacing * (grid.rows - 1)) / grid.rows
        // Not on the first placement, nor while the cell is resized.
        property bool moving: false
        onIndexChanged: {
            moving = index >= 0 && visible;
            settled.restart();
        }

        visible: index >= 0
        // The cells' pill (above).
        height: Math.min(cellH, Math.max(56, Math.min(96, cellH * 0.7)))
        width: Math.min(cellW, height * 1.6)
        x: column * (cellW + grid.spacing) + (cellW - width) / 2
        y: line * (cellH + grid.spacing) + (cellH - height) / 2
        radius: height / 2
        color: "transparent"
        border.width: 1
        border.color: root.theme.color.ink

        Timer {
            id: settled
            interval: 400
            onTriggered: activePill.moving = false
        }

        Behavior on x {
            enabled: activePill.moving && !Motion.reduced
            NumberAnimation {
                duration: Motion.ms(root.theme, "slow", root.screen?.name ?? "")
                easing.type: Easing.OutCubic
            }
        }
        Behavior on y {
            enabled: activePill.moving && !Motion.reduced
            NumberAnimation {
                duration: Motion.ms(root.theme, "slow", root.screen?.name ?? "")
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.16
            width: 22
            height: 8
            radius: 4
            color: root.theme.color.ink

            layer.enabled: Qt.color(root.theme.color.glow ?? "#00000000").a > 0
            layer.effect: MultiEffect {
                autoPaddingEnabled: true
                shadowEnabled: true
                shadowColor: root.theme.color.glow ?? "transparent"
                shadowBlur: 0.81
                blurMax: 15
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 0
            }
        }
    }

    // --- Big cells ---

    // Window geometry comes from Hyprland's IPC: refreshed as windows move.
    Connections {
        target: Hyprland
        enabled: root.large

        function onRawEvent(event: HyprlandEvent): void {
            if (["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen", "workspacev2"].includes(event.name))
                toplevelRefresh.restart();
        }
    }
    Timer {
        id: toplevelRefresh
        interval: 150
        onTriggered: Hyprland.refreshToplevels()
    }
    onLargeChanged: if (large) Hyprland.refreshToplevels()

    Grid {
        id: cards

        visible: root.large
        anchors.fill: parent
        columns: Math.min(root.slots.length, root.ratio < 1 ? 2 : 3)
        spacing: root.gap
        readonly property int lines: Math.ceil(root.slots.length / columns)

        Repeater {
            model: root.large ? root.slots : []

            ModuleZone {
                id: card

                required property var modelData
                readonly property bool active: !!modelData.ws?.active
                readonly property var windows: Hyprland.toplevels.values.filter(t => t.workspace?.id === modelData.id)
                readonly property var classes: [...new Set(windows.map(t => t.lastIpcObject?.class ?? "").filter(c => !!c))]

                width: (cards.width - (cards.columns - 1) * cards.spacing) / cards.columns
                height: (cards.height - (cards.lines - 1) * cards.spacing) / cards.lines
                labelSize: root.t4
                gap: root.gap
                label: card.windows.length ? I18n.tr("workspaces.windows", { n: card.windows.length }) : I18n.tr("workspaces.empty")
                opacity: card.windows.length || card.active ? 1 : 0.55

                // The active one: an outline in the signal color.
                Rectangle {
                    parent: card
                    anchors.fill: parent
                    // Matrix zones have no padding: clear of the text.
                    anchors.margins: root.look === "matrix" ? -root.gap * 0.45 : -3
                    visible: card.active
                    color: "transparent"
                    radius: root.theme.radius.card + 3
                    border.width: 2
                    border.color: root.theme.color.signal ?? root.theme.color.accent
                }

                // The number, in the theme's display font.
                ThemedText {
                    id: cardNumber
                    text: card.modelData.name
                    font.family: Themes.screenFont(theme, card.onDisplay ? card.textFont : root.theme.font.display, root.t2 * 1.2)
                    font.pixelSize: root.t2 * 1.2
                    font.weight: Font.Bold
                    color: card.active ? (card.onDisplay ? card.ink : root.theme.color.signal ?? root.theme.color.accent) : card.ink
                }

                // The screen in miniature, its windows placed in it.
                Item {
                    id: map

                    readonly property real sw: Math.max(1, root.screen?.width ?? 1)
                    readonly property real sh: Math.max(1, root.screen?.height ?? 1)
                    readonly property real room: parent.height - y - (root.poster ? appNames.height + root.gap * 0.5 : 0)
                    readonly property real k: Math.min(parent.width / sw, room / sh)
                    x: (parent.width - width) / 2
                    y: cardNumber.height + root.gap * 0.5
                    width: sw * k
                    height: sh * k

                    Rectangle {
                        anchors.fill: parent
                        radius: 4
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.alpha(card.ink, 0.25)
                    }

                    Repeater {
                        model: card.windows

                        Rectangle {
                            id: win
                            required property var modelData
                            readonly property var info: modelData.lastIpcObject ?? {}
                            readonly property var entry: (DesktopEntries.applications.values.length, DesktopEntries.heuristicLookup(info.class ?? ""))
                            x: ((info.at?.[0] ?? 0) - (root.screen?.x ?? 0)) * map.k
                            y: ((info.at?.[1] ?? 0) - (root.screen?.y ?? 0)) * map.k
                            width: Math.max(6, (info.size?.[0] ?? 0) * map.k)
                            height: Math.max(6, (info.size?.[1] ?? 0) * map.k)
                            radius: 3
                            color: Qt.alpha(card.ink, card.onDisplay ? 0.18 : 0.08)
                            border.width: 1
                            border.color: Qt.alpha(card.ink, 0.5)

                            AppIcon {
                                anchors.centerIn: parent
                                visible: width < parent.width - 4 && height < parent.height - 4
                                source: win.entry?.icon ? Quickshell.iconPath(win.entry.icon, true) : ""
                                name: win.entry?.icon ?? ""
                                size: Math.min(48, parent.width * 0.5, parent.height * 0.5)
                            }
                        }
                    }
                }

                // Poster: the apps by name (their class, never a title).
                ThemedText {
                    id: appNames
                    visible: root.poster && card.classes.length > 0
                    anchors.bottom: parent.bottom
                    width: parent.width
                    elide: Text.ElideRight
                    text: card.classes.join(" · ")
                    font.family: Themes.screenFont(theme, card.textFont, root.t4 * 1.1)
                    font.pixelSize: root.t4 * 1.1
                    color: card.soft
                }

                MouseArea {
                    parent: card
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${card.modelData.id} })`)
                }
            }
        }
    }
}
