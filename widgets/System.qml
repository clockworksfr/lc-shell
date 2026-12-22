import QtQuick
import Quickshell
import qs.components
import qs.i18n
import qs.services

// CPU load (compact), + GPU (normal), + temperatures and memory
// (extended). Red above 90 %. Left click: the card; middle click: the
// system monitor (system.monitorCommand, default kitty -e btop).
TextWidget {
    id: root

    // Right-click menu (the bar's widget menu).
    readonly property var contextActions: [{ id: "monitor", icon: "memory", text: I18n.tr("ctx.monitor") }]
    function contextAction(id: string): void {
        if (id === "monitor")
            openMonitor();
    }

    function openMonitor(): void {
        Quickshell.execDetached(Config.get("system.monitorCommand") ?? ["kitty", "-e", "btop"]);
    }

    // The load changes every second: never move the neighbours.
    stableWidth: true
    reserve: text => text.replace(/\d+(\s?°)?/g, (all, degrees) => degrees ? `88${degrees}` : "100")

    Component.onCompleted: SystemStats.refCount++
    Component.onDestruction: SystemStats.refCount--

    readonly property var gpu: SystemStats.gpus.find(g => !g.integrated) ?? SystemStats.gpus[0] ?? null
    readonly property string cpu: I18n.percent(SystemStats.cpu)
    readonly property string gpuText: gpu ? I18n.percent(gpu.busy) : ""
    readonly property bool hot: SystemStats.cpu > 0.9 || (gpu?.busy ?? 0) > 0.9

    fullText: size === "compact" ? `CPU ${cpu}`
        : size === "extended" ? [`CPU ${cpu}${SystemStats.cpuTemp ? ` ${Math.round(SystemStats.cpuTemp)}°` : ""}`, gpu ? `GPU ${gpuText}${gpu.temp ? ` ${Math.round(gpu.temp)}°` : ""}` : "", `RAM ${I18n.percent(SystemStats.memory)}`].filter(s => !!s).join(" · ")
        : [`CPU ${cpu}`, gpu ? `GPU ${gpuText}` : ""].filter(s => !!s).join(" · ")
    compactText: I18n.tr("bar.v.cpu", { value: Math.round(SystemStats.cpu * 100) })
    color: hot ? theme.color.urgent : theme.color.ink

    icon: "memory"
    iconText: size === "compact" || vertical ? `${Math.round(SystemStats.cpu * 100)}` : fullText

    // Left: the card, pinned. Middle: the system monitor.
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => mouse.button === Qt.MiddleButton ? root.openMonitor() : ShellState.pinCard(root)
    }

    readonly property bool panelOpen: false

    function togglePanel(): void {
        ShellState.pinCard(root);
    }
}
