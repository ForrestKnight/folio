import QtQuick
import Folio 1.0

// Takes files dropped on a view's empty space into its folder, lighting up
// while they hover. A folder item in the view takes drops on itself first;
// where it refuses one (it's the folder being dropped, or the one the drop
// is already in), this refuses too, rather than catching the drop as it
// falls through and landing it in this folder instead.
DropArea {
    id: area

    property string folder
    // The list or grid whose items lie over this area.
    property Item items

    function overEmptySpace(x, y) {
        if (!items || !items.contentItem || typeof items.itemAt !== "function")
            return false
        const at = area.mapToItem(items.contentItem, x, y)
        const item = items.itemAt(at.x, at.y)
        return !(item && item.isDir)
    }

    function takes(drag) {
        return !!drag && overEmptySpace(drag.x, drag.y) && fileOps.canDrop(drag.urls, folder)
    }

    // Exclude folder items from hit-testing so Qt leaves this backdrop cleanly
    // over a refusing subfolder (clearing containsDrag and showing a forbidden
    // cursor) without putting the backdrop on its drag ignore list when the
    // pointer moves back to empty space.
    containmentMask: QtObject {
        function contains(point: point) : bool {
            return point.x >= 0 && point.y >= 0 && point.x < area.width && point.y < area.height
                && area.overEmptySpace(point.x, point.y)
        }
    }

    // A drag held still says nothing more, so a folder that springs open
    // under it never hears it arrive, and files let go of there went
    // nowhere. The window is told again where the drag is once this shows
    // another folder, and again as its items come in under the pointer.
    HeldDrag { id: held; item: area; view: area.items }
    onFolderChanged: held.schedule(true)
    Connections {
        target: area.items
        ignoreUnknownSignals: true
        function onCountChanged() { held.schedule(false) }
        function onModelChanged() { held.schedule(false) }
    }
    Connections {
        target: area.items && area.items.model instanceof QtObject ? area.items.model : null
        ignoreUnknownSignals: true
        function onModelReset() { held.schedule(false) }
        function onRowsInserted() { held.schedule(false) }
        function onRowsRemoved() { held.schedule(false) }
    }

    keys: ["text/uri-list"]
    onEntered: (drag) => { drag.accepted = takes(drag) }
    onPositionChanged: (drag) => { drag.accepted = takes(drag) }
    onDropped: (drop) => {
        if (!takes(drop))
            return
        fileOps.dropInto(drop.urls, folder)
        drop.accept(drop.supportedActions & Qt.MoveAction ? Qt.MoveAction : drop.proposedAction)
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        visible: area.containsDrag
        color: Qt.alpha(theme.accent, 0.05)
        border.width: 2
        border.color: theme.accent
        radius: Math.min(6, theme.radius)
    }
}
