pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// MPRIS players and the "active" one the shell controls.
//
// The active player is the one that most recently started playing.
// cycle() pins another player by hand, until some player starts playing;
// choose() pins one for good (the source no longer follows the players)
// until auto().
Singleton {
    id: root

    readonly property list<MprisPlayer> list: Mpris.players.values

    property MprisPlayer pinned
    // Pinned by hand from the source menu: kept when another player starts.
    property bool locked: false
    property MprisPlayer lastStarted

    readonly property MprisPlayer active: pinned ?? lastStarted ?? list.find(p => p.isPlaying) ?? list[0] ?? null

    function togglePlaying(): void {
        if (active?.canTogglePlaying)
            active.togglePlaying();
    }

    function next(): void {
        if (active?.canGoNext)
            active.next();
    }

    function previous(): void {
        if (active?.canGoPrevious)
            active.previous();
    }

    function choose(player: MprisPlayer): void {
        pinned = player;
        locked = true;
    }

    function auto(): void {
        locked = false;
        pinned = null;
    }

    // A pinned player that went away: back to automatic.
    onListChanged: if (pinned && !list.includes(pinned)) auto()

    function cycle(step = 1): void {
        if (list.length < 2)
            return;
        const index = list.indexOf(active);
        pinned = list[(index + step + list.length) % list.length];
    }

    // A widget's wheel: one player per notch (touchpads send many small
    // steps, a fast spin several notches).
    property real wheelSum: 0
    property real wheelAt: 0
    function wheel(delta: real): void {
        const now = Date.now();
        if (now - wheelAt < 200)
            return;
        wheelSum = wheelSum * delta < 0 ? delta : wheelSum + delta;
        if (Math.abs(wheelSum) < 120)
            return;
        const step = wheelSum > 0 ? -1 : 1;
        wheelSum = 0;
        wheelAt = now;
        cycle(step);
    }

    Instantiator {
        model: Mpris.players

        Connections {
            required property MprisPlayer modelData
            target: modelData

            // Only real transitions count: some players re-signal "playing"
            // without having stopped, and streams flap while buffering (a
            // resume within a few seconds of a stop isn't a new start).
            property bool wasPlaying: false
            property real stoppedAt: 0

            Component.onCompleted: wasPlaying = modelData.isPlaying

            function onIsPlayingChanged(): void {
                const playing = modelData.isPlaying;
                if (playing === wasPlaying)
                    return;
                wasPlaying = playing;
                if (!playing) {
                    stoppedAt = Date.now();
                    return;
                }
                if (Date.now() - stoppedAt < 3000)
                    return;
                root.lastStarted = modelData;
                if (!root.locked)
                    root.pinned = null;
            }
        }
    }
}
