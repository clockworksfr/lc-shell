import QtQuick
import Quickshell
import qs.components
import qs.theme

// A quick-settings tile in the theme's language:
//   classic        tile: icon on top, label and sub-label at the bottom;
//                  when on, a light accent tint and the icon on an
//                  accent disc
//   constellation  centered; accent → accent2 gradient when on
//   facade         hardware key (metal gradient, black edge) with a LED
//                  on top (amber when on)
//   modulaire      no plate: a vertical lever (up = on) under a green LED,
//                  Michroma label under; More / placeholders greyed
//   matrix         pill (56–96 px), centered; filled with ink when on
// Sizes from the tile's smaller side: label clamp(15, m × 0.17, 24), icon
// clamp(22, m × 0.3, 46), sub-label at 72 % on tiles of 150 × 110 or more.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    readonly property string look: theme.style.module ?? "classic"

    property string icon
    property string label
    property string sub
    property bool on: false
    // Not a switch (More, a placeholder): no lever or LED, the icon instead.
    property bool plain: false
    // Very small tiles: the icon alone.
    property bool bare: false
    // Room kept on the right of the labels (a mark drawn over the tile).
    property real trailing: 0

    signal tapped

    Accessible.role: plain ? Accessible.Button : Accessible.CheckBox
    Accessible.name: label
    Accessible.checkable: !plain
    Accessible.checked: on
    Accessible.onPressAction: tapped()

    function clamp(low: real, value: real, high: real): real {
        return Math.max(low, Math.min(high, value));
    }
    readonly property real m: Math.min(width, look === "matrix" ? pill.height : height)
    // Sizes per theme: matrix from the pill's height,
    // modulaire's lever leaves less, the others from the tile.
    // Matrix: the labels beside it, all at the size of the longest one.
    property var peers: []
    readonly property int longest: Math.max(label.length, ...peers.map(p => p.length))
    readonly property real endPad: Math.max(pill.height * 0.18, bare ? 0 : trailing)
    readonly property real pillRoom: pill.width - pill.height * 0.24 - Math.min(iconSize, pill.height * 0.5) - pill.height * 0.12 - endPad
    // (Space Mono: 0.612 em, plus the letter spacing.)
    readonly property real labelSize: look === "matrix" ? clamp(11, pillRoom / (longest * 0.645), clamp(14, pill.height * 0.27, 16))
        : look === "modulaire" ? clamp(14, m * 0.17, 20)
        : clamp(15, m * 0.17, 24)
    readonly property real iconSize: look === "matrix" ? pill.height * 0.34
        // Classic: room for the disc over two lines of text.
        : look === "classic" && !inline && !bare ? clamp(20, m * 0.22, 40) : clamp(22, m * 0.3, 46)
    // Modulaire: the lever's scale.
    readonly property real leverScale: clamp(1, m / 100, 2.2)
    // Low wide tiles (narrow columns, strips): icon (or lever) left, labels
    // right, all vertically centered.
    readonly property bool inline: !bare && look !== "matrix" && height < 110 && width >= height * 1.6
    readonly property bool showSub: !bare && !!sub && look !== "matrix" && (inline ? height >= 64 : width >= 150 && height >= 110)
    readonly property color onInk: theme.color.ink

    // The tile (every look but modulaire's switch and matrix's pill).
    Rectangle {
        id: tile

        visible: root.look !== "matrix"
        anchors.fill: parent
        radius: root.look === "facade" ? 4 : root.look === "classic" ? root.theme.radius.tile : root.theme.radius.control * 1.5
        color: root.look === "modulaire" ? "transparent" : area.pressed ? Qt.darker(fill, 1.12) : fill
        border.width: root.look === "facade" || root.look === "modulaire" ? 0 : root.on && root.look === "classic" ? 0 : 1
        // Constellation: lit glass. The gradient is for the one main thing
        // of a card (play, today).
        border.color: root.look === "constellation" && root.on ? Qt.alpha(root.theme.color.accent, 0.75) : root.theme.color.line
        gradient: root.look === "facade" ? facadeKey : null

        readonly property color fill: root.on && root.look === "classic" ? Qt.tint(root.theme.color.surface2, Qt.alpha(root.theme.color.accent, root.theme.variant === "light" ? 0.12 : 0.16))
            : root.look === "constellation" && root.on ? Qt.tint(root.theme.color.surface2, Qt.alpha(root.theme.color.accent, root.theme.variant === "light" ? 0.16 : 0.22))
            : root.theme.color.surface2

        // Façade: a metal key.
        Gradient {
            id: facadeKey
            GradientStop {
                position: 0
                color: (area.pressed ? root.theme.color.keyPressed : root.theme.color.keyTop) ?? "transparent"
            }
            GradientStop {
                position: 1
                color: root.theme.color.keyBottom ?? "transparent"
            }
        }
        Rectangle {
            visible: root.look === "facade"
            x: 2
            y: 1
            width: parent.width - 4
            height: 1
            color: root.theme.color.keyHighlight ?? "transparent"
        }
        Rectangle {
            visible: root.look === "facade"
            x: 1
            y: parent.height
            width: parent.width - 2
            height: 3
            color: root.theme.color.keyEdge ?? "black"
        }

        // Facade: the key's LED, centered on top. Modulaire: above the
        // lever (greyed on More / placeholders).
        Rectangle {
            visible: (root.look === "facade" && !root.plain) || (root.look === "modulaire" && !(root.bare && root.plain))
            readonly property real d: root.look === "facade" ? 7 : 9
            width: d
            height: d
            radius: d / 2
            // Low wide tiles: on the left, vertically centered.
            x: root.inline ? 8 : root.look === "modulaire" ? lever.x + (lever.width - width) / 2 : (parent.width - width) / 2
            y: root.inline ? (parent.height - height) / 2 : root.look === "modulaire" ? lever.y - height - 6 * root.leverScale : 8
            color: root.on && !root.plain ? (root.theme.color.ledOn ?? "#46C46A") : root.theme.color.ledOff ?? "#3B2A24"
            border.width: 1
            border.color: Qt.alpha("black", 0.5)

            Rectangle {
                visible: root.on && !root.plain
                anchors.centerIn: parent
                width: parent.width + 16
                height: width
                radius: width / 2
                color: Qt.alpha(parent.color, 0.25)
            }
        }

        // Classic, on: the icon's accent disc.
        Rectangle {
            visible: root.look === "classic" && root.on
            anchors.centerIn: tileIcon
            width: root.iconSize * (root.inline || root.bare ? 1.5 : 1.4)
            height: width
            radius: width / 2
            color: root.theme.color.accent
        }

        // Classic: icon top-left, labels bottom-left. Constellation /
        // facade: centered.
        Icon {
            id: tileIcon
            visible: root.look !== "modulaire" || root.bare
            // Classic: inset by clamp(12, m × .12, 22).
            x: root.bare ? (root.look === "modulaire" && !root.plain ? lever.x + lever.width + 8 : (parent.width - width) / 2)
                : root.inline ? root.labelSize * 0.8 + (root.look === "facade" ? 14 : root.look === "classic" ? root.iconSize * 0.2 : 0) : root.look === "classic" ? root.clamp(12, root.m * 0.12, 22) + root.iconSize * 0.2 : (parent.width - width) / 2
            y: root.bare ? (parent.height - height) / 2 + (root.look === "facade" ? 4 : 0) : root.inline ? (parent.height - height) / 2 : root.look === "classic" ? root.clamp(12, root.m * 0.12, 22) + root.iconSize * 0.2 : (parent.height - height - labels.height - root.labelSize * 0.4) / 2 + (root.look === "facade" ? 6 : 0)
            name: root.icon
            filled: root.on
            size: root.iconSize
            color: root.on ? (root.look === "classic" ? root.theme.color.onAccent : root.look === "constellation" ? root.theme.color.accent : root.onInk) : root.theme.color.ink
        }

        // Modulaire: a vertical lever, up when on (greyed on More /
        // placeholders, which have no state).
        Rectangle {
            id: lever

            visible: root.look === "modulaire" && !(root.bare && root.plain)
            opacity: root.plain ? 0.45 : 1
            width: 22 * root.leverScale
            height: 40 * root.leverScale
            x: root.bare ? (parent.width - width - 8 - root.iconSize) / 2 : root.inline ? 24 : (parent.width - width) / 2
            y: root.bare ? (parent.height - height) / 2 + 8 : root.inline ? (parent.height - height) / 2 : (parent.height - height - labels.height - root.labelSize * 0.6 + 15 * root.leverScale) / 2
            radius: width / 2
            color: "#111111"
            border.width: 2
            border.color: "#80000000"

            Rectangle {
                width: 16 * root.leverScale
                height: width
                radius: width / 2
                x: (parent.width - width) / 2
                y: root.on && !root.plain ? 3 * root.leverScale : parent.height - height - 3 * root.leverScale
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "#DDDDDD"
                    }
                    GradientStop {
                        position: 1
                        color: "#888888"
                    }
                }

                Behavior on y {
                    NumberAnimation {
                        duration: Motion.ms(root.theme, "fast", "")
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        Column {
            id: labels

            visible: !root.bare
            x: root.inline ? (root.look === "modulaire" ? lever.x + lever.width : root.labelSize * 0.8 + root.iconSize * (root.look === "classic" ? 1.4 : 1) + (root.look === "facade" ? 14 : 0)) + root.labelSize * 0.6
                : root.look === "classic" ? root.clamp(12, root.m * 0.12, 22) : 0
            y: root.inline ? (parent.height - height) / 2
                : root.look === "classic" ? parent.height - height - root.clamp(12, root.m * 0.12, 22)
                : root.look === "modulaire" ? lever.y + lever.height + root.labelSize * 0.6
                : (parent.height - height - root.iconSize - root.labelSize * 0.4) / 2 + root.iconSize + root.labelSize * 0.4
            width: root.inline ? parent.width - x - Math.max(root.labelSize * 0.6, root.trailing) : parent.width - x * (root.look === "classic" ? 2 : 1)
            spacing: 2

            ThemedText {
                width: parent.width
                horizontalAlignment: root.look === "classic" || root.inline ? Text.AlignLeft : Text.AlignHCenter
                elide: Text.ElideRight
                // Shrinks a little before eliding (long names in small tiles).
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 11
                text: root.label
                font.family: root.look === "modulaire" ? root.theme.font.mono : root.theme.font.family
                font.capitalization: root.look === "facade" || root.look === "modulaire" ? Font.AllUppercase : Font.MixedCase
                font.pixelSize: root.labelSize
                font.letterSpacing: root.look === "modulaire" ? root.labelSize * 0.06 : 0
                font.weight: root.look === "facade" ? Font.Bold : root.look === "constellation" ? Font.Medium : Font.DemiBold
                color: root.look === "facade" ? root.theme.color.keyInk : root.on ? root.onInk : root.theme.color.ink
            }

            ThemedText {
                visible: root.showSub
                width: parent.width
                horizontalAlignment: root.look === "classic" || root.inline ? Text.AlignLeft : Text.AlignHCenter
                elide: Text.ElideRight
                text: root.sub
                font.pixelSize: Math.max(11, root.labelSize * 0.72)
                color: root.look === "facade" ? Qt.alpha(root.theme.color.keyInk, 0.8) : root.on ? Qt.alpha(root.onInk, 0.75) : root.theme.color.soft
            }
        }
    }

    // Matrix: a pill that turns over.
    Rectangle {
        id: pill

        visible: root.look === "matrix"
        anchors.centerIn: parent
        width: parent.width
        // 56–96 px high, centered in its cell.
        height: Math.min(parent.height, root.clamp(56, Math.min(parent.height, parent.width * 0.45), 96))
        radius: height / 2
        color: root.on ? root.theme.color.ink : area.pressed ? Qt.alpha(root.theme.color.ink, 0.12) : "transparent"
        border.width: 1
        border.color: root.on ? root.theme.color.ink : root.theme.color.line

        Row {
            // Centered in what the trailing mark leaves.
            readonly property real endPad: root.endPad

            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -(endPad - pill.height * 0.18) / 2
            spacing: pill.height * 0.12

            Icon {
                id: pillIcon
                anchors.verticalCenter: parent.verticalCenter
                name: root.icon
                filled: root.on
                size: Math.min(root.iconSize, pill.height * 0.5)
                color: root.on ? root.theme.color.bg : root.theme.color.ink
            }

            // Name, and its state under it when the pill is tall enough
            // (two lines of data: "SALON / 70 %").
            Column {
                // Measured apart (the texts' own widths follow the column).
                readonly property real room: root.pillRoom

                visible: !root.bare

                anchors.verticalCenter: parent.verticalCenter
                // The label's letter spacing counted (TextMetrics ignores it):
                // too narrow a column shrank the text (HorizontalFit).
                width: Math.max(0, Math.min(room, Math.max(labelMetrics.advanceWidth + root.label.length * root.labelSize * 0.03, pillSub.visible ? subMetrics.advanceWidth : 0) + 2))

                TextMetrics {
                    id: labelMetrics
                    text: root.label.toUpperCase()
                    font.family: root.theme.font.mono
                    font.pixelSize: root.labelSize
                }

                TextMetrics {
                    id: subMetrics
                    text: root.sub
                    font.family: root.theme.font.mono
                    font.pixelSize: Math.max(10, root.labelSize * 0.72)
                }

                ThemedText {
                    id: pillLabel
                    width: parent.width
                    elide: Text.ElideRight
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 11
                    text: root.label
                    font.family: root.theme.font.mono
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: root.labelSize * 0.03
                    font.pixelSize: root.labelSize
                    color: root.on ? root.theme.color.bg : root.theme.color.ink
                }

                // No sub-label in Matrix.
                ThemedText {
                    id: pillSub
                    visible: false
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.sub
                    font.family: root.theme.font.mono
                    font.pixelSize: Math.max(10, root.labelSize * 0.72)
                    color: root.on ? Qt.alpha(root.theme.color.bg, 0.7) : root.theme.color.soft
                }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: root.look === "matrix" ? pill : parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.tapped()
    }
}
