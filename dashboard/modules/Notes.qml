import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.components.dashboard
import qs.i18n
import qs.services
import qs.theme

// Notepad: free text for quick notes, kept as plain text in
// $XDG_CONFIG_HOME/lc/notes.md (one note shared by every notes cell; an
// edit of the file from outside shows up live). A tap puts the cursor in
// it and the dashboard takes the keyboard (DashboardWindow.typing), until
// Escape or a click outside: the keyboard goes back to the active window.
// Saved shortly after typing stops, and when the field is left.
ModuleBase {
    id: root

    readonly property string path: `${Config.configHome}/lc/notes.md`
    // The file's content as last read or written.
    property string saved: ""
    property bool loaded: false
    readonly property real textSize: Math.max(13, t3 * 0.8)
    // The dashboard window (none in the editor's previews).
    readonly property var host: QsWindow.window
    readonly property bool typing: !!host?.typing && edit.focus

    function save(): void {
        saveTimer.stop();
        if (!loaded || edit.text === saved)
            return;
        saved = edit.text;
        file.setText(saved);
    }

    // Typing from the tap at (x, y) of the text area.
    function start(x: real, y: real): void {
        if (host && "typing" in host)
            host.typing = true;
        edit.forceActiveFocus();
        edit.cursorPosition = edit.positionAt(x, y + flick.contentY);
    }

    function leave(): void {
        if (host && "typing" in host)
            host.typing = false;
    }

    // Escape, or the grab cleared by a click outside.
    Connections {
        target: root.host && "typing" in root.host ? root.host : null

        function onTypingChanged(): void {
            if (root.host.typing || !edit.focus)
                return;
            edit.focus = false;
            root.save();
            Qt.callLater(ShellState.restoreFocus);
        }
    }

    Component.onDestruction: save()

    Timer {
        id: saveTimer
        interval: 800
        onTriggered: root.save()
    }

    FileView {
        id: file

        path: root.path
        watchChanges: true
        // Temp file + rename: a reader never sees half a note.
        atomicWrites: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const content = text();
            root.loaded = true;
            // Our own write coming back.
            if (content === root.saved)
                return;
            root.saved = content;
            // Not under the cursor: the text being typed wins (saved next).
            if (!edit.focus)
                edit.text = content;
        }
        onLoadFailed: error => {
            // No note yet: the first save creates it.
            if (error === FileViewError.FileNotFound)
                root.loaded = true;
            else
                console.warn(`notes: cannot read ${root.path} (error ${error})`);
        }
    }

    // Typing: a thin accent frame around the text.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -root.pad / 2
        visible: root.typing
        // Pill themes (Matrix: 999) would make it an ellipse.
        radius: Math.min(root.theme.radius.control, root.pad)
        color: "transparent"
        border.width: 1
        border.color: root.theme.color.accent
    }

    Flickable {
        id: flick

        // Themes with screws, no title row: clear of the corners.
        readonly property bool screws: ["facade", "modulaire"].includes(root.theme.style.module) && root.inner.y <= root.pad

        anchors.fill: parent
        anchors.margins: screws ? 12 : 0
        clip: true
        contentWidth: width
        contentHeight: edit.height
        boundsBehavior: Flickable.StopAtBounds
        // Drags select text; the wheel (and the cursor) scroll.
        interactive: false

        // Keeps the cursor in view while typing.
        function follow(r: rect): void {
            if (r.y < contentY)
                contentY = r.y;
            else if (r.y + r.height > contentY + height)
                contentY = r.y + r.height - height;
        }

        WheelHandler {
            onWheel: event => {
                const max = Math.max(0, flick.contentHeight - flick.height);
                flick.contentY = Math.max(0, Math.min(max, flick.contentY - event.angleDelta.y / 120 * root.textSize * 3));
            }
        }

        // Typing, a tap under the lines written: the cursor at the end.
        MouseArea {
            width: flick.width
            height: Math.max(edit.height, flick.height)
            cursorShape: Qt.IBeamCursor
            onPressed: {
                edit.forceActiveFocus();
                edit.cursorPosition = edit.length;
            }
        }

        TextEdit {
            id: edit

            width: flick.width
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            selectByMouse: true
            color: root.theme.color.ink
            selectionColor: root.theme.color.accent
            selectedTextColor: root.theme.color.onAccent
            font.family: root.theme.font.family
            font.pixelSize: root.textSize
            onTextChanged: if (root.loaded && text !== root.saved) saveTimer.restart()
            onActiveFocusChanged: if (!activeFocus) root.save()
            onCursorRectangleChanged: if (activeFocus) flick.follow(cursorRectangle)
            Keys.onEscapePressed: root.leave()
        }
    }

    // Not typing: a tap starts (the text field would only take focus,
    // without the dashboard getting the keyboard).
    MouseArea {
        anchors.fill: flick
        enabled: !root.typing
        cursorShape: Qt.IBeamCursor
        onPressed: mouse => root.start(mouse.x, mouse.y)
    }

    ThemedText {
        anchors.top: parent.top
        width: parent.width
        visible: root.loaded && !edit.text
        wrapMode: Text.Wrap
        text: I18n.tr("notes.placeholder")
        color: root.theme.color.soft
        font.pixelSize: root.textSize
        verticalAlignment: Text.AlignTop
    }
}
