import QtQuick
import Quickshell
import qs.theme

// The moon as it is tonight: the lit part of its disc (Sun.moon, computed
// locally), mirrored in the southern hemisphere.
Canvas {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    property real phase: Sun.moon
    // Its own color: an ink disc on white would read as a new moon.
    property color lit: theme.color.moon ?? theme.color.ink
    property color unlit: Qt.alpha(theme.color.ink, 0.16)

    implicitWidth: 18
    implicitHeight: width

    onPhaseChanged: requestPaint()
    onLitChanged: requestPaint()
    onUnlitChanged: requestPaint()
    onWidthChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const c = width / 2, r = c - 0.5;
        ctx.fillStyle = unlit;
        ctx.beginPath();
        ctx.arc(c, c, r, 0, Math.PI * 2);
        ctx.fill();
        // Waxing: lit on the right (north). The terminator is half an ellipse.
        const waxing = phase < 0.5;
        const side = waxing !== Sun.southern ? 1 : -1;
        const edge = Math.cos(phase * 2 * Math.PI);
        ctx.fillStyle = lit;
        ctx.beginPath();
        const steps = 24;
        for (let i = 0; i <= steps; i++) {
            const a = -Math.PI / 2 + Math.PI * i / steps;
            ctx.lineTo(c + side * Math.cos(a) * r, c + Math.sin(a) * r);
        }
        for (let i = steps; i >= 0; i--) {
            const a = -Math.PI / 2 + Math.PI * i / steps;
            ctx.lineTo(c + side * edge * Math.cos(a) * r, c + Math.sin(a) * r);
        }
        ctx.closePath();
        ctx.fill();
    }
}
