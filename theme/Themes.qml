pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.theme.defs

// Theme registry, light/dark variant and its schedule.
//
// Each screen gets its own resolved theme (see ScreenScope): the theme of
// its mode ("normal" / "modules"), unless its profile names one.
// Choices (IPC, settings app) are written to the user settings
// (Config.set), like any other setting.
Singleton {
    id: root

    readonly property var definitions: ({
            classic: Classic.definition,
            constellation: Constellation.definition,
            facade: Facade.definition,
            modulaire: Modulaire.definition,
            matrix: Matrix.definition
        })

    // "dark" | "light" | "auto" (follows appearance.schedule).
    readonly property string variantMode: Config.appearance.variant ?? "dark"
    property string scheduledVariant: "dark"
    readonly property string variant: variantMode === "auto" ? scheduledVariant : variantMode

    // Theme of surfaces that aren't Quickshell windows (QsWindow.window is
    // null there: the session lock's surfaces) and of windows before their
    // screen's theme is set: the normal screens' theme.
    readonly property var fallback: resolve(themeFor("normal"), false, "normal")

    function themeFor(mode: string): string {
        const id = (Config.appearance.themes ?? {})[mode] ?? "classic";
        return definitions[id] ? id : "classic";
    }

    // `mode` "modules" + touch: dashboard targets (72) instead of 48.
    // `screenVariant`: a screen profile's own "dark" / "light", over the
    // global one.
    function resolve(id: string, touch: bool, mode: string, screenVariant): var {
        const definition = definitions[id] ?? definitions.classic;
        const merged = deepMerge(Base.definition, definition);
        const v = screenVariant === "dark" || screenVariant === "light" ? screenVariant : variant;
        return {
            id: definition.id,
            name: definition.name,
            variant: v,
            touch: touch,
            color: withAccent(definition.id, merged.palettes[v]),
            font: merged.font,
            space: merged.space,
            radius: merged.radius,
            border: merged.border,
            motion: merged.motion,
            drawer: merged.drawer,
            hit: touch ? (mode === "modules" ? merged.hit.modules : merged.hit.touch) : merged.hit.pointer,
            bar: merged.bar,
            style: merged.style
        };
    }

    // The user's accent of a theme ("" = the theme's own). Only themes whose
    // identity isn't their accent offer it (style.customAccent).
    function accentOf(id: string): string {
        const accent = (Config.appearance.accents ?? {})[id] ?? "";
        return definitions[id]?.style?.customAccent && /^#[0-9a-f]{6}$/i.test(accent) ? accent : "";
    }

    function setAccent(id: string, accent: string): void {
        Config.set(`appearance.accents.${id}`, accent || undefined);
    }

    // A palette with the user's accent: kept legible on the variant's
    // surface, with the roles that follow it. Alerts keep their red.
    function withAccent(id: string, palette: var): var {
        const chosen = accentOf(id);
        if (!chosen)
            return palette;
        const accent = legible(Qt.color(chosen), Qt.color(palette.surface));
        const out = Object.assign({}, palette, { accent: hex(accent), themeAccent: palette.accent });
        out.onAccent = contrast(accent, Qt.color("#0B0B0B")) >= contrast(accent, Qt.color("#FFFFFF")) ? "#0B0B0B" : "#FFFFFF";
        if (palette.signal)
            out.signal = out.accent;
        if (id === "classic")
            out.accent2 = out.accent;
        // Constellation: the gradients' second color, up to 60° toward pink
        // (violet for a pink accent), as its own blue goes to pink.
        if (id === "constellation") {
            const hue = Math.max(0, accent.hslHue) * 360;
            const toPink = (320 - hue + 540) % 360 - 180;
            const shift = Math.abs(toPink) < 25 ? -60 : Math.max(-60, Math.min(60, toPink));
            const second = Qt.hsla(((hue + shift + 360) % 360) / 360, accent.hslSaturation, accent.hslLightness, 1);
            out.accent2 = hex(legible(second, Qt.color(palette.surface)));
            out.series1 = out.accent;
            out.series2 = out.accent2;
        }
        return out;
    }

    function hex(c: color): string {
        const part = v => Math.round(v * 255).toString(16).padStart(2, "0");
        return `#${part(c.r)}${part(c.g)}${part(c.b)}`;
    }

    // WCAG contrast ratio.
    function contrast(a: color, b: color): real {
        const linear = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        const luminance = c => 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b);
        const la = luminance(a);
        const lb = luminance(b);
        return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
    }

    // The color, lightened or darkened until it reads on `surface` (4.5:1);
    // its hue doesn't change.
    function legible(c: color, surface: color): color {
        const step = contrast(surface, Qt.color("#FFFFFF")) > contrast(surface, Qt.color("#000000")) ? 0.02 : -0.02;
        const hue = Math.max(0, c.hslHue);
        const saturation = c.hslSaturation;
        let lightness = c.hslLightness;
        let out = c;
        for (let i = 0; i < 50 && contrast(out, surface) < 4.5; i++) {
            lightness = Math.max(0, Math.min(1, lightness + step));
            out = Qt.hsla(hue, saturation, lightness, 1);
        }
        return out;
    }

    // Bar look: the theme's, then the settings (zones and look common to
    // every theme), then those made for this theme (`themes.<id>`).
    function barLook(theme: var, config: var): var {
        const out = Object.assign({}, theme.bar, config ?? {}, (config?.themes ?? {})[theme.id] ?? {});
        delete out.themes;
        return out;
    }

    // Text for the theme's screen font: segments have no accented letters
    // (each would fall back to another font), so they are written plain.
    // Its spaces are a fifth of an em: three of them part the words.
    // `px`: the text's size; too small for segments, it stays as it is.
    function screenText(theme: var, text: string, px = 100): string {
        return theme.font.segments && px >= segmentsFrom ? text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/ /g, "   ") : text;
    }
    // Segment letters read from this size; smaller text on a screen takes
    // the theme's plain family.
    readonly property int segmentsFrom: 18
    function screenFont(theme: var, family: string, px: real): string {
        return theme.font.segments && family === theme.font.lcd && px < segmentsFrom ? theme.font.family : family;
    }

    function deepMerge(base: var, over: var): var {
        const out = Object.assign({}, base);
        for (const key in over) {
            const a = base[key];
            const b = over[key];
            const bothObjects = a && b && typeof a === "object" && typeof b === "object" && !Array.isArray(a) && !Array.isArray(b);
            out[key] = bothObjects ? deepMerge(a, b) : b;
        }
        return out;
    }

    // --- Runtime changes ---

    function setTheme(mode: string, id: string): bool {
        if (!definitions[id])
            return false;
        Config.set(`appearance.themes.${mode}`, id);
        return true;
    }

    function setVariant(mode: string): bool {
        if (!["dark", "light", "auto"].includes(mode))
            return false;
        Config.set("appearance.variant", mode);
        return true;
    }

    // Flips the current look and leaves automatic mode.
    function toggleVariant(): void {
        setVariant(variant === "dark" ? "light" : "dark");
    }

    // The theme after the normal screens' one, in definition order.
    function nextThemeId(): string {
        const ids = Object.keys(definitions);
        return ids[(ids.indexOf(themeFor("normal")) + 1) % ids.length];
    }

    // Moves both modes (normal screens and dashboards) to the next theme.
    function nextTheme(): void {
        const id = nextThemeId();
        setTheme("normal", id);
        setTheme("modules", id);
    }

    // --- Schedule ---

    // appearance.schedule:
    //   { "type": "time", "light": "07:30", "dark": "19:30" }
    //   { "type": "sun", "latitude": 48.85, "longitude": 2.35 }
    function updateSchedule(): void {
        const schedule = Config.appearance.schedule ?? {};
        const now = new Date();
        let light;

        if (schedule.type === "sun" && schedule.latitude !== undefined && schedule.longitude !== undefined) {
            const sun = Sun.times(now, schedule.latitude, schedule.longitude);
            light = sun.polar ? sun.polar === "day" : now >= sun.sunrise && now < sun.sunset;
        } else {
            const minutes = text => {
                const [h, m] = (text ?? "").split(":").map(Number);
                return h * 60 + (m || 0);
            };
            const current = now.getHours() * 60 + now.getMinutes();
            const start = minutes(schedule.light ?? "07:30");
            const end = minutes(schedule.dark ?? "19:30");
            light = start <= end ? current >= start && current < end : current >= start || current < end;
        }
        scheduledVariant = light ? "light" : "dark";
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.updateSchedule()
    }

    Connections {
        target: Config

        function onAppearanceChanged(): void {
            root.updateSchedule();
        }
    }
}
