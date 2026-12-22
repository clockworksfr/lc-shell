import QtQuick
import Quickshell
import qs.components
import qs.i18n
import qs.lock
import qs.services
import qs.theme

// Where notifications pop up (picked on a screen diagram), do not disturb
// and its daily schedule, caffeine (idle actions held).
Column {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    readonly property var schedule: Config.get("notifications.dndSchedule") ?? {}
    readonly property string position: Config.get("notifications.position") ?? "top-right"

    spacing: theme.space.s

    Section {
        title: I18n.tr("notif.title")

        Field {
            label: I18n.tr("settings.notifPosition")
            hint: I18n.tr(`settings.position.${root.position}`)

            // A screen with its 6 spots (3 × 2).
            Rectangle {
                width: 180
                height: 104
                radius: Math.min(root.theme.radius.control, 10)
                color: root.theme.color.surface
                border.width: 1
                border.color: root.theme.color.line

                Grid {
                    anchors.fill: parent
                    anchors.margins: 6
                    columns: 3
                    rows: 2
                    columnSpacing: 4
                    rowSpacing: 4

                    Repeater {
                        model: ["top-left", "top-center", "top-right", "bottom-left", "bottom-center", "bottom-right"]

                        Item {
                            id: spot

                            required property string modelData
                            readonly property bool chosen: root.position === modelData

                            width: (parent.width - 8) / 3
                            height: (parent.height - 4) / 2

                            Rectangle {
                                // The popup: at the spot's side and edge.
                                width: parent.width * 0.78
                                height: 18
                                radius: 4
                                x: spot.modelData.endsWith("left") ? 0 : spot.modelData.endsWith("right") ? parent.width - width : (parent.width - width) / 2
                                y: spot.modelData.startsWith("top") ? 0 : parent.height - height
                                color: spot.chosen ? root.theme.color.accent : spotArea.containsMouse ? root.theme.color.surface3 : root.theme.color.surface2
                                border.width: spot.chosen ? 0 : 1
                                border.color: root.theme.color.line
                            }

                            MouseArea {
                                id: spotArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Config.set("notifications.position", spot.modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    Section {
        title: I18n.tr("ctx.dnd")

        Field {
            label: I18n.tr("ctx.dnd")
            hint: NotificationCenter.dnd && NotificationCenter.dndUntil > 0 ? I18n.tr("modes.until", { time: I18n.locale.toString(new Date(NotificationCenter.dndUntil), "HH:mm") }) : I18n.tr("settings.dndHint")
            Switch {
                width: 60
                checked: NotificationCenter.dnd
                onToggled: NotificationCenter.setDnd(!checked)
            }
        }

        Field {
            label: I18n.tr("modesset.schedule")
            hint: I18n.tr("modesset.scheduleHint")
            Switch {
                width: 60
                checked: root.schedule.enabled ?? false
                onToggled: Config.set("notifications.dndSchedule", Object.assign({ from: "22:00", to: "08:00" }, root.schedule, { enabled: !checked }))
            }
        }

        TimeField {
            visible: root.schedule.enabled ?? false
            label: I18n.tr("modesset.from")
            value: root.schedule.from ?? "22:00"
            onPicked: value => Config.set("notifications.dndSchedule", Object.assign({}, root.schedule, { from: value }))
        }

        TimeField {
            visible: root.schedule.enabled ?? false
            label: I18n.tr("modesset.to")
            value: root.schedule.to ?? "08:00"
            onPicked: value => Config.set("notifications.dndSchedule", Object.assign({}, root.schedule, { to: value }))
        }
    }

    Section {
        title: I18n.tr("toggles.caffeine")

        Field {
            label: I18n.tr("toggles.caffeine")
            hint: I18n.tr("modesset.caffeineHint")
            Switch {
                width: 60
                checked: Idle.caffeine
                onToggled: Idle.setCaffeine(!checked, 0)
            }
        }

        Field {
            label: I18n.tr("modesset.duration")
            Choice {
                model: [{ value: 30, label: I18n.tr("modes.min", { n: 30 }) }, { value: 60, label: I18n.tr("modes.hours", { n: 1 }) }, { value: 120, label: I18n.tr("modes.hours", { n: 2 }) }, { value: 0, label: I18n.tr("modes.always") }]
                value: Idle.caffeine && Idle.caffeineUntil > 0 ? Idle.caffeineMinutes : 0
                onPicked: value => Idle.setCaffeine(true, value)
            }
        }
    }
}
