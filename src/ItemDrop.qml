import QtQuick

// Files dropped on a folder (a row, a tile or a sidebar place) land inside it,
// or in the trash when `trashes` is set: moved within a drive and copied to
// another, or as Ctrl (copy) and Shift (move) say. Holding files over a folder springs it
// open after a second, blinking its highlight on the way.
DropArea {
    id: area

    // The folder files drop into (empty disables folder drops).
    property string folder: ""
    // Trash takes dropped files instead of moving them into a folder, and never
    // springs open.
    property bool trashes: false
    // Which pane's file work handles the drop (the sidebar follows the active pane).
    property var ops: fileOps

    // Highlight for the drag, off during SpringOpen's blinks.
    readonly property bool lit: containsDrag && spring.lit
    signal opened()

    anchors.fill: parent
    enabled: folder.length > 0 || trashes
    keys: ["text/uri-list"]

    // What a drop here would do is said in the window while it's held
    // here: copy or move, as Ctrl and Shift choose.
    onEntered: (drag) => {
        drag.accepted = trashes ? drag.hasUrls : ops.canDrop(drag.urls, folder)
        if (drag.accepted && !trashes) {
            hovering = folder
            ops.hoverDrop(drag.urls, folder)
        }
    }
    // The folder the hint was last given for: taken back when the drag
    // leaves, and when this goes or is given another folder under it (a
    // folder springing open replaces the view), which nothing else says.
    property string hovering: ""
    function unhover() {
        if (hovering.length === 0)
            return
        ops.leaveDrop(hovering)
        hovering = ""
    }
    onExited: unhover()
    onFolderChanged: unhover()
    Component.onDestruction: unhover()
    onDropped: (drop) => {
        unhover()
        let moved = false
        if (trashes) {
            if (!drop.hasUrls)
                return
            ops.trash(ops.localPaths(drop.urls))
            moved = true
        } else {
            if (!ops.canDrop(drop.urls, folder))
                return
            moved = ops.dropMoves(drop.urls, folder)
            ops.dropInto(drop.urls, folder)
        }
        // The app the files came from hears what was done with them: one
        // that removes what was moved mustn't hear of a move when they
        // were copied (Ctrl held, or onto another drive).
        // One that offers only a move is told nothing was done to its files,
        // which is so: they were copied, and are still where they were.
        drop.accept(moved && (drop.supportedActions & Qt.MoveAction) ? Qt.MoveAction
                    : drop.supportedActions & Qt.CopyAction ? Qt.CopyAction
                    : moved ? drop.proposedAction : Qt.IgnoreAction)
    }

    SpringOpen {
        id: spring
        held: area.containsDrag && !area.trashes
        onOpened: area.opened()
    }
}
