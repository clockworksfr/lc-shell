import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.components.dashboard
import qs.i18n
import qs.launcher
import qs.theme

// The launcher's panel, in the theme's language: its module frame, the
// input on Façade's display (with the number of results in segments) or on
// Modulaire's LCD, over a line of dots in Matrix (lit: the results).
Item {
    id: win

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    readonly property string look: theme.style.module ?? "classic"
    readonly property bool mod: look === "modulaire"
    readonly property color lcdInk: theme.color.lcdInk ?? "#C6F37A"
    readonly property color lcdBg: theme.color.lcd ?? "#1A2410"
    // Text on the frame (Façade's ink is its phosphor).
    readonly property color plain: look === "facade" ? theme.color.cardInk ?? theme.color.ink : theme.color.ink
    readonly property color dim: look === "facade" ? theme.color.cardSoft ?? theme.color.soft : theme.color.soft
    readonly property real pad: mod || look === "facade" ? 22 : theme.space.m

    readonly property int rowHeight: 44
    readonly property int visibleRows: 9

    width: 640
    height: panel.height

    Item {
        id: panel

        // Entrance: scale 0.96 → 1 and fade (theme curve).
        opacity: 0
        scale: Motion.reduced ? 1 : 0.96
        Component.onCompleted: enter.start()

        ParallelAnimation {
            id: enter
            NumberAnimation {
                target: panel
                property: "opacity"
                to: 1
                duration: Motion.ms(win.theme, "base", "")
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: panel
                property: "scale"
                to: 1
                duration: Motion.ms(win.theme, "base", "")
                easing.type: Motion.easing(win.theme)
                easing.overshoot: Motion.overshoot(win.theme)
            }
        }

        width: parent.width
        height: column.implicitHeight + win.pad * 2

        Rectangle {
            visible: win.look === "classic"
            anchors.fill: parent
            radius: win.theme.radius.panel
            color: win.theme.color.surface
            border.width: 1
            border.color: win.theme.color.line
        }

        ModulePanel {
            visible: win.look !== "classic"
            anchors.fill: parent
            finish: "black"
        }

        // Modulaire: the LCD behind the search and the results.
        Rectangle {
            visible: win.mod
            anchors.fill: parent
            anchors.margins: 14
            radius: 4
            color: win.lcdBg
            border.width: 2
            border.color: "#80000000"
        }

        // Swallow clicks so they don't reach the close area.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: column

            x: win.pad
            y: win.pad
            width: parent.width - win.pad * 2
            spacing: win.theme.space.s

            Item {
                width: parent.width
                height: 46

                // Façade: the display.
                Display {
                    visible: win.look === "facade"
                    anchors.fill: parent
                }

                Icon {
                    id: glass
                    visible: !win.mod
                    x: win.look === "facade" ? 14 : 4
                    anchors.verticalCenter: parent.verticalCenter
                    name: "search"
                    size: 22
                    color: win.look === "facade" ? Qt.alpha(win.theme.color.ink, 0.65) : win.theme.color.soft
                }

                // Façade: how many results, in segments.
                HeroText {
                    id: tally
                    visible: win.look === "facade"
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: String(Launcher.results.length).padStart(2, "0")
                    pixelSize: 22
                    color: win.theme.color.ink
                }

                TextInput {
                    id: input

                    anchors.left: win.mod ? parent.left : glass.right
                    anchors.leftMargin: win.mod ? 0 : 12
                    anchors.right: tally.visible ? tally.left : parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    focus: true
                    text: Launcher.text
                    color: win.mod ? win.lcdInk : win.theme.color.ink
                    selectionColor: win.mod ? win.lcdInk : win.theme.color.accent
                    selectedTextColor: win.mod ? win.lcdBg : win.theme.color.bg
                    // Matrix, Modulaire: their dots, big enough to read.
                    font.family: win.mod ? (win.theme.font.lcd ?? win.theme.font.mono) : win.look === "matrix" ? win.theme.font.display : win.theme.font.family
                    font.capitalization: win.mod ? Font.AllUppercase : Font.MixedCase
                    font.pixelSize: win.look === "matrix" ? 24 : 20
                    // Modulaire: a "> " prompt.
                    leftPadding: win.mod ? promptText.implicitWidth : 0
                    onTextEdited: Launcher.text = text

                    Text {
                        id: promptText
                        visible: win.mod
                        text: "> "
                        font: input.font
                        color: win.lcdInk
                    }

                    ThemedText {
                        visible: !input.text
                        x: input.leftPadding
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.tr("launcher.placeholder")
                        color: win.mod ? Qt.alpha(win.lcdInk, 0.65) : win.look === "facade" ? Qt.alpha(win.theme.color.ink, 0.65) : win.theme.color.soft
                        font.family: input.font.family
                        font.capitalization: input.font.capitalization
                        font.pixelSize: input.font.pixelSize
                    }

                    Keys.onPressed: event => {
                        const ctrl = event.modifiers & Qt.ControlModifier;
                        if (event.key === Qt.Key_Escape) {
                            Launcher.close();
                        } else if (event.key === Qt.Key_Down || (ctrl && event.key === Qt.Key_J)) {
                            list.incrementCurrentIndex();
                        } else if (event.key === Qt.Key_Up || (ctrl && event.key === Qt.Key_K)) {
                            list.decrementCurrentIndex();
                        } else if (event.key === Qt.Key_PageDown) {
                            list.currentIndex = Math.min(list.count - 1, list.currentIndex + win.visibleRows);
                        } else if (event.key === Qt.Key_PageUp) {
                            list.currentIndex = Math.max(0, list.currentIndex - win.visibleRows);
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            Launcher.activate(Launcher.results[list.currentIndex], event.modifiers & Qt.ShiftModifier);
                        } else if (event.key === Qt.Key_Tab) {
                            modes.next();
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }
                }
            }

            // Under the input: a line; Matrix a line of dots, lit as many as
            // the results.
            Rectangle {
                visible: win.look === "classic" || win.look === "constellation"
                width: parent.width
                height: 1
                color: win.theme.color.line
            }

            Row {
                id: dotLine

                readonly property int count: Math.floor((width + 7) / 12)
                visible: win.look === "matrix"
                width: parent.width
                height: 12
                spacing: 7

                Repeater {
                    model: dotLine.visible ? dotLine.count : 0

                    Rectangle {
                        required property int index
                        width: 5
                        height: 5
                        radius: 2.5
                        color: index < Launcher.results.length ? win.theme.color.signal ?? win.theme.color.accent : win.theme.color.surface3
                    }
                }
            }

            // Mode chips: click or Tab to switch.
            Flow {
                id: modes

                width: parent.width
                spacing: 4

                function next(): void {
                    const all = [null, ...Launcher.modes];
                    const index = all.indexOf(Launcher.mode);
                    const nextMode = all[(index + 1) % all.length];
                    Launcher.text = (nextMode?.prefix ?? "") + Launcher.term;
                }

                Repeater {
                    model: [{ prefix: "", id: "all" }, ...Launcher.modes]

                    Item {
                        id: chip

                        required property var modelData
                        readonly property bool current: Launcher.modeId === modelData.id
                        width: chipText.implicitWidth + 18 + key.ledRoom
                        height: 28

                        KeyCap {
                            id: key
                            visible: win.look === "facade"
                            anchors.fill: parent
                            led: true
                            lit: chip.current
                            pressed: chipArea.pressed
                        }

                        Rectangle {
                            visible: win.look !== "facade" && chip.current
                            anchors.fill: parent
                            radius: win.mod ? 2 : win.look === "classic" ? 9 : height / 2
                            color: win.mod ? win.lcdInk : win.look === "matrix" ? "transparent" : Qt.alpha(win.theme.color.accent, 0.16)
                            border.width: win.look === "matrix" || win.look === "constellation" ? 1 : 0
                            border.color: win.look === "matrix" ? win.theme.color.ink : Qt.alpha(win.theme.color.accent, 0.6)
                        }

                        ThemedText {
                            id: chipText
                            x: 9 + key.ledRoom
                            anchors.verticalCenter: parent.verticalCenter
                            text: (chip.modelData.prefix ? `${chip.modelData.prefix} ` : "") + I18n.tr(`launcher.mode.${chip.modelData.id}`)
                            font.pixelSize: win.theme.font.sizeS
                            color: win.look === "facade" ? key.ink : win.mod ? (chip.current ? win.lcdBg : Qt.alpha(win.lcdInk, 0.65)) : chip.current ? win.theme.color.ink : win.theme.color.soft
                        }

                        MouseArea {
                            id: chipArea
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Launcher.text = chip.modelData.prefix + Launcher.term;
                                input.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            ListView {
                id: list

                width: parent.width
                height: Math.min(count, win.visibleRows) * win.rowHeight
                clip: true
                model: Launcher.results
                currentIndex: 0
                highlightMoveDuration: 0
                boundsBehavior: Flickable.StopAtBounds

                onModelChanged: currentIndex = 0

                delegate: Rectangle {
                    id: row

                    required property var modelData
                    required property int index
                    readonly property bool current: ListView.isCurrentItem

                    width: list.width
                    height: win.rowHeight
                    radius: win.mod ? 2 : win.look === "facade" ? 3 : win.look === "matrix" ? height / 2 : win.theme.radius.control
                    // The current line: inverted on Modulaire's LCD, outlined
                    // in Matrix, lit glass in Constellation, else a tint.
                    color: !current ? "transparent" : win.mod ? win.lcdInk : win.look === "matrix" ? "transparent" : Qt.alpha(win.theme.color.accent, 0.14)
                    border.width: current && (win.look === "matrix" || win.look === "constellation") ? 1 : 0
                    border.color: win.look === "matrix" ? win.theme.color.ink : Qt.alpha(win.theme.color.accent, 0.6)
                    readonly property color ink: win.mod ? (current ? win.lcdBg : win.lcdInk) : win.plain

                    // The mark at the end: a LED, a star, a dot, a chevron.
                    Item {
                        id: mark
                        visible: row.current
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18

                        Rectangle {
                            visible: win.look === "facade" || win.look === "matrix"
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            radius: 4
                            color: win.look === "facade" ? win.theme.color.ledOn ?? "#FF9D3A" : win.theme.color.signal ?? win.theme.color.accent
                        }

                        Star {
                            visible: win.look === "constellation"
                            anchors.centerIn: parent
                            width: 14
                            height: 14
                            color: win.theme.color.accent
                        }

                        Icon {
                            visible: win.look === "classic" || win.mod
                            anchors.centerIn: parent
                            name: "chevron_right"
                            size: 18
                            color: win.mod ? row.ink : win.theme.color.accent
                        }
                    }

                    Item {
                        id: iconBox

                        anchors.left: parent.left
                        anchors.leftMargin: win.theme.space.s
                        anchors.verticalCenter: parent.verticalCenter
                        width: row.modelData.image ? 64 : 28
                        height: row.modelData.image ? 40 : 28

                        Image {
                            anchors.fill: parent
                            visible: !!row.modelData.image
                            source: row.modelData.image ? `file://${row.modelData.image}` : ""
                            sourceSize.width: 96
                            sourceSize.height: 96
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }

                        IconImage {
                            anchors.fill: parent
                            visible: !row.modelData.glyph && !row.modelData.image
                            source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, "application-x-executable") : ""
                        }

                        ThemedText {
                            anchors.centerIn: parent
                            visible: !!row.modelData.glyph
                            text: row.modelData.glyph ?? ""
                            color: row.ink
                            font.pixelSize: 22
                        }
                    }

                    Column {
                        anchors.left: iconBox.right
                        anchors.leftMargin: win.theme.space.m
                        anchors.right: parent.right
                        anchors.rightMargin: 40
                        anchors.verticalCenter: parent.verticalCenter

                        ThemedText {
                            width: parent.width
                            text: row.modelData.title
                            elide: Text.ElideRight
                            color: row.ink
                            font.capitalization: win.mod ? Font.AllUppercase : Font.MixedCase
                        }

                        ThemedText {
                            width: parent.width
                            visible: !!row.modelData.subtitle
                            text: row.modelData.subtitle ?? ""
                            font.pixelSize: win.theme.font.sizeS
                            color: row.modelData.urgent ? (win.mod ? (row.current ? row.ink : win.theme.color.lcdAmberInk ?? row.ink) : win.theme.color.urgent) : win.mod ? Qt.alpha(row.ink, 0.65) : win.dim
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onEntered: list.currentIndex = row.index
                        // Right click = alternate action (like Shift+Enter).
                        onClicked: mouse => Launcher.activate(row.modelData, mouse.button === Qt.RightButton)
                    }
                }
            }

            ThemedText {
                visible: list.count === 0
                text: Launcher.modeId === "files" && Launcher.term.length < 2 ? I18n.tr("launcher.minChars", { n: 2 })
                    : Launcher.modeId === "calc" && !Launcher.term ? I18n.tr("launcher.calcHint")
                    : I18n.tr("launcher.noResults")
                color: win.mod ? Qt.alpha(win.lcdInk, 0.65) : win.dim
                font.pixelSize: win.theme.font.sizeS
            }
        }
    }
}
