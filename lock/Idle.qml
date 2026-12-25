pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

// Idle actions (ext-idle-notify). Idle inhibitors are respected, so the
// compositor's rules (e.g. idle_inhibit fullscreen) and apps keep it awake.
//
// Settings, in seconds (0 = never):
//   "idle": { "enabled": true, "lock": 900, "screenOff": 930,
//             "lockedScreenOff": 30, "suspend": 1800,
//             "inhibitWhenAudio": true, "inhibitWhenCharging": false }
// screenOff only counts when lock is 0: otherwise the session locks first,
// then lockedScreenOff turns the screens off.
// inhibitWhenAudio: nothing happens while a player plays (MPRIS);
// inhibitWhenCharging: nor while the battery charges (or on AC power).
Singleton {
    id: root

    readonly property var config: Config.data.idle ?? {}
    readonly property bool enabled: config.enabled ?? true
    readonly property int lockAfter: config.lock ?? 900
    readonly property int screenOffAfter: config.screenOff ?? 930
    readonly property int lockedScreenOffAfter: config.lockedScreenOff ?? 30
    readonly property int suspendAfter: config.suspend ?? 1800
    readonly property bool inhibitWhenAudio: config.inhibitWhenAudio ?? true
    readonly property bool inhibitWhenCharging: config.inhibitWhenCharging ?? false

    readonly property bool playing: Players.list.some(p => p.isPlaying)
    readonly property bool onPower: Power.hasBattery ? !Power.onBattery : false
    // Why idle actions are held right now ("" = they aren't).
    // Caffeine (quick settings): stay awake until turned off. Kept across
    // restarts (state file), a timed one only until its end.
    property bool caffeine: false
    // Caffeine until a time (ms since epoch, 0 = until turned off).
    property real caffeineUntil: 0
    onCaffeineChanged: {
        if (!caffeine)
            caffeineUntil = 0;
        Qt.callLater(saveState);
    }

    // `minutes` 0: until turned off.
    property int caffeineMinutes: 0
    function setCaffeine(on: bool, minutes: int): void {
        caffeineMinutes = on ? minutes : 0;
        caffeineUntil = on && minutes > 0 ? Date.now() + minutes * 60000 : 0;
        caffeine = on;
    }

    // Saved once the previous state is read (else the startup default
    // would overwrite it).
    property bool stateRead: false
    onCaffeineUntilChanged: Qt.callLater(saveState)
    onCaffeineMinutesChanged: Qt.callLater(saveState)

    function saveState(): void {
        if (!stateRead)
            return;
        stateFile.setText(JSON.stringify({
            caffeine: caffeine,
            caffeineUntil: caffeine ? caffeineUntil : 0,
            caffeineMinutes: caffeine ? caffeineMinutes : 0
        }));
    }

    FileView {
        id: stateFile
        path: Quickshell.statePath("idle.json")
        printErrors: false
        onLoaded: {
            try {
                const saved = JSON.parse(text());
                const until = saved.caffeineUntil ?? 0;
                if ((saved.caffeine ?? false) && !(until > 0 && until <= Date.now())) {
                    root.caffeineMinutes = saved.caffeineMinutes ?? 0;
                    root.caffeineUntil = until;
                    root.caffeine = true;
                }
            } catch (e) {}
            root.stateRead = true;
        }
        onLoadFailed: root.stateRead = true
    }

    Timer {
        running: root.caffeine && root.caffeineUntil > 0
        interval: 15000
        repeat: true
        triggeredOnStart: true
        onTriggered: if (Date.now() >= root.caffeineUntil) root.caffeine = false
    }
    readonly property string inhibitedBy: caffeine ? "caffeine" : inhibitWhenAudio && playing ? "audio" : inhibitWhenCharging && onPower ? "charging" : ""
    readonly property bool active: enabled && !inhibitedBy

    function screens(on: bool): void {
        Lock.screens(on);
    }

    IdleMonitor {
        enabled: root.active && root.lockAfter > 0
        timeout: Math.max(1, root.lockAfter)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Lock.lockQuiet("idle")
    }

    IdleMonitor {
        enabled: root.active && root.lockAfter <= 0 && root.screenOffAfter > 0
        timeout: Math.max(1, root.screenOffAfter)
        respectInhibitors: true
        onIsIdleChanged: root.screens(!isIdle)
    }

    // Once locked, screens go off sooner (the lock itself is no reason to
    // keep them lit). Not held by audio: the session is locked.
    IdleMonitor {
        enabled: root.enabled && Lock.locked && root.lockedScreenOffAfter > 0
        timeout: Math.max(1, root.lockedScreenOffAfter)
        respectInhibitors: true
        onIsIdleChanged: root.screens(!isIdle)
    }

    IdleMonitor {
        enabled: root.active && root.suspendAfter > 0
        timeout: Math.max(1, root.suspendAfter)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Lock.suspend()
    }
}
