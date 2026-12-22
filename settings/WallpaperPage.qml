import QtQuick
import Quickshell
import qs.components
import qs.i18n
import qs.services
import qs.theme

// Wallpaper: on/off, directory, picker grid (every screen, or one).
Column {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback

    // "" = every screen, else a screen's name.
    property string target: ""
    readonly property ShellScreen targetScreen: target ? (Quickshell.screens.find(s => s.name === target) ?? null) : null
    readonly property string current: targetScreen ? Wallpaper.pathFor(targetScreen) : Wallpaper.state.all ?? ""

    function change(run: var): void {
        const before = Wallpaper.state;
        run();
        if (JSON.stringify(before) !== JSON.stringify(Wallpaper.state))
            Settings.offerUndo(I18n.tr("settings.undoWallpaper"), () => Wallpaper.save(before));
    }

    spacing: theme.space.s

    Component.onCompleted: Wallpaper.rescan()

    Section {
        title: I18n.tr("settings.wallpaper")

        Field {
            label: I18n.tr("settings.wallpaperEnabled")
            hint: I18n.tr("settings.wallpaperEnabledHint")
            Switch {
                width: 60
                checked: Wallpaper.enabled
                onToggled: Config.set("wallpaper.enabled", !checked)
            }
        }

        Field {
            label: I18n.tr("settings.wallpaperDirectory")
            hint: I18n.tr("settings.wallpaperCount", { n: Wallpaper.images.length })
            TextField {
                implicitWidth: 320
                text: Config.get("wallpaper.directory") ?? ""
                onCommitted: text => Config.set("wallpaper.directory", text)
            }
        }

        Field {
            label: I18n.tr("settings.wallpaperTheme")
            hint: I18n.tr("settings.wallpaperThemeHint")
            Switch {
                width: 60
                checked: Wallpaper.themeDefaults
                onToggled: Config.set("wallpaper.themeDefaults", !checked)
            }
        }

        ListRow {
            visible: Wallpaper.themeDefaults && (!!Wallpaper.state.all || Object.keys(Wallpaper.state.screens ?? {}).length > 0)
            title: I18n.tr("settings.wallpaperUseTheme")
            onClicked: root.change(() => Wallpaper.useThemes())
        }

        ListRow {
            title: I18n.tr("settings.wallpaperRandom")
            onClicked: root.change(() => Wallpaper.random(root.targetScreen))
        }

        Field {
            visible: Quickshell.screens.length > 1
            label: I18n.tr("settings.wallpaperTarget")
            hint: I18n.tr(root.target ? "settings.wallpaperTargetOneHint" : "settings.wallpaperTargetAllHint")
            Choice {
                model: [{ value: "", label: I18n.tr("settings.wallpaperTargetAll") }, ...Quickshell.screens.map(s => ({ value: s.name, label: s.model || s.name }))]
                value: root.target
                onPicked: value => root.target = value
            }
        }
    }

    GridView {
        width: parent.width
        height: Math.min(contentHeight, 420)
        clip: true
        cellWidth: Math.floor(width / 5)
        cellHeight: cellWidth * 0.6
        model: Wallpaper.images

        delegate: Item {
            required property string modelData

            width: GridView.view.cellWidth
            height: GridView.view.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                // Thumbnails stay rectangular (pill-shaped controls in Matrix).
                radius: Math.min(root.theme.radius.control, 8)
                color: root.theme.color.surface2
                clip: true
                border.width: root.current === parent.modelData ? 2 : 0
                border.color: root.theme.color.accent

                Image {
                    anchors.fill: parent
                    anchors.margins: parent.border.width
                    source: `file://${parent.parent.modelData}`
                    sourceSize.width: 256
                    sourceSize.height: 160
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.change(() => Wallpaper.set(parent.parent.modelData, root.targetScreen))
                }
            }
        }
    }
}
