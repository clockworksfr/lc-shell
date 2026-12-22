import QtQuick
import Quickshell
import qs.components
import qs.i18n
import qs.theme

// Accent color of a theme: the theme's own, a few colors, or any (a
// saturation / value square, a hue strip, a hex field). Applied live.
Field {
    id: root

    required property string themeId

    readonly property string current: Themes.accentOf(themeId)
    readonly property string own: Themes.definitions[themeId].palettes[Themes.variant].accent
    readonly property var presets: ["#E5323A", "#E8742A", "#E3B341", "#5FD0A8", "#4FB3E8", "#7C8CFF", "#B57BFF", "#F2A7D8"]
    readonly property bool custom: !!current && !presets.some(p => p.toLowerCase() === current.toLowerCase())
    property bool open: false

    function choose(accent: string): void {
        Settings.track([`appearance.accents.${themeId}`], I18n.tr("settings.undoAccent"), () => Themes.setAccent(themeId, accent), `accent:${themeId}`);
    }

    component Swatch: Item {
        id: swatch

        property color fill
        property bool selected
        property string name
        signal tapped

        width: Math.max(30, root.theme.hit)
        height: width
        activeFocusOnTab: true
        Keys.onSpacePressed: tapped()
        Keys.onReturnPressed: tapped()
        Accessible.onPressAction: tapped()
        Accessible.role: Accessible.RadioButton
        Accessible.name: name
        Accessible.checked: selected

        Rectangle {
            anchors.centerIn: parent
            width: 30
            height: 30
            radius: 15
            color: "transparent"
            border.width: swatch.selected ? 2 : 0
            border.color: root.theme.color.ink
        }

        Rectangle {
            anchors.centerIn: parent
            width: 22
            height: 22
            radius: 11
            color: swatch.fill
            border.width: 1
            border.color: root.theme.color.line
        }

        FocusRing {
            radius: 15
            gap: 1
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: swatch.tapped()
        }
    }

    Column {
        spacing: root.theme.space.s

        Row {
            spacing: 4

            Swatch {
                fill: root.own
                selected: !root.current
                name: I18n.tr("settings.accentTheme")
                onTapped: root.choose("")
            }

            Repeater {
                model: root.presets

                Swatch {
                    required property string modelData
                    fill: modelData
                    selected: modelData.toLowerCase() === root.current.toLowerCase()
                    name: modelData
                    onTapped: root.choose(modelData)
                }
            }

            // Any color: opens the picker.
            Swatch {
                fill: root.custom ? root.current : root.theme.color.surface3
                selected: root.custom
                name: I18n.tr("settings.accentCustom")
                onTapped: root.open = !root.open

                Icon {
                    anchors.centerIn: parent
                    name: "edit"
                    size: 14
                    color: root.custom && Themes.contrast(root.current, "#FFFFFF") < 3 ? "#0B0B0B" : root.custom ? "#FFFFFF" : root.theme.color.ink
                }
            }
        }

        Column {
            id: picker

            property real hue: 0
            property real sat: 0
            property real val: 1
            readonly property bool dragging: square.pressed || strip.pressed

            function load(): void {
                const c = Qt.color(root.current || root.own);
                if (c.hsvHue >= 0)
                    hue = c.hsvHue;
                sat = c.hsvSaturation;
                val = c.hsvValue;
            }
            function apply(): void {
                root.choose(Themes.hex(Qt.hsva(hue, sat, val, 1)));
            }

            visible: root.open
            spacing: root.theme.space.s
            onVisibleChanged: if (visible) load()

            Connections {
                target: root
                function onCurrentChanged(): void {
                    if (!picker.dragging && !live.running)
                        picker.load();
                }
            }

            // Live while dragging, without a theme rebuild per pixel.
            Timer {
                id: live
                interval: 80
                onTriggered: picker.apply()
            }

            Rectangle {
                width: 300
                height: 130
                color: Qt.hsva(picker.hue, 1, 1, 1)

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0
                            color: "#FFFFFFFF"
                        }
                        GradientStop {
                            position: 1
                            color: "#00FFFFFF"
                        }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: "#00000000"
                        }
                        GradientStop {
                            position: 1
                            color: "#FF000000"
                        }
                    }
                }
                Rectangle {
                    x: picker.sat * parent.width - 8
                    y: (1 - picker.val) * parent.height - 8
                    width: 16
                    height: 16
                    radius: 8
                    color: Qt.hsva(picker.hue, picker.sat, picker.val, 1)
                    border.width: 2
                    border.color: picker.val > 0.6 && picker.sat < 0.5 ? "#0B0B0B" : "#FFFFFF"
                }
                MouseArea {
                    id: square
                    anchors.fill: parent
                    preventStealing: true
                    cursorShape: Qt.CrossCursor
                    function pick(mouse: var): void {
                        picker.sat = Math.max(0, Math.min(1, mouse.x / width));
                        picker.val = 1 - Math.max(0, Math.min(1, mouse.y / height));
                        if (!live.running)
                            live.start();
                    }
                    onPressed: mouse => pick(mouse)
                    onPositionChanged: mouse => pick(mouse)
                }
            }

            Rectangle {
                width: 300
                height: 18
                radius: 9
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#FF0000" }
                    GradientStop { position: 1 / 6; color: "#FFFF00" }
                    GradientStop { position: 2 / 6; color: "#00FF00" }
                    GradientStop { position: 3 / 6; color: "#00FFFF" }
                    GradientStop { position: 4 / 6; color: "#0000FF" }
                    GradientStop { position: 5 / 6; color: "#FF00FF" }
                    GradientStop { position: 1; color: "#FF0000" }
                }

                Rectangle {
                    x: picker.hue * (parent.width - width)
                    width: 18
                    height: 18
                    radius: 9
                    color: Qt.hsva(picker.hue, 1, 1, 1)
                    border.width: 2
                    border.color: "#FFFFFF"
                }
                MouseArea {
                    id: strip
                    anchors.fill: parent
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    function pick(mouse: var): void {
                        picker.hue = Math.max(0, Math.min(0.999, mouse.x / width));
                        if (!live.running)
                            live.start();
                    }
                    onPressed: mouse => pick(mouse)
                    onPositionChanged: mouse => pick(mouse)
                }
            }

            TextField {
                id: hexField
                implicitWidth: 120
                text: root.current || root.own
                placeholder: "#E5323A"
                onEdited: invalid = false
                onCommitted: text => {
                    const value = /^#?([0-9a-f]{6})$/i.exec(text.trim());
                    invalid = !value;
                    if (value)
                        root.choose(`#${value[1]}`);
                }
            }
        }
    }
}
