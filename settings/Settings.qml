pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Settings window state: open page, search highlight.
Singleton {
    id: root

    property bool opened: false
    property string page: "appearance"
    // i18n key of a setting to point out (search result), "" = none.
    property string highlight: ""
    // Text in the settings search.
    property string query: ""

    // The sidebar: pages by group (titles: settings.group.<id>).
    readonly property var groups: [
        { id: "look", pages: ["appearance", "wallpaper", "icons"] },
        { id: "layout", pages: ["bar", "dashboard", "screens"] },
        { id: "devices", pages: ["network", "bluetooth", "sound", "lights"] },
        { id: "use", pages: ["notifications", "clipboard", "screenshot", "lock"] },
        { id: "system", pages: ["system", "weather", "shortcuts"] }
    ]
    readonly property var pages: groups.reduce((all, g) => all.concat(g.pages), [])
    // Older page names.
    readonly property var aliases: ({ general: "system", modes: "notifications" })
    // Where the window is: its share of the free room, 0 (left, top) to 1.
    // Centered until it is dragged.
    readonly property var position: ({
            x: Math.max(0, Math.min(1, Config.get("settings.position")?.x ?? 0.5)),
            y: Math.max(0, Math.min(1, Config.get("settings.position")?.y ?? 0.5))
        })
    readonly property var icons: ({
            appearance: "palette",
            bar: "toolbar",
            screens: "monitor",
            dashboard: "dashboard",
            wallpaper: "wallpaper",
            icons: "apps",
            notifications: "notifications",
            network: "lan",
            bluetooth: "bluetooth",
            sound: "volume_up",
            clipboard: "content_paste",
            screenshot: "screenshot_region",
            lock: "lock",
            weather: "partly_cloudy_day",
            lights: "lightbulb",
            system: "settings_accessibility",
            shortcuts: "keyboard"
        })

    // A highlighted field asks to be scrolled into view.
    signal reveal(Item item)

    function open(target: string): void {
        const name = aliases[target] ?? target;
        if (pages.includes(name)) {
            page = name;
            query = "";
        }
        opened = true;
    }

    function toggle(): void {
        opened = !opened;
    }

    // --- Undo: the last change of look or layout, for a few seconds ---

    // { text, run } or null.
    property var undoable: null

    function offerUndo(text: string, run: var, group: string): void {
        undoable = { text: text, run: run, group: group };
        undoTimer.restart();
    }

    // Runs `change` and offers to put these user settings back. Changes in
    // a row of the same `group` (a slider moving) are undone together.
    function track(paths: var, text: string, change: var, group: string): void {
        if (group && undoable?.group === group) {
            change();
            undoTimer.restart();
            return;
        }
        const read = path => path.split(".").reduce((o, k) => o?.[k], Config.user);
        const before = paths.map(path => {
            const value = read(path);
            return [path, value === undefined ? undefined : JSON.parse(JSON.stringify(value))];
        });
        change();
        // Picking what was already there.
        if (before.every(([path, value]) => JSON.stringify(read(path)) === JSON.stringify(value)))
            return;
        offerUndo(text, () => {
            for (const [path, value] of before)
                Config.set(path, value);
        }, group ?? "");
    }

    function undo(): void {
        const last = undoable;
        undoable = null;
        last?.run();
    }

    onOpenedChanged: if (!opened) undoable = null

    Timer {
        id: undoTimer
        interval: 8000
        onTriggered: root.undoable = null
    }

    // Opens a setting's page and points it out for a moment.
    function show(target: string, key: string): void {
        open(target);
        highlight = "";
        Qt.callLater(() => root.highlight = key);
        clear.restart();
    }

    Timer {
        id: clear
        interval: 2200
        onTriggered: root.highlight = ""
    }
}
