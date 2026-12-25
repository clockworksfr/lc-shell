pragma Singleton

import QtQuick
import Quickshell

// Modulaire: Eurorack synth panel (brushed aluminium, screws in the
// corners), orange Nixie numerals with a halo, LEDs, Michroma labels.
// docs/themes.md.
// Fonts bundled: Barlow Condensed, Michroma, Nixie One. Extra colors:
// ghost (unlit), nixie (tube glow), lcd / lcdInk (small LCD), glow.
Singleton {
    readonly property var definition: ({
            id: "modulaire",
            name: "Modulaire",
            palettes: {
                dark: {
                    bg: "#141617",
                    surface: "#2B2C2E",
                    surface2: "#1D1E20",
                    surface3: "#111212",
                    ink: "#E9E7E1",
                    soft: "#A9A69E",
                    line: "#14FFFFFF",
                    ghost: "#1AFF8A2A",
                    accent: "#E8742A",
                    onAccent: "#111212",
                    urgent: "#FF6A5C",
                    warn: "#E5C230",
                    ok: "#46C46A",
                    accent2: "#5AA0FF",
                    nixie: "#FF8A2A",
                    lcd: "#1A2410",
                    lcdInk: "#C6F37A",
                    lcdAmber: "#2A1606",
                    lcdAmberInk: "#FFB35A",
                    // LED cells on the plate (the text roles are lighter).
                    ledOk: "#46C46A",
                    ledWarn: "#E5C230",
                    ledUrgent: "#E0443B",
                    // Lit marks and keys: the lamp orange, dark ink on it.
                    vivid: "#E8742A",
                    onVivid: "#111111",
                    glow: "#EEFF8A2A",
                    glass: "#0DFFFFFF",
                    star: "#00000000"
                },
                light: {
                    bg: "#D6D3CC",
                    surface: "#D3D0C8",
                    surface2: "#BCB8AE",
                    surface3: "#A9A59A",
                    ink: "#18181A",
                    soft: "#494741",
                    line: "#40000000",
                    ghost: "#14C95E1A",
                    accent: "#93400C",
                    onAccent: "#FFFFFF",
                    urgent: "#9A1B14",
                    warn: "#5F4C00",
                    ok: "#1B5C30",
                    accent2: "#2F6FB5",
                    nixie: "#E8742A",
                    lcd: "#1A2410",
                    lcdInk: "#C6F37A",
                    lcdAmber: "#2A1606",
                    lcdAmberInk: "#FFB35A",
                    // LED cells on the plate (the text roles are darker).
                    ledOk: "#25803F",
                    ledWarn: "#8A7210",
                    ledUrgent: "#B82A23",
                    // Lit marks and keys: the lamp orange, dark ink on it.
                    vivid: "#E8742A",
                    onVivid: "#111111",
                    glow: "#AAFF8A2A",
                    glass: "#40FFFFFF",
                    star: "#00000000"
                }
            },
            font: {
                family: "Barlow Condensed",
                // Labels and figures; Michroma (wide) names the panels.
                mono: "Barlow Condensed",
                title: "Michroma",
                display: "Nixie One",
                // Small LCD windows (clock, system knobs).
                lcd: "Doto LCD",
                // Smaller text on a screen takes the family (Themes.screenFont).
                screenFrom: 18,
                lyric: "Doto LCD",
                lyricCaps: true,
                displayWeight: 400,
                heroScale: 1,
                sizeS: 13,
                sizeM: 15,
                sizeL: 18,
                sizeXL: 30
            },
            radius: {
                control: 8,
                tile: 3,
                panel: 3,
                card: 3
            },
            border: {
                width: 1
            },
            drawer: {
                // Cards hang straight under their plate (no fillets).
                fillet: 0
            },
            motion: {
                fast: 120,
                base: 180,
                slow: 260,
                duration: 180,
                easing: "OutCubic",
                stagger: 25
            },
            bar: {
                // A centered rack case: dark case, two
                // perforated rails, one aluminium plate per group.
                length: 0.66,
                height: 56,
                verticalWidth: 72,
                caseColor: "#141515",
                rails: true,
                plates: true,
                style: "full",
                floating: false,
                margin: 8,
                radius: 0,
                opacity: 1,
                border: 0,
                padding: 14,
                spacing: 17,
                screenCorners: 0
            },
            style: {
                // The bar's clock in the display font (7 segments / Nixie).
                barClock: "display",
                labelCase: "upper",
                // Statuses as a LED and a silk-screened sigil.
                statusIcons: false,
                statusSigil: "led",
                appIcons: "native",
                workspaces: "sequencer",
                glass: false,
                brushed: true,
                screws: true,
                module: "modulaire",
                // Square covers, 3 px corners (no screws any more).
                cover: "screwed",
                ring: "knob",
                display: "lcd"
            }
        })
}
