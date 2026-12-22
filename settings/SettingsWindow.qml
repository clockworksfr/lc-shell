import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.i18n
import qs.services
import qs.theme

// Settings app: a panel centered on the focused screen, dragged anywhere by
// its header (the place is kept; double click: back to the center), clear of
// the bar. A layer surface, so Hyprland never tiles it over the user's
// windows; it covers the screen and only the panel takes the pointer, so
// that dragging moves an item, not the surface under the cursor.
// Sidebar on the left: search (every setting, Find.qml; arrows and Enter)
// and the pages by group. Every change is applied live and written to the
// user settings.
// The last change of look can be undone for a few seconds (Settings.track).
// Close: the × button, Escape, or `settings close`. Clicking elsewhere keeps
// it open (to watch a change apply).
PanelWindow {
    id: win

    property var theme: Themes.resolve(Themes.themeFor("normal"), Config.forScreen(screen).touch, "normal")

    // Screen chosen at opening (not following focus afterwards).
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    color: "transparent"
    // Clear of the bar and frame: they show what changes.
    exclusionMode: ExclusionMode.Normal
    anchors.left: true
    anchors.right: true
    anchors.top: true
    anchors.bottom: true
    // Everything while dragging: the pointer may outrun the panel.
    mask: Region {
        item: dragArea.pressed ? everything : frame
    }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "lc-settings"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    Component.onCompleted: screen = screen // freeze the binding

    Item {
        id: everything
        anchors.fill: parent
    }

    Rectangle {
        id: frame

        readonly property real roomX: Math.max(0, parent.width - width)
        readonly property real roomY: Math.max(0, parent.height - height)
        // Being dragged: { x, y } in px, else null.
        property var held: null

        width: Math.min(960, parent.width - 32)
        height: Math.min(960, parent.height - 32)
        x: Math.round(held ? held.x : roomX * Settings.position.x)
        y: Math.round(held ? held.y : roomY * Settings.position.y)

        // Entrance: scale 0.98 → 1 and fade.
        opacity: 0
        scale: Motion.reduced ? 1 : 0.98
        Component.onCompleted: frameEnter.start()

        ParallelAnimation {
            id: frameEnter
            NumberAnimation {
                target: frame
                property: "opacity"
                to: 1
                duration: Motion.ms(win.theme, "base", "")
            }
            NumberAnimation {
                target: frame
                property: "scale"
                to: 1
                duration: Motion.ms(win.theme, "base", "")
                easing.type: Motion.easing(win.theme)
            }
        }
        radius: win.theme.radius.panel
        color: win.theme.color.bg
        border.width: 1
        border.color: win.theme.color.line
        clip: true

        // Tab reached a control out of sight: scrolled into view.
        readonly property Item focused: Window.activeFocusItem
        onFocusedChanged: {
            let item = focused;
            while (item && item !== page)
                item = item.parent;
            if (!item)
                return;
            const y = focused.mapToItem(flick.contentItem, 0, 0).y;
            const margin = 24;
            if (y - margin < flick.contentY)
                flick.contentY = Math.max(0, y - margin);
            else if (y + focused.height + margin > flick.contentY + flick.height)
                flick.contentY = Math.min(flick.maxY, y + focused.height + margin - flick.height);
        }

        // Escape: the search first, then the window.
        Keys.onEscapePressed: Settings.query ? Settings.query = "" : Settings.opened = false
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Z && event.modifiers === Qt.ControlModifier && Settings.undoable) {
                Settings.undo();
                event.accepted = true;
            } else if (event.key === Qt.Key_F && event.modifiers === Qt.ControlModifier) {
                searchField.takeFocus();
                event.accepted = true;
            }
        }

        Rectangle {
            id: sidebar

            readonly property string query: Settings.query
            readonly property var results: Find.results(query, 12)
            // The result Enter opens.
            property int cursor: 0
            onQueryChanged: cursor = 0

            // Titles and pages in one list.
            readonly property var rows: query.trim() ? results : Settings.groups.reduce((all, g) => all.concat([{ group: g.id }], g.pages), [])

            // Arrows: through the results, else through the pages.
            function step(by: int): void {
                if (query.trim()) {
                    cursor = Math.max(0, Math.min(results.length - 1, cursor + by));
                    return;
                }
                const at = Settings.pages.indexOf(Settings.page) + by;
                Settings.page = Settings.pages[Math.max(0, Math.min(Settings.pages.length - 1, at))];
            }

            function see(item: Item): void {
                const y = item.mapToItem(navList, 0, 0).y;
                navFlick.contentY = Math.max(0, Math.min(Math.max(y + item.height - navFlick.height, Math.min(y, navFlick.contentY)), Math.max(0, navFlick.contentHeight - navFlick.height)));
            }

            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: 240
            // The frame's rounded corners on the left (clip doesn't round):
            // a rounded fill, squared on its right side.
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                radius: win.theme.radius.panel
                color: win.theme.color.surface
            }

            Rectangle {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                width: win.theme.radius.panel
                color: win.theme.color.surface
            }

            Column {
                id: sideHead
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: win.theme.space.m
                spacing: win.theme.space.xs

                ThemedText {
                    text: I18n.tr("settings.title")
                    font.pixelSize: win.theme.font.sizeL
                    font.weight: Font.DemiBold
                    bottomPadding: win.theme.space.s
                }

                TextField {
                    id: searchField

                    Component.onCompleted: takeFocus()
                    onStepped: by => sidebar.step(by)
                    width: parent.width
                    text: Settings.query
                    placeholder: I18n.tr("settings.search")
                    onEdited: text => Settings.query = text
                    onCommitted: text => {
                        Settings.query = text;
                        const found = sidebar.results[sidebar.cursor];
                        if (found)
                            Settings.show(found.page, found.key);
                    }
                }

            }

            // Search results (the query is set) or the pages, scrolling
            // when they don't fit; a title over each group of pages.
            Flickable {
                id: navFlick
                anchors.top: sideHead.bottom
                anchors.topMargin: win.theme.space.s
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: win.theme.space.m
                anchors.rightMargin: win.theme.space.m
                anchors.bottomMargin: win.theme.space.s
                contentHeight: navList.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

            // More pages below: a fade at the bottom of the list.
            Rectangle {
                parent: navFlick.parent
                x: navFlick.x
                y: navFlick.y + navFlick.height - height
                width: navFlick.width
                height: 24
                z: 2
                visible: navFlick.contentY < navFlick.contentHeight - navFlick.height - 1
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Qt.alpha(win.theme.color.surface, 0)
                    }
                    GradientStop {
                        position: 1
                        color: win.theme.color.surface
                    }
                }
            }

            Column {
                id: navList
                width: parent.width
                spacing: win.theme.space.xs

                ThemedText {
                    visible: !!sidebar.query.trim() && !sidebar.results.length
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: I18n.tr("settings.noResult")
                    color: win.theme.color.soft
                }

                Repeater {
                    model: sidebar.rows

                    Item {
                        id: navItem

                        required property var modelData
                        required property int index
                        readonly property bool title: !!modelData.group
                        readonly property bool result: !title && typeof modelData === "object"
                        readonly property string pageId: result ? modelData.page : title ? "" : modelData
                        readonly property bool current: result ? sidebar.cursor === index : !title && Settings.page === pageId

                        onCurrentChanged: if (current) sidebar.see(navItem)

                        width: parent.width
                        height: title ? groupTitle.implicitHeight + (index > 0 ? win.theme.space.m : win.theme.space.xs) + win.theme.space.xs : navRow.height

                        ThemedText {
                            id: groupTitle
                            visible: navItem.title
                            label: true
                            x: win.theme.space.s
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: win.theme.space.xs
                            text: navItem.title ? I18n.tr(`settings.group.${navItem.modelData.group}`) : ""
                            color: win.theme.color.soft
                        }

                        NavRow {
                            id: navRow
                            visible: !navItem.title
                            icon: Settings.icons[navItem.pageId] ?? ""
                            title: navItem.title ? "" : navItem.result ? I18n.tr(navItem.modelData.key, { theme: "" }).trim() : I18n.tr(`settings.page.${navItem.pageId}`)
                            subtitle: navItem.result ? I18n.tr(`settings.page.${navItem.pageId}`) : ""
                            selected: navItem.current
                            onClicked: navItem.result ? Settings.show(navItem.pageId, navItem.modelData.key) : Settings.page = navItem.pageId
                        }
                    }
                }
            }
            }
        }

        // The page's title, in the header band (left of the ×).
        ThemedText {
            x: sidebar.width + win.theme.space.xl
            y: (win.theme.space.s * 2 + 32 - height) / 2 + 2
            width: parent.width - x - 64
            text: I18n.tr(`settings.page.${Settings.page}`)
            font.pixelSize: 22
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Flickable {
            id: flick

            // Under a header band: the content never passes under the ×.
            anchors.top: parent.top
            anchors.topMargin: win.theme.space.s * 2 + 32
            anchors.bottom: parent.bottom
            anchors.left: sidebar.right
            anchors.right: parent.right
            contentHeight: page.implicitHeight + win.theme.space.s + win.theme.space.xl
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            // Wheel scrolling (see the MouseArea over it): notches add up to
            // a target the content glides to.
            property real target: 0
            readonly property real maxY: Math.max(0, contentHeight - height)

            function scrollBy(dy: real, smooth: bool): void {
                // From the target while gliding (fast spins add up), from
                // where it is otherwise.
                const from = glide.running ? target : contentY;
                target = Math.max(0, Math.min(maxY, from + dy));
                if (smooth) {
                    glide.from = contentY;
                    glide.to = target;
                    glide.restart();
                } else {
                    glide.stop();
                    contentY = target;
                }
            }

            NumberAnimation {
                id: glide
                target: flick
                property: "contentY"
                duration: Motion.reduced ? 0 : 160
                easing.type: Easing.OutCubic
            }

            Loader {
                id: page

                x: win.theme.space.xl
                y: win.theme.space.s
                // Readable line length even in a very wide window.
                width: Math.min(parent.width - win.theme.space.xl * 2, 900)
                source: `${Settings.page[0].toUpperCase()}${Settings.page.slice(1)}Page.qml`

                // Page change: fade in with a small rise.
                // The keyboard stays in the window: back to the search.
                onLoaded: {
                    searchField.takeFocus();
                    opacity = 0;
                    pageShift.from = win.theme.space.s + Motion.travel(8);
                    pageEnter.start();
                }

                ParallelAnimation {
                    id: pageEnter
                    NumberAnimation {
                        target: page
                        property: "opacity"
                        to: 1
                        duration: Motion.ms(win.theme, "fast", "")
                    }
                    NumberAnimation {
                        id: pageShift
                        target: page
                        property: "y"
                        to: win.theme.space.s
                        duration: Motion.ms(win.theme, "base", "")
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        // The wheel over the pages, ahead of Flickable's own short steps:
        // ~100 px a notch, gliding (a free-spinning wheel goes fast and
        // smooth both ways); touchpads follow the fingers. Clicks pass.
        MouseArea {
            anchors.fill: flick
            acceptedButtons: Qt.NoButton
            onWheel: wheel => {
                if (wheel.pixelDelta.y !== 0)
                    flick.scrollBy(-wheel.pixelDelta.y, false);
                else
                    flick.scrollBy(-wheel.angleDelta.y / 120 * 100, true);
                wheel.accepted = true;
            }
        }

        // The border (Hyprland's width and the theme's window color), over
        // the sidebar.
        WindowBorder {
            radius: win.theme.radius.panel
        }

        // The header moves the window.
        MouseArea {
            id: dragArea

            property point grabbed

            function at(mouse: var): point {
                return mapToItem(everything, mouse.x, mouse.y);
            }

            width: parent.width
            height: win.theme.space.s * 2 + 28
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onPressed: mouse => {
                const p = at(mouse);
                grabbed = Qt.point(p.x - frame.x, p.y - frame.y);
            }
            onPositionChanged: mouse => {
                const p = at(mouse);
                const x = p.x - grabbed.x, y = p.y - grabbed.y;
                // A few px of play: a click doesn't move it.
                if (!frame.held && Math.abs(x - frame.x) + Math.abs(y - frame.y) < 5)
                    return;
                frame.held = {
                    x: Math.max(0, Math.min(frame.roomX, x)),
                    y: Math.max(0, Math.min(frame.roomY, y))
                };
            }
            onReleased: {
                if (!frame.held)
                    return;
                Config.set("settings", {
                    position: {
                        x: frame.roomX > 0 ? frame.held.x / frame.roomX : 0.5,
                        y: frame.roomY > 0 ? frame.held.y / frame.roomY : 0.5
                    }
                });
                frame.held = null;
            }
            onCanceled: frame.held = null
            onDoubleClicked: Config.set("settings", undefined)
        }

        HeadButton {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: win.theme.space.s
            icon: "close"
            name: I18n.tr("settings.close")
            onClicked: Settings.opened = false
        }

        // The last change, to take back.
        Rectangle {
            id: undoBar

            readonly property bool shown: !!Settings.undoable
            property string text: ""

            Connections {
                target: Settings
                // Kept while it fades out.
                function onUndoableChanged(): void {
                    if (Settings.undoable)
                        undoBar.text = Settings.undoable.text;
                }
            }

            x: sidebar.width + (parent.width - sidebar.width - width) / 2
            y: parent.height - height - win.theme.space.l
            width: undoRow.implicitWidth + win.theme.space.m + win.theme.space.xs
            height: undoButton.implicitHeight + win.theme.space.xs * 2
            radius: Math.min(win.theme.radius.control + win.theme.space.xs, height / 2)
            color: win.theme.color.surface3
            border.width: 1
            border.color: win.theme.color.line
            opacity: shown ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.ms(win.theme, "fast", "")
                }
            }

            Row {
                id: undoRow
                x: win.theme.space.m
                anchors.verticalCenter: parent.verticalCenter
                spacing: win.theme.space.m

                ThemedText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: undoBar.text
                }

                Button {
                    id: undoButton
                    icon: "undo"
                    text: I18n.tr("settings.undo")
                    onClicked: Settings.undo()
                }
            }
        }
    }

    // A setting pointed out by the search: scrolled into view.
    Connections {
        target: Settings

        function onReveal(item: Item): void {
            Qt.callLater(() => {
                const y = item.mapToItem(flick.contentItem, 0, 0).y;
                flick.contentY = Math.max(0, Math.min(y - flick.height / 3, flick.contentHeight - flick.height));
            });
        }
    }

    component NavRow: Rectangle {
        id: row

        property string icon
        property string title
        property string subtitle
        property bool selected: false

        signal clicked

        Accessible.role: Accessible.Button
        Accessible.name: title
        Accessible.onPressAction: clicked()
        width: parent?.width ?? 0
        height: Math.max(win.theme.hit + 8, subtitle ? 48 : 36)
        radius: win.theme.radius.control
        color: selected ? Qt.alpha(win.theme.color.accent, 0.16) : rowArea.containsMouse ? win.theme.color.surface2 : "transparent"

        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: win.theme.space.s
            width: parent.width - win.theme.space.s * 2
            spacing: win.theme.space.s

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: row.icon
                size: 20
                filled: row.selected
                color: row.selected ? win.theme.color.accent : win.theme.color.soft
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 28

                ThemedText {
                    width: parent.width
                    elide: Text.ElideRight
                    text: row.title
                    font.weight: row.selected ? Font.DemiBold : Font.Normal
                }

                ThemedText {
                    visible: !!row.subtitle
                    width: parent.width
                    elide: Text.ElideRight
                    text: row.subtitle
                    color: win.theme.color.soft
                    font.pixelSize: win.theme.font.sizeS
                }
            }
        }

        MouseArea {
            id: rowArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.clicked()
        }
    }
}
