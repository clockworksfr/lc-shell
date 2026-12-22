import QtQuick
import Quickshell
import qs.theme

// Single-line text input; emits committed(text) on Enter or focus loss.
// Facade writes on its display, modulaire on a small LCD, matrix in an
// outlined pill.
Rectangle {
    id: root

    readonly property var theme: QsWindow.window?.theme ?? Themes.fallback

    readonly property string look: theme.style.module ?? "classic"
    readonly property bool lcd: look === "modulaire" && !!theme.color.lcd
    readonly property color ink: lcd ? theme.color.lcdInk : theme.color.ink

    property string text
    property string placeholder
    // The last text committed was refused.
    property bool invalid: false

    signal committed(string text)
    // Every keystroke (live filtering).
    signal edited(string text)
    // Up (-1) or down (1), for a list under the field.
    signal stepped(int by)

    function takeFocus(): void {
        input.forceActiveFocus();
    }

    implicitWidth: 240
    implicitHeight: Math.max(theme.hit, 32)
    radius: theme.radius.control
    color: lcd ? theme.color.lcd : look === "matrix" ? "transparent" : theme.color.surface2
    border.width: input.activeFocus || invalid ? (look === "matrix" ? 1 : 2) : look === "matrix" || look === "constellation" || look === "facade" || lcd ? 1 : 0
    border.color: invalid ? theme.color.urgent : input.activeFocus ? theme.color.vivid ?? theme.color.accent : look === "matrix" ? Qt.alpha(theme.color.ink, 0.3) : lcd ? "#80000000" : theme.color.line

    TextInput {
        id: input

        anchors.fill: parent
        anchors.leftMargin: root.theme.space.s
        anchors.rightMargin: root.theme.space.s
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        text: root.text
        color: root.ink
        activeFocusOnTab: true
        Accessible.role: Accessible.EditableText
        Accessible.name: root.placeholder || (root.parent?.parent?.label ?? "")
        selectionColor: root.theme.color.accent
        selectedTextColor: root.theme.color.onAccent
        font.family: root.theme.font.family
        font.pixelSize: root.theme.font.sizeM
        onAccepted: root.committed(text)
        onTextEdited: root.edited(text)
        Keys.onUpPressed: root.stepped(-1)
        Keys.onDownPressed: root.stepped(1)
        onActiveFocusChanged: if (!activeFocus && text !== root.text) root.committed(text)

        ThemedText {
            visible: !input.text
            anchors.verticalCenter: parent.verticalCenter
            text: root.placeholder
            color: root.lcd ? Qt.alpha(root.ink, 0.65) : root.theme.color.soft
        }
    }
}
