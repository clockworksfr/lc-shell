import QtQuick
import Quickshell
import qs.components
import qs.i18n
import qs.services
import qs.theme

// Bar of normal screens: look, for all normal screens (mode defaults) or
// one screen (its profile overrides them). Widgets are arranged in the
// bar's edit mode ("Edit the bar").
Column {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    // "" = all normal screens, else a screen name.
    property string target: ""
    readonly property var normalScreens: Quickshell.screens.filter(s => (Config.forScreen(s).mode ?? "normal") === "normal")
    readonly property ShellScreen targetScreen: target ? (Quickshell.screens.find(s => s.name === target) ?? null) : null
    readonly property var modeBar: Config.get("modes.normal.bar") ?? {}
    readonly property var barTheme: Themes.resolve((targetScreen ? Config.forScreen(targetScreen).theme : null) ?? Themes.themeFor("normal"), false, "normal")
    readonly property var screenBar: {
        if (!targetScreen)
            return {};
        const bar = Config.profileFor(targetScreen).bar;
        return bar && typeof bar === "object" ? bar : {};
    }
    readonly property var look: Themes.barLook(barTheme, targetScreen ? (Config.forScreen(targetScreen).bar ?? modeBar) : modeBar)
    readonly property bool framed: typeof look.frame === "object" ? !!look.frame?.enabled : !!look.frame
    // What the settings change for this theme (the position is common to
    // every theme).
    readonly property var lookKeys: ["style", "floating", "opacity", "length", "frame"]
    readonly property var ownBar: targetScreen ? screenBar : modeBar
    readonly property bool changed: lookKeys.some(key => ownBar[key] !== undefined || (ownBar.themes ?? {})[barTheme.id]?.[key] !== undefined)

    // Orientations the bar takes: length choices fit all of them.
    readonly property var orientations: {
        const positions = targetScreen ? [look.position ?? "top"] : [look.position ?? "top", ...(Config.get("screens") ?? []).map(s => s.bar?.position).filter(p => !!p)];
        return [...new Set(positions.map(p => p === "left" || p === "right" ? "vertical" : "horizontal"))];
    }

    function saveBar(bar: var, text: string, group: string): void {
        const change = () => {
            if (targetScreen)
                Config.setScreen(targetScreen, "bar", Object.keys(bar).length > 0 ? bar : undefined);
            else
                Config.set("modes.normal.bar", bar);
        };
        Settings.track([targetScreen ? "screens" : "modes.normal.bar"], text, change, group);
    }

    // User settings only: the defaults are merged under them.
    function userBar(): var {
        return JSON.parse(JSON.stringify(targetScreen ? screenBar : (Config.user.modes?.normal?.bar ?? {})));
    }

    function setLook(key: string, value: var): void {
        const bar = userBar();
        if (key === "position") {
            bar.position = value;
        } else {
            bar.themes = bar.themes ?? {};
            bar.themes[barTheme.id] = Object.assign({}, bar.themes[barTheme.id] ?? {}, { [key]: value });
        }
        // One undo for the whole slide of the opacity.
        saveBar(bar, I18n.tr("settings.undoBar"), key === "opacity" ? "opacity" : "");
    }

    // Back to the theme's own look: this theme's values and older ones made
    // for every theme.
    function resetLook(): void {
        const bar = userBar();
        for (const key of lookKeys)
            delete bar[key];
        if (bar.themes) {
            delete bar.themes[barTheme.id];
            if (Object.keys(bar.themes).length === 0)
                delete bar.themes;
        }
        saveBar(bar, I18n.tr("settings.undoBarReset"), "");
    }

    spacing: theme.space.s

    Section {
        title: I18n.tr("settings.barTarget")

        Field {
            label: I18n.tr("settings.barTargetLabel")
            hint: root.target ? I18n.tr("settings.barTargetScreenHint") : I18n.tr("settings.barTargetAllHint")
            Choice {
                model: [{ value: "", label: I18n.tr("settings.barTargetAll") }, ...root.normalScreens.map(s => ({ value: s.name, label: s.model || s.name }))]
                value: root.target
                onPicked: value => root.target = value
            }
        }

        Field {
            label: I18n.tr("settings.barWidgets")
            hint: I18n.tr("settings.barWidgetsHint")
            Button {
                primary: true
                icon: "edit"
                text: I18n.tr("bar.menu.edit")
                onClicked: {
                    Settings.opened = false;
                    ShellState.editing = true;
                }
            }
        }
    }

    Section {
        title: I18n.tr("settings.barLook")

        Field {
            label: I18n.tr("settings.barOfTheme", { theme: I18n.tr(`theme.${root.barTheme.id}`) })
            hint: I18n.tr(root.changed ? "settings.barOfThemeChanged" : "settings.barOfThemeHint")
            Button {
                visible: root.changed
                text: I18n.tr("settings.barReset")
                onClicked: root.resetLook()
            }
        }

        // First: a framed bar never floats.
        Field {
            label: I18n.tr("settings.frame")
            hint: I18n.tr("settings.frameHint")
            Switch {
                width: 60
                checked: root.framed
                onToggled: root.setLook("frame", !checked)
            }
        }

        Field {
            label: I18n.tr("settings.barStyle")
            Choice {
                model: [{ value: "islands", label: I18n.tr("settings.barStyle.islands") }, { value: "full", label: I18n.tr("settings.barStyle.full") }]
                value: root.look.style
                onPicked: value => root.setLook("style", value)
            }
        }

        Field {
            visible: !root.framed
            label: I18n.tr("settings.barFloating")
            Switch {
                width: 60
                checked: !!root.look.floating
                onToggled: root.setLook("floating", !checked)
            }
        }

        Field {
            // A metal case (Façade) is always opaque.
            visible: !root.barTheme.color.caseTop
            label: I18n.tr("settings.barOpacity")
            hint: I18n.percent(root.look.opacity ?? 1)
            Slider {
                width: 220
                from: 0.4
                to: 1
                value: root.look.opacity ?? 1
                onMoved: value => root.setLook("opacity", Math.round(value * 100) / 100)
            }
        }

        Field {
            label: I18n.tr("settings.barLength")
            hint: I18n.tr("settings.barLengthHint")
            Choice {
                // Lengths that fit the bar's orientation.
                model: (root.orientations.length > 1 ? [0, 0.66, 800, 1200, 1600, 2560, 3200] : root.orientations[0] === "vertical" ? [0, 0.66, 800, 1200, 1600] : [0, 0.66, 1600, 2560, 3200]).map(v => ({ value: v, label: v >= 1 ? `${v} px` : v ? I18n.percent(v) : I18n.tr("settings.fullWidth") }))
                value: root.look.length ?? 0
                onPicked: value => root.setLook("length", value)
            }
        }

        Field {
            label: I18n.tr("settings.barPosition")
            Choice {
                model: ["top", "bottom", "left", "right"].map(v => ({ value: v, label: I18n.tr(`settings.edge.${v}`) }))
                value: root.look.position ?? "top"
                onPicked: value => root.setLook("position", value)
            }
        }
    }

}
