import QtQuick
import Quickshell
import qs.i18n
import qs.services
import qs.theme

// Rain within the hour, step by step (the local site's umbrellas, 5–10 min;
// Open-Meteo's quarter hours): one bar per step, as long as the step and as
// tall as the rain (dry: a thin line), the times under it. Matrix: dots.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback

    property color wetColor: theme.color.signal ?? theme.color.accent
    property color dryColor: Qt.alpha(theme.color.ink, 0.25)
    property color labelColor: theme.color.soft
    property string fontFamily: theme.font.family
    property real labelSize: 11

    // How far ahead (ms): the hour, or two on big weather modules.
    property real horizon: 3600 * 1000
    readonly property var steps: Weather.nowcast.filter(q => q.time - Date.now() < horizon)
    readonly property real start: steps.length ? steps[0].time : 0
    // The last step lasts as long as the one before it.
    readonly property real end: steps.length > 1 ? steps[steps.length - 1].time * 2 - steps[steps.length - 2].time : start + 900 * 1000
    readonly property real span: Math.max(1, end - start)
    readonly property real barsHeight: height - labels.height - 3

    readonly property bool dotted: theme.style.module === "matrix"

    // Façade, Modulaire: three cells per step on their screen, lit from the
    // bottom.
    readonly property bool cells: theme.style.module === "facade" || theme.style.module === "modulaire"

    // Constellation: falling stars, longer as it rains harder.
    readonly property bool meteors: theme.style.module === "constellation"

    implicitHeight: 34

    Item {
        id: shower

        visible: root.meteors
        width: parent.width
        height: root.barsHeight
        readonly property int columns: Math.max(1, Math.floor(root.width / 9))

        Repeater {
            model: root.meteors ? shower.columns : 0

            Item {
                id: meteor
                required property int index
                readonly property real at: root.start + (index + 0.5) / shower.columns * root.span
                readonly property int level: root.steps.reduce((l, s) => s.time <= at ? s.level : l, 0)
                // Not all at the same height: a shower, not a chart's edge.
                readonly property real fall: level > 0 ? shower.height * [0, 0.42, 0.68, 0.92][level] * (index % 3 === 1 ? 1 : index % 3 === 2 ? 0.8 : 0.9) : 0

                x: (index + 0.5) / shower.columns * shower.width
                height: shower.height

                Rectangle {
                    visible: meteor.level > 0
                    x: -width / 2
                    anchors.bottom: head.verticalCenter
                    width: 1.5
                    height: meteor.fall
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: Qt.alpha(root.wetColor, 0)
                        }
                        GradientStop {
                            position: 1
                            color: root.wetColor
                        }
                    }
                }

                Rectangle {
                    id: head
                    anchors.bottom: parent.bottom
                    x: -width / 2
                    width: meteor.level > 0 ? 4 : 2
                    height: width
                    radius: width / 2
                    color: meteor.level > 0 ? root.wetColor : root.dryColor
                }
            }
        }
    }

    // Matrix: four rows of dots, 1 / 2 / 3 / 4 lit (dry to heavy).
    Row {
        id: dots

        visible: root.dotted
        height: root.barsHeight
        readonly property real cell: Math.max(4, height / 4)
        readonly property int columns: Math.max(1, Math.floor(root.width / cell))

        Repeater {
            model: root.dotted ? dots.columns : 0

            Column {
                id: dotColumn
                required property int index
                readonly property real at: root.start + (index + 0.5) / dots.columns * root.span
                readonly property int level: root.steps.reduce((l, s) => s.time <= at ? s.level : l, 0)

                Repeater {
                    model: 4

                    Item {
                        required property int index
                        width: root.width / dots.columns
                        height: dots.height / 4

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height) * 0.64
                            height: width
                            radius: width / 2
                            color: 3 - parent.index <= dotColumn.level && dotColumn.level > 0 ? root.wetColor : Qt.alpha(root.theme.color.ink, 3 === parent.index ? 0.3 : 0.1)
                        }
                    }
                }
            }
        }
    }

    Item {
        width: parent.width
        height: root.barsHeight

        Repeater {
            model: root.dotted || root.meteors ? 0 : root.steps

            Rectangle {
                required property var modelData
                required property int index
                readonly property real next: index + 1 < root.steps.length ? root.steps[index + 1].time : root.end

                x: (modelData.time - root.start) / root.span * root.width
                width: Math.max(2, (next - modelData.time) / root.span * root.width - 2)
                // Dry: a thin line; light / moderate / heavy rain: 45 / 75 / 100 %.
                height: modelData.level > 0 ? root.barsHeight * [0, 0.45, 0.75, 1][modelData.level] : 2
                visible: !root.cells
                anchors.bottom: parent.bottom
                radius: Math.min(2, width / 2)
                color: modelData.level > 0 ? root.wetColor : root.dryColor
            }
        }
    }

    Row {
        id: cellRow

        visible: root.cells
        height: root.barsHeight
        spacing: 2
        readonly property int columns: Math.max(1, Math.floor((root.width + 2) / 12))

        Repeater {
            model: root.cells ? cellRow.columns : 0

            Column {
                id: cellColumn
                required property int index
                readonly property real at: root.start + (index + 0.5) / cellRow.columns * root.span
                readonly property int level: root.steps.reduce((l, s) => s.time <= at ? s.level : l, 0)
                spacing: 2

                Repeater {
                    model: 3

                    Rectangle {
                        required property int index
                        width: (root.width + 2) / cellRow.columns - 2
                        height: (cellRow.height - 4) / 3
                        radius: 1
                        color: 3 - index <= cellColumn.level ? root.wetColor : Qt.alpha(root.wetColor, 0.1)
                    }
                }
            }
        }
    }

    // Start, middle, end.
    Item {
        id: labels

        anchors.bottom: parent.bottom
        width: parent.width
        height: startLabel.implicitHeight

        ThemedText {
            id: startLabel
            text: root.start ? I18n.locale.toString(new Date(root.start), "HH:mm") : ""
            font.family: root.fontFamily
            font.pixelSize: root.labelSize
            font.features: ({ "tnum": 1 })
            color: root.labelColor
        }

        ThemedText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.width > 160
            text: root.start ? I18n.locale.toString(new Date(root.start + root.span / 2), "HH:mm") : ""
            font.family: root.fontFamily
            font.pixelSize: root.labelSize
            font.features: ({ "tnum": 1 })
            color: root.labelColor
        }

        ThemedText {
            anchors.right: parent.right
            text: root.start ? I18n.locale.toString(new Date(root.end), "HH:mm") : ""
            font.family: root.fontFamily
            font.pixelSize: root.labelSize
            font.features: ({ "tnum": 1 })
            color: root.labelColor
        }
    }
}
