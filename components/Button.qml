import QtQuick
import Quickshell
import qs.theme

// A push button: optional icon, text; `primary` = the main one. In each
// theme's language: classic a filled control, constellation the accents'
// gradient, matrix an outlined pill that turns over when pressed, facade
// and modulaire a key (KeyCap; primary: its LED on, or the orange key).
Item {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback
    readonly property string look: theme.style.module ?? "classic"
    readonly property bool hardware: look === "facade" || look === "modulaire"

    property string text
    property string icon
    property bool primary: false

    readonly property bool down: area.pressed || spaceDown
    property bool spaceDown: false
    // Filled with the accent (matrix: also while pressed).
    readonly property bool filled: primary !== (look === "matrix" && down)
    readonly property color ink: hardware ? key.ink : filled ? theme.color.onAccent : theme.color.ink

    signal clicked

    implicitWidth: row.implicitWidth + theme.space.m * 2 + key.ledRoom
    implicitHeight: Math.max(theme.hit, 32)
    opacity: enabled ? 1 : 0.5

    activeFocusOnTab: enabled
    Keys.onPressed: event => {
        if (event.key !== Qt.Key_Space && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter)
            return;
        event.accepted = true;
        if (!event.isAutoRepeat)
            spaceDown = true;
    }
    Keys.onReleased: event => {
        if (!spaceDown || event.isAutoRepeat)
            return;
        event.accepted = true;
        spaceDown = false;
        clicked();
    }
    onActiveFocusChanged: if (!activeFocus) spaceDown = false
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: if (enabled) clicked()

    Rectangle {
        visible: !root.hardware
        anchors.fill: parent
        radius: root.theme.radius.control
        color: root.filled ? (area.containsMouse && root.look !== "matrix" ? Qt.lighter(root.theme.color.accent, 1.08) : root.theme.color.accent) : root.look === "matrix" ? Qt.alpha(root.theme.color.ink, area.containsMouse ? 0.12 : 0) : root.down || area.containsMouse ? root.theme.color.surface3 : root.theme.color.surface2
        border.width: root.filled ? 0 : 1
        border.color: root.look === "matrix" ? Qt.alpha(root.theme.color.ink, 0.35) : root.theme.color.line
        gradient: root.look === "constellation" && root.primary ? sky : null

        Gradient {
            id: sky
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0
                color: root.theme.color.accent
            }
            GradientStop {
                position: 1
                color: root.theme.color.accent2
            }
        }
    }

    KeyCap {
        id: key
        visible: root.hardware
        anchors.fill: parent
        pressed: root.down
        hovered: area.containsMouse
        lit: root.primary
        led: root.primary
    }

    Row {
        id: row

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: key.ledRoom / 2
        anchors.verticalCenterOffset: root.hardware ? (root.down ? 0.5 : -0.5) : 0
        spacing: root.theme.space.xs

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: !!root.icon
            name: root.icon
            size: 18
            color: root.ink
        }

        ThemedText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.ink
            font.weight: Font.DemiBold
        }
    }

    FocusRing {
        control: root
        radius: root.hardware ? 4 : root.theme.radius.control
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
