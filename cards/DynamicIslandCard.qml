import QtQuick
import Quickshell
import qs.services

// The dynamic island's card: the player's card while something plays,
// else the clock's. Pausing from the open card keeps the player's: it only
// changes to the clock once closed.
Loader {
    id: root

    property var block
    property ShellScreen screen

    width: parent?.width ?? 0
    readonly property bool playing: block?.activity === "media"
    readonly property bool open: ShellState.card?.visible ?? false
    property bool media: playing
    onPlayingChanged: if (playing || !open) media = playing
    onOpenChanged: if (!open) media = playing

    source: media && Players.active ? "MediaCard.qml" : "ClockCard.qml"
    onLoaded: {
        item.block = Qt.binding(() => root.block);
        item.screen = Qt.binding(() => root.screen);
        if ("width" in item)
            item.width = Qt.binding(() => root.width);
    }
}
