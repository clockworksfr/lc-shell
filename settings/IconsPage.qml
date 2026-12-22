import QtQuick
import Quickshell
import qs.components
import qs.i18n
import qs.services
import qs.theme

// App icons in the bar and cards, borders of the windows.
Column {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    // The mode in use: only its own settings show.
    readonly property string mode: Config.get("appearance.appIcons") ?? theme.style.appIcons ?? "native"

    spacing: theme.space.s

    Section {
        title: I18n.tr("settings.appIcons")

        Field {
            label: I18n.tr("settings.appIcons")
            hint: I18n.tr("settings.appIconsHint")
            Choice {
                model: [{ value: "", label: I18n.tr("settings.ofTheme") }, ...["native", "tinted", "mono"].map(v => ({ value: v, label: I18n.tr(`settings.appIcons.${v}`) }))]
                value: Config.get("appearance.appIcons") ?? ""
                onPicked: value => Config.set("appearance.appIcons", value || undefined)
            }
        }

        Field {
            visible: root.mode === "tinted"
            label: I18n.tr("settings.appIconTint")
            hint: I18n.tr("settings.appIconTintHint")
            Slider {
                width: 220
                from: 0.2
                to: 1
                value: Config.get("appearance.appIconTint") ?? 0.6
                onMoved: value => Config.set("appearance.appIconTint", Math.round(value * 100) / 100)
            }
        }

        Field {
            visible: root.mode === "mono"
            label: I18n.tr("settings.appIconContrast")
            hint: I18n.tr("settings.appIconContrastHint")
            Slider {
                width: 220
                from: 0.1
                to: 0.8
                value: Config.get("appearance.appIconContrast") ?? 0.35
                onMoved: value => Config.set("appearance.appIconContrast", Math.round(value * 100) / 100)
            }
        }

        Field {
            visible: root.mode !== "mono"
            label: I18n.tr("settings.appIconGuard")
            hint: I18n.tr("settings.appIconGuardHint")
            Switch {
                checked: Config.get("appearance.appIconGuard") ?? true
                onToggled: Config.set("appearance.appIconGuard", !checked)
            }
        }
    }

    Section {
        title: I18n.tr("settings.windows")

        Field {
            label: I18n.tr("settings.windowBorders")
            hint: I18n.tr("settings.windowBordersHint")
            Switch {
                checked: Config.get("appearance.windowBorders") ?? true
                onToggled: Config.set("appearance.windowBorders", !checked)
            }
        }
    }
}
