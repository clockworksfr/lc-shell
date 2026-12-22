import QtQuick
import Quickshell
import qs.components
import qs.i18n
import qs.services
import qs.theme

// A theme in small, drawn with its own colors, fonts and shapes: its bar at
// the top (length, islands), a module with the time, a gauge and a key.
// Its name under it; a ring when it's the one in use.
Item {
    id: root

    // The window's theme (name, ring), the previewed one (`t`).
    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    required property string themeId
    property string variant: Themes.variant
    property bool selected: false

    readonly property var t: Themes.resolve(themeId, false, "normal", variant)
    readonly property string look: t.style.module ?? "classic"
    readonly property bool screen: (t.style.display ?? "none") !== "none"
    readonly property color figureColor: look === "modulaire" ? (t.color.lcdAmberInk ?? t.color.ink) : t.color.ink
    readonly property color litColor: t.color.vivid ?? t.color.accent
    readonly property bool dots: look === "matrix"

    signal picked

    implicitHeight: view.height + name.implicitHeight + 12

    activeFocusOnTab: true
    Keys.onSpacePressed: picked()
    Keys.onReturnPressed: picked()
    Accessible.role: Accessible.RadioButton
    Accessible.name: I18n.tr(`theme.${themeId}`)
    Accessible.checked: selected
    Accessible.onPressAction: picked()

    // In use: a ring in the ink; under the pointer: fainter.
    Rectangle {
        anchors.fill: view
        anchors.margins: -4
        radius: view.radius + 4
        color: "transparent"
        border.width: 2
        border.color: root.selected ? root.theme.color.ink : area.containsMouse ? Qt.alpha(root.theme.color.ink, 0.3) : "transparent"
    }

    Rectangle {
        id: view

        width: parent.width
        height: Math.round(width * 0.64)
        radius: 8
        color: root.t.color.bg
        clip: true

        // The bar: its real length and shape, a mark per workspace.
        Item {
            id: bar

            readonly property bool islands: root.t.bar.style === "islands"
            readonly property real inset: root.t.bar.floating ? 6 : 0
            readonly property color fill: root.t.bar.caseColor || (root.t.color.caseMid ?? root.t.color.surface)
            y: inset
            width: root.t.bar.length > 0 && root.t.bar.length < 1 ? Math.round(parent.width * root.t.bar.length) : parent.width - inset * 2
            anchors.horizontalCenter: parent.horizontalCenter
            height: 16

            Repeater {
                model: bar.islands ? [[0, 0.3], [0.38, 0.24], [0.74, 0.26]] : [[0, 1]]

                Rectangle {
                    required property var modelData
                    x: bar.width * modelData[0]
                    width: bar.width * modelData[1]
                    height: bar.height
                    radius: bar.islands ? Math.min(root.t.bar.radius / 2, height / 2) : 0
                    color: bar.fill
                    border.width: bar.islands ? 1 : 0
                    border.color: root.t.color.line
                }
            }

            Row {
                x: 7
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Repeater {
                    model: 3

                    Rectangle {
                        required property int index
                        width: index === 0 && (root.look === "classic" || root.look === "matrix") ? 11 : 5
                        height: 5
                        radius: root.look === "facade" ? 0 : 2.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: index === 0 ? root.litColor : Qt.alpha(root.look === "modulaire" ? "#E9E7E1" : root.look === "facade" ? (root.t.color.cardInk ?? root.t.color.ink) : root.t.color.ink, 0.35)
                    }
                }
            }
        }

        // A frame's sides (Matrix).
        Rectangle {
            visible: !!root.t.bar.frame?.enabled
            anchors.fill: parent
            anchors.topMargin: bar.height - 3
            color: "transparent"
            border.width: 4
            border.color: bar.fill
            radius: 7
        }

        // A module.
        Rectangle {
            id: panel

            x: 14
            y: bar.y + bar.height + 10
            width: parent.width - 28
            height: parent.height - y - 12
            radius: Math.min(root.t.radius.card / 2, 14)
            border.width: 1
            border.color: root.t.color.line
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: root.look === "classic" || root.dots ? root.t.color.surface : Qt.lighter(root.t.color.surface, 1.12)
                }
                GradientStop {
                    position: 1
                    color: root.t.color.surface
                }
            }

            // Matrix's dot grid, Constellation's stars.
            Repeater {
                model: root.dots ? 40 : root.look === "constellation" ? 9 : 0

                Rectangle {
                    required property int index
                    readonly property bool star: !root.dots
                    x: star ? (index * 47 + 13) % Math.max(1, panel.width - 8) + 3 : 8 + (index % 10) * (panel.width - 17) / 9
                    y: star ? (index * 29 + 7) % Math.max(1, panel.height - 8) + 3 : 8 + Math.floor(index / 10) * (panel.height - 17) / 3
                    width: star && index % 3 === 0 ? 2 : 1
                    height: width
                    radius: width / 2
                    color: star ? root.t.color.star : Qt.alpha(root.t.color.ink, 0.25)
                }
            }

            // Screws (Façade, Modulaire).
            Repeater {
                model: root.look === "facade" || root.look === "modulaire" ? 4 : 0

                Rectangle {
                    required property int index
                    width: 3
                    height: 3
                    radius: 1.5
                    x: index % 2 === 0 ? 3 : panel.width - 6
                    y: index < 2 ? 3 : panel.height - 6
                    color: "#8A8D90"
                }
            }

            // The time, in the theme's figures, on its screen if it has one.
            Rectangle {
                id: glass

                x: 9
                y: 8
                width: root.screen ? Math.max(figure.width + 12, parent.width * 0.55) : figure.width
                height: parent.height - gauge.height - 24
                radius: 2
                color: !root.screen ? "transparent" : root.look === "modulaire" ? (root.t.color.lcdAmber ?? "#2A1606") : (root.t.color.screen ?? "#030505")

                Text {
                    id: figure

                    anchors.verticalCenter: parent.verticalCenter
                    x: root.screen ? 6 : 0
                    text: I18n.locale.toString(clock.date, "HH:mm")
                    color: root.figureColor
                    font.family: root.t.font.display
                    font.weight: root.t.font.displayWeight ?? Font.Normal
                    font.italic: root.t.font.displayItalic ?? false
                    font.pixelSize: Math.min(glass.height * 0.86, panel.width * 0.21) * (root.t.font.heroScale ?? 1)
                }
            }

            // A key.
            Rectangle {
                readonly property real d: Math.min(26, glass.height)
                anchors.right: parent.right
                anchors.rightMargin: 9
                y: glass.y + (glass.height - height) / 2
                width: root.dots ? d * 1.4 : d
                height: d
                radius: root.look === "facade" || root.look === "modulaire" ? 3 : height / 2
                color: root.look === "facade" ? root.t.color.keyBottom : root.litColor
                gradient: root.look === "constellation" ? sky : null

                Gradient {
                    id: sky
                    GradientStop {
                        position: 0
                        color: root.t.color.accent
                    }
                    GradientStop {
                        position: 1
                        color: root.t.color.accent2
                    }
                }

                Icon {
                    anchors.centerIn: parent
                    name: "play_arrow"
                    filled: true
                    size: parent.height * 0.6
                    color: root.look === "facade" ? root.t.color.keyInk : root.t.color.onVivid ?? root.t.color.onAccent
                }
            }

            // A gauge: cells, dots or a line.
            Row {
                id: gauge

                readonly property bool cells: root.look === "facade" || root.look === "modulaire" || root.dots
                readonly property int count: cells ? Math.max(0, Math.floor((panel.width - 18 + 2) / 7)) : 1
                x: 9
                y: panel.height - height - 8
                height: root.look === "constellation" ? 2 : 5
                spacing: 2

                Repeater {
                    model: gauge.count

                    Rectangle {
                        required property int index
                        readonly property bool lit: index < gauge.count * 0.6
                        width: gauge.cells ? 5 : panel.width - 18
                        height: gauge.height
                        radius: root.look === "facade" ? 0 : height / 2
                        color: gauge.cells && lit ? (root.look === "modulaire" ? root.t.color.ledOk : root.t.color.accent) : Qt.alpha(root.t.color.ink, 0.16)

                        Rectangle {
                            visible: !gauge.cells
                            width: parent.width * 0.6
                            height: parent.height
                            radius: parent.radius
                            color: root.t.color.accent
                        }
                    }
                }
            }
        }
    }

    // Focused by the keyboard.
    Item {
        anchors.fill: view

        FocusRing {
            control: root
            radius: view.radius + 4
            gap: 8
        }
    }

    ThemedText {
        id: name

        anchors.top: view.bottom
        anchors.topMargin: 9
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: I18n.tr(`theme.${root.themeId}`)
        font.weight: root.selected ? Font.DemiBold : Font.Normal
        color: root.selected ? root.theme.color.ink : root.theme.color.soft
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked()
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
