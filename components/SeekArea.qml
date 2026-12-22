import QtQuick
import Quickshell
import qs.theme

// Seeking over a progress gauge: press or drag, the time aimed at shows in
// a bubble, and the player only moves on release (a player asked for every
// position in between stutters). The gauge shows `position`, which follows
// the pointer while dragging, then waits for the player to catch up.
// Fill the gauge with it; the target is taller than the gauge (`reach`).
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback

    property var player
    property real reach: 12
    property color bubble: theme.color.ink
    property color bubbleInk: theme.color.surface

    readonly property real length: player?.length ?? 0
    readonly property bool seekable: (player?.canSeek ?? false) && (player?.lengthSupported ?? false) && length > 0 && length < 86400
    readonly property bool dragging: area.pressed && held

    // Seconds shown: the player's, or the target.
    readonly property real position: held ? target : player?.position ?? 0
    property real target: 0
    property bool held: false
    // The track the drag started on: a new one meanwhile cancels it.
    property string track

    function trackId(): string {
        return `${player?.uniqueId ?? ""} ${player?.trackTitle ?? ""}`;
    }

    function aim(x: real): void {
        target = Math.max(0, Math.min(1, x / Math.max(1, width))) * length;
    }

    function time(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
    }

    onPlayerChanged: held = false

    // The player reports its new position a moment after the release.
    Timer {
        id: settle
        interval: 400
        onTriggered: root.held = false
    }

    MouseArea {
        id: area

        x: 0
        y: -root.reach
        width: parent.width
        height: parent.height + 2 * root.reach
        enabled: root.seekable
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        onPressed: mouse => {
            settle.stop();
            root.track = root.trackId();
            root.aim(mouse.x);
            root.held = true;
        }
        onPositionChanged: mouse => root.aim(mouse.x)
        onReleased: {
            if (root.held && root.seekable && root.track === root.trackId()) {
                root.player.position = root.target;
                settle.restart();
            } else {
                root.held = false;
            }
        }
        onCanceled: root.held = false
    }

    // The time aimed at, over the pointer (a finger hides the gauge).
    Rectangle {
        visible: root.dragging
        x: Math.max(0, Math.min(root.width - width, root.width * root.target / Math.max(1, root.length) - width / 2))
        y: -height - 8
        width: label.implicitWidth + 16
        height: label.implicitHeight + 8
        radius: Math.min(height / 2, root.theme.radius.full)
        color: root.bubble

        ThemedText {
            id: label
            anchors.centerIn: parent
            text: root.time(root.target)
            font.family: root.theme.font.mono
            font.pixelSize: 14
            font.features: ({ "tnum": 1 })
            color: root.bubbleInk
        }
    }
}
