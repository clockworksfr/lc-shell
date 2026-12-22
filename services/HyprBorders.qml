pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.theme

// Hyprland's window borders follow the theme of the normal screens: active
// = the theme's window color (see `active`), inactive = its line color;
// groups alike. Applied at start, on
// every theme / light-dark change and after each Hyprland config reload
// (which brings back the static colors of ~/.config/hypr). Off in Settings ›
// Appearance: Hyprland's own colors come back (config reload).
Singleton {
    id: root

    readonly property bool enabled: Config.get("appearance.windowBorders") ?? true
    // "theme" (the theme's own accent, white in Matrix) | "accent" (the one
    // chosen by the user: loud around every window, so not the default).
    readonly property string source: Config.get("appearance.windowBorderColor") ?? "theme"

    // Border color of a focused window in a resolved palette.
    function active(c: var): var {
        return source === "accent" ? c.accent : c.windowBorder ?? c.themeAccent ?? c.accent;
    }

    readonly property var colors: {
        const c = Themes.resolve(Themes.themeFor("normal"), false, "normal").color;
        return {
            active: active(c),
            inactive: c.windowBorderInactive ?? c.line
        };
    }

    // "#AARRGGBB" / "#RRGGBB" → Hyprland's rgba(rrggbbaa).
    function hypr(value: var): string {
        const c = Qt.color(value);
        const h = x => Math.round(x * 255).toString(16).padStart(2, "0");
        return `rgba(${h(c.r)}${h(c.g)}${h(c.b)}${h(c.a)})`;
    }

    // Hyprland's border width (general:border_size), for the shell's own
    // windows (WindowBorder).
    property int borderSize: 3

    function apply(): void {
        sizeReader.running = true;
        if (!enabled)
            return;
        const a = hypr(colors.active), i = hypr(colors.inactive);
        const lua = `hl.config({ general = { col = { active_border = "${a}", inactive_border = "${i}" } }, group = { col = { border_active = "${a}", border_inactive = "${i}" }, groupbar = { col = { active = "${a}", inactive = "${i}" } } } })`;
        run.command = ["hyprctl", "eval", lua];
        run.running = true;
    }

    onColorsChanged: debounce.restart()
    onEnabledChanged: {
        if (enabled) {
            debounce.restart();
        } else {
            run.command = ["hyprctl", "reload", "config-only"];
            run.running = true;
        }
    }
    Component.onCompleted: debounce.restart()

    Timer {
        id: debounce
        interval: 60
        onTriggered: root.apply()
    }

    Process {
        id: run
    }

    Connections {
        target: Hyprland

        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "configreloaded")
                debounce.restart();
        }
    }

    Process {
        id: sizeReader
        command: ["hyprctl", "getoption", "general:border_size", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.borderSize = Math.max(1, JSON.parse(text).int ?? 3);
                } catch (e) {}
            }
        }
    }
}
