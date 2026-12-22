import QtQuick
import QtQuick.Effects
import Quickshell
import qs.theme

// A display window inside a module (style.display): "vfd" (black glass,
// static scanlines, phosphor ink), "lcd" (green or amber LCD, dark ink),
// "none" (no window: children sit on the panel). Children read `ink`.
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    // false: no window here, whatever the theme (children sit on the panel).
    property bool screen: true
    readonly property string kind: screen ? (theme.style.display ?? "none") : "none"
    // LCD tint: "green" (system, weather) or "amber" (player, lyrics).
    property string tint: "green"
    readonly property color ink: kind === "lcd" ? (tint === "amber" ? (theme.color.lcdAmberInk ?? "#2A1A05") : (theme.color.lcdInk ?? "#1A2410")) : kind === "vfd" ? (theme.color.vfd ?? theme.color.ink) : theme.color.ink
    readonly property color soft: kind === "lcd" || (kind === "vfd" && !!theme.color.vfd) ? Qt.alpha(ink, 0.6) : theme.color.soft
    readonly property real inset: kind === "none" ? 0 : 10
    // Text inside a display: the theme's screen font (square dots), upper
    // case; outside one, the theme's text (or lyric) font.
    readonly property string textFont: kind === "none" ? (theme.font.lyric ?? theme.font.family) : (theme.font.lcd ?? theme.font.mono)
    readonly property int caps: kind === "none" || !theme.font.lyricCaps ? Font.MixedCase : Font.AllUppercase
    // VFD phosphor and both LCDs (dark screens, luminous ink) glow.
    readonly property bool glows: (kind === "vfd" && Qt.color(theme.color.glow ?? "#00000000").a > 0) || kind === "lcd"
    function screenText(text: string): string {
        return kind === "none" && !theme.font.lyric ? text : Themes.screenText(theme, text);
    }
    default property alias content: inner.data

    Rectangle {
        anchors.fill: parent
        visible: root.kind !== "none"
        radius: 4
        color: root.kind === "lcd" ? (root.tint === "amber" ? (root.theme.color.lcdAmber ?? "#2A1606") : (root.theme.color.lcd ?? "#1A2410")) : (root.theme.color.screen ?? "#030505")
        // LCD: no frame line, a soft inner shadow instead (below).
        border.width: root.kind === "lcd" ? 0 : root.kind === "vfd" && root.theme.variant === "light" ? 1 : 2
        border.color: root.kind === "vfd" ? (root.theme.color.screenEdge ?? Qt.alpha("black", 0.6)) : Qt.alpha("black", 0.6)

        // LCD inner shadow (inset 0 0 10px #000), in three rings.
        Repeater {
            model: root.kind === "lcd" ? 3 : 0

            Rectangle {
                required property int index
                anchors.fill: parent
                anchors.margins: index * 2
                radius: Math.max(0, 4 - index)
                color: "transparent"
                border.width: 2
                border.color: Qt.alpha("black", [0.55, 0.3, 0.12][index])
            }
        }

        // Static scanlines (VFD).
        Canvas {
            anchors.fill: parent
            anchors.margins: 2
            // Scanlines on the dark glass only.
            visible: root.kind === "vfd" && !!root.theme.style.scanlines && root.theme.variant !== "light"
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.fillStyle = "rgba(255,255,255,0.035)";
                for (let y = 0; y < height; y += 3)
                    ctx.fillRect(0, y, width, 1);
            }
        }
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.inset

        layer.enabled: root.glows
        layer.effect: MultiEffect {
            autoPaddingEnabled: true
            shadowEnabled: true
            shadowColor: root.kind === "vfd" ? (root.theme.color.glow ?? "transparent") : root.tint === "amber" ? "#AAFF8A2A" : "#99C6F37A"
            shadowBlur: root.kind === "vfd" ? 0.5 : 0.65
            blurMax: 18
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
        }
    }
}
