import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import Quickshell.Hyprland
import qs.components
import qs.services
import qs.theme

// System tray (StatusNotifierItem). Left click: activate (or menu for
// menu-only items), right click: menu, middle click: secondary action,
// wheel: scroll. Options: showPassive (default false). Stacks on a
// vertical bar.
Grid {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback

    property ShellScreen screen
    property var options: ({})
    property bool vertical: false
    property int crossSize: 0

    readonly property var items: SystemTray.items.values.filter(item => root.options.showPassive || item.status !== Status.Passive)
    readonly property bool shown: items.length > 0
    // Last hovered item: its own hover card (cards/TrayCard).
    property SystemTrayItem hovered: null

    // Opens an item's menu from its icon (the card's "Menu" button).
    function menuFor(item: SystemTrayItem): void {
        const index = root.items.indexOf(item);
        if (index >= 0)
            icons.itemAt(index)?.openMenu();
    }

    columns: vertical ? 1 : Math.max(1, items.length)
    spacing: theme.space.s

    Repeater {
        id: icons
        model: root.items

        Item {
            id: slot

            required property SystemTrayItem modelData
            readonly property int size: Math.round(root.theme.font.sizeL * 1.1)

            implicitWidth: size
            implicitHeight: size

            AppIcon {
                anchors.fill: parent
                size: slot.size
                source: slot.modelData.icon
            }

            HoverHandler {
                onHoveredChanged: if (hovered) root.hovered = slot.modelData
            }

            // The app's menu, drawn in the theme's look (not a platform menu).
            function openMenu(): void {
                const window = QsWindow.window;
                const point = slot.mapToItem(window.contentItem, slot.width / 2, slot.height / 2);
                const edge = window.edge ?? "top";
                const x = edge === "left" ? window.width : edge === "right" ? 0 : point.x;
                const y = edge === "top" ? window.height : edge === "bottom" ? 0 : point.y;
                menu.menu = slot.modelData.menu;
                menu.openAt(x, y);
            }

            // As wide as the bar and up to the neighbours: easier to hit.
            MouseArea {
                readonly property real across: Math.max(0, (Math.max(root.crossSize, slot.size) - slot.size) / 2)
                readonly property real along: root.spacing / 2
                anchors.fill: parent
                anchors.topMargin: -(root.vertical ? along : across)
                anchors.bottomMargin: anchors.topMargin
                anchors.leftMargin: -(root.vertical ? across : along)
                anchors.rightMargin: anchors.leftMargin
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    const item = slot.modelData;
                    if (mouse.button === Qt.MiddleButton)
                        item.secondaryActivate();
                    else if (mouse.button === Qt.RightButton || item.onlyMenu)
                        item.hasMenu ? slot.openMenu() : item.activate();
                    else
                        item.activate();
                }
                onWheel: wheel => slot.modelData.scroll(wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x, wheel.angleDelta.y === 0)
            }
        }
    }

    MenuPopup {
        id: menu
        host: QsWindow.window
    }

    Connections {
        target: ShellState

        function onMenuRequested(name: string, screenName: string): void {
            const target = screenName || Hyprland.focusedMonitor?.name || "";
            const index = name.startsWith("tray:") ? parseInt(name.slice(5)) : -1;
            if (index >= 0 && target === root.screen?.name)
                icons.itemAt(index)?.openMenu();
        }
    }
}
