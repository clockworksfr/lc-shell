import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.theme

// Frame drawing: the screen minus a rounded inner rectangle (even-odd
// fill), plus an optional line along the inner edge. On the bottom layer:
// under windows, above the wallpaper, so the bar's content (top layer)
// stays on top of it. Click-through. Space is reserved by the bar and by
// FrameEdge surfaces, not here.
PanelWindow {
    id: win

    property var theme: Themes.fallback
    // { top, bottom, left, right } in px.
    property var sides: ({ top: 0, bottom: 0, left: 0, right: 0 })
    property int innerRadius: 18
    property int outline: 0
    property real fillOpacity: 1

    // The bar's edge, the thickness of its side beside the notches, and the
    // thick parts [{ start, end }] along it (Bar.notches; null = all).
    property string barEdge: "top"
    property int barSide: 0
    property var notches: null

    readonly property real x0: sides.left
    readonly property real y0: sides.top
    readonly property real x1: width - sides.right
    readonly property real y1: height - sides.bottom
    readonly property real r: Math.max(0, Math.min(innerRadius, (x1 - x0) / 2, (y1 - y0) / 2))

    // Inside of the frame, clockwise from the bar's side: written as if the
    // bar was on top (u along it, v away from it), then turned to its edge.
    // [{ u, v, r }], r = the corner's rounding.
    readonly property var corners: {
        const vertical = barEdge === "left" || barEdge === "right";
        const u0 = vertical ? y0 : x0;
        const u1 = vertical ? y1 : x1;
        const thick = sides[barEdge] ?? 0;
        const far = (vertical ? width : height) - (sides[{ top: "bottom", bottom: "top", left: "right", right: "left" }[barEdge]] ?? 0);
        const thin = Math.min(barSide, thick);
        const n = (thick - thin) / 2;
        const out = [];
        if (!notches || n <= 0) {
            out.push({ u: u0, v: thick, r: r }, { u: u1, v: thick, r: r });
        } else {
            // Too close to a side or to each other: one notch.
            const list = [];
            for (const it of [...notches].sort((a, b) => a.start - b.start)) {
                const start = it.start < u0 + r + n ? u0 : it.start;
                const end = it.end > u1 - r - n ? u1 : it.end;
                const last = list[list.length - 1];
                if (last && start < last.end + 2 * n)
                    last.end = Math.max(last.end, end);
                else
                    list.push({ start: start, end: end });
            }
            if (!list.length || list[0].start > u0)
                out.push({ u: u0, v: thin, r: r });
            for (const it of list) {
                if (it.start <= u0)
                    out.push({ u: u0, v: thick, r: r });
                else
                    out.push({ u: it.start, v: thin, r: n }, { u: it.start, v: thick, r: n });
                if (it.end >= u1)
                    out.push({ u: u1, v: thick, r: r });
                else
                    out.push({ u: it.end, v: thick, r: n }, { u: it.end, v: thin, r: n });
            }
            if (!list.length || list[list.length - 1].end < u1)
                out.push({ u: u1, v: thin, r: r });
        }
        out.push({ u: u1, v: far, r: r }, { u: u0, v: far, r: r });
        const place = { top: p => [p.u, p.v], bottom: p => [p.u, height - p.v], left: p => [p.v, p.u], right: p => [width - p.v, p.u] }[barEdge];
        return out.map(p => ({ x: place(p)[0], y: place(p)[1], r: p.r }));
    }

    readonly property string innerPath: {
        const p = corners;
        let path = "";
        for (let i = 0; i < p.length; i++) {
            const a = p[(i + p.length - 1) % p.length], b = p[i], c = p[(i + 1) % p.length];
            const ax = Math.sign(b.x - a.x), ay = Math.sign(b.y - a.y);
            const cx = Math.sign(c.x - b.x), cy = Math.sign(c.y - b.y);
            path += `${path ? "L" : "M"} ${b.x - ax * b.r} ${b.y - ay * b.r} A ${b.r} ${b.r} 0 0 ${ax * cy - ay * cx > 0 ? 1 : 0} ${b.x + cx * b.r} ${b.y + cy * b.r} `;
        }
        return path + "Z";
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "lc-frame"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillRule: ShapePath.OddEvenFill
            // The bar's case color where the theme has one (Modulaire).
            fillColor: Qt.alpha(win.theme.color.caseFlat ?? (win.theme.bar?.caseColor || win.theme.color.surface), win.fillOpacity)
            strokeWidth: -1
            PathSvg {
                path: `M 0 0 H ${win.width} V ${win.height} H 0 Z ${win.innerPath}`
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: win.outline > 0 ? (win.theme.color.caseEdge ?? win.theme.color.line) : "transparent"
            strokeWidth: win.outline
            PathSvg {
                path: win.innerPath
            }
        }
    }
}
