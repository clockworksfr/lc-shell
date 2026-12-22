import QtQuick
import Quickshell
import qs.components
import qs.i18n
import qs.services
import qs.theme

// The theme (gallery; the same everywhere, or one for the screens and one
// for the dashboards), light/dark and its schedule, the accent.
Column {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    readonly property var schedule: Config.appearance.schedule ?? {}

    spacing: theme.space.s

    // What the gallery sets: both, the normal screens or the dashboards.
    property bool linked: Themes.themeFor("normal") === Themes.themeFor("modules")
    property string part: "normal"

    function pick(id: string): void {
        const paths = linked ? ["appearance.themes.normal", "appearance.themes.modules"] : [`appearance.themes.${part}`];
        Settings.track(paths, I18n.tr("settings.undoTheme", { theme: I18n.tr(`theme.${id}`) }), () => {
            for (const path of paths)
                Themes.setTheme(path.split(".").pop(), id);
        });
    }

    Section {
        title: I18n.tr("settings.themes")

        Grid {
            id: gallery

            width: parent.width
            columns: Math.max(2, Math.min(5, Math.floor((width + columnSpacing) / (168 + columnSpacing))))
            columnSpacing: 18
            rowSpacing: 16
            topPadding: 6
            leftPadding: 4
            rightPadding: 4

            Repeater {
                model: Object.keys(Themes.definitions)

                ThemePreview {
                    required property string modelData
                    themeId: modelData
                    width: (gallery.width - 8 - (gallery.columns - 1) * gallery.columnSpacing) / gallery.columns
                    selected: Themes.themeFor(root.linked ? "normal" : root.part) === modelData
                    onPicked: root.pick(modelData)
                }
            }
        }

        Field {
            label: I18n.tr("settings.themeLinked")
            hint: I18n.tr("settings.themeLinkedHint")
            Switch {
                width: 60
                checked: root.linked
                onToggled: {
                    if (root.linked) {
                        root.linked = false;
                        return;
                    }
                    root.linked = true;
                    root.pick(Themes.themeFor("normal"));
                }
            }
        }

        Field {
            visible: !root.linked
            label: I18n.tr("settings.themePart")
            hint: I18n.tr(root.part === "normal" ? "settings.themeNormalHint" : "settings.themeModulesHint")
            Choice {
                model: [{ value: "normal", label: `${I18n.tr("settings.themeNormal")} · ${I18n.tr(`theme.${Themes.themeFor("normal")}`)}` }, { value: "modules", label: `${I18n.tr("settings.themeModules")} · ${I18n.tr(`theme.${Themes.themeFor("modules")}`)}` }]
                value: root.part
                onPicked: value => root.part = value
            }
        }
    }

    Section {
        title: I18n.tr("settings.variant")

        Field {
            label: I18n.tr("settings.variant")
            hint: I18n.tr("settings.variantNow", { variant: I18n.tr(`settings.variant.${Themes.variant}`) })
            Choice {
                model: ["dark", "light", "auto"].map(v => ({ value: v, label: I18n.tr(`settings.variant.${v}`) }))
                value: Themes.variantMode
                onPicked: value => Settings.track(["appearance.variant"], I18n.tr("settings.undoVariant", { variant: I18n.tr(`settings.variant.${value}`) }), () => Themes.setVariant(value))
            }
        }

        // 24 h strip: light and dark ranges of the schedule, now marked.
        Item {
            id: strip

            readonly property bool sun: root.schedule.type === "sun"
            readonly property var sunTimes: sun && root.schedule.latitude !== undefined ? Sun.times(new Date(), root.schedule.latitude, root.schedule.longitude ?? 0) : null
            function minutes(text: string): int {
                const m = /^(\d{1,2}):(\d{2})$/.exec(text ?? "");
                return m ? parseInt(m[1]) * 60 + parseInt(m[2]) : -1;
            }
            readonly property int lightAt: sun ? (sunTimes?.sunrise ? sunTimes.sunrise.getHours() * 60 + sunTimes.sunrise.getMinutes() : (sunTimes?.polar === "day" ? 0 : -1)) : minutes(root.schedule.light ?? "07:30")
            readonly property int darkAt: sun ? (sunTimes?.sunset ? sunTimes.sunset.getHours() * 60 + sunTimes.sunset.getMinutes() : (sunTimes?.polar === "day" ? 1440 : -1)) : minutes(root.schedule.dark ?? "19:30")

            visible: Themes.variantMode === "auto" && lightAt >= 0 && darkAt >= 0
            width: parent.width
            height: 46

            Rectangle {
                id: bar

                width: parent.width
                height: 18
                radius: 9
                color: "#20232b"
                clip: true

                // Light range (may wrap past midnight).
                Repeater {
                    model: strip.lightAt <= strip.darkAt ? [[strip.lightAt, strip.darkAt]] : [[strip.lightAt, 1440], [0, strip.darkAt]]

                    Rectangle {
                        required property var modelData
                        x: bar.width * modelData[0] / 1440
                        width: bar.width * (modelData[1] - modelData[0]) / 1440
                        height: bar.height
                        color: "#f3efe4"
                    }
                }

                // Now.
                Rectangle {
                    readonly property date now: clock.date
                    x: bar.width * (now.getHours() * 60 + now.getMinutes()) / 1440 - 1
                    width: 2
                    height: bar.height
                    color: root.theme.color.accent
                }
            }

            Repeater {
                model: [0, 6, 12, 18, 24]

                ThemedText {
                    required property int modelData
                    x: Math.max(0, Math.min(strip.width - width, strip.width * modelData / 24 - width / 2))
                    y: bar.height + 4
                    text: `${String(modelData).padStart(2, "0")}h`
                    color: root.theme.color.soft
                    font.pixelSize: root.theme.font.sizeS
                }
            }

            SystemClock {
                id: clock
                precision: SystemClock.Minutes
            }
        }

        Field {
            visible: Themes.variantMode === "auto"
            label: I18n.tr("settings.schedule")
            Choice {
                model: [{ value: "time", label: I18n.tr("settings.schedule.time") }, { value: "sun", label: I18n.tr("settings.schedule.sun") }]
                value: root.schedule.type ?? "time"
                onPicked: value => Config.set("appearance.schedule.type", value)
            }
        }

        TimeField {
            visible: Themes.variantMode === "auto" && (root.schedule.type ?? "time") === "time"
            label: I18n.tr("settings.lightFrom")
            value: root.schedule.light ?? "07:30"
            onPicked: value => Config.set("appearance.schedule.light", value)
        }

        TimeField {
            visible: Themes.variantMode === "auto" && (root.schedule.type ?? "time") === "time"
            label: I18n.tr("settings.darkFrom")
            value: root.schedule.dark ?? "19:30"
            onPicked: value => Config.set("appearance.schedule.dark", value)
        }

        Field {
            visible: Themes.variantMode === "auto" && root.schedule.type === "sun"
            label: I18n.tr("settings.latitude")
            hint: I18n.tr("settings.sunHint")
            TextField {
                implicitWidth: 120
                text: root.schedule.latitude !== undefined ? `${root.schedule.latitude}` : ""
                placeholder: "48.85"
                onCommitted: text => !isNaN(parseFloat(text)) && Config.set("appearance.schedule.latitude", parseFloat(text))
            }
        }

        Field {
            visible: Themes.variantMode === "auto" && root.schedule.type === "sun" && !!Weather.location
            label: I18n.tr("settings.sunFromWeather")
            hint: Weather.location?.name ?? ""
            Button {
                icon: "pin_drop"
                text: I18n.tr("settings.useWeatherPlace")
                onClicked: {
                    Config.set("appearance.schedule.latitude", Math.round(Weather.location.latitude * 100) / 100);
                    Config.set("appearance.schedule.longitude", Math.round(Weather.location.longitude * 100) / 100);
                }
            }
        }

        Field {
            visible: Themes.variantMode === "auto" && root.schedule.type === "sun"
            label: I18n.tr("settings.longitude")
            TextField {
                implicitWidth: 120
                text: root.schedule.longitude !== undefined ? `${root.schedule.longitude}` : ""
                placeholder: "2.35"
                onCommitted: text => !isNaN(parseFloat(text)) && Config.set("appearance.schedule.longitude", parseFloat(text))
            }
        }
    }

    // Themes in use whose accent can be chosen (theme.style.customAccent).
    Section {
        visible: accents.count > 0
        title: I18n.tr("settings.accent")

        Repeater {
            id: accents
            model: [...new Set([Themes.themeFor("normal"), Themes.themeFor("modules")])].filter(id => Themes.definitions[id].style?.customAccent)

            AccentField {
                required property string modelData
                themeId: modelData
                label: accents.count > 1 ? I18n.tr("settings.accentOf", { theme: I18n.tr(`theme.${modelData}`) }) : I18n.tr("settings.accent")
                hint: I18n.tr("settings.accentHint")
            }
        }

        // Only once an accent is chosen: the same color otherwise.
        Field {
            visible: HyprBorders.enabled && !!Themes.accentOf(Themes.themeFor("normal"))
            label: I18n.tr("settings.windowBorderColor")
            hint: I18n.tr("settings.windowBorderColorHint")
            Choice {
                model: [{ value: "theme", label: I18n.tr("settings.ofTheme") }, { value: "accent", label: I18n.tr("settings.windowBorderColor.accent") }]
                value: HyprBorders.source
                onPicked: value => Config.set("appearance.windowBorderColor", value === "theme" ? undefined : value)
            }
        }
    }
}
