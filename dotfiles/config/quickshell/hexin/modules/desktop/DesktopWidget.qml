import QtQuick
import qs.config

// One desktop widget: a small draggable block placed straight on the
// wallpaper. The owner supplies the content and this item sizes itself to it;
// the drag gesture lives here so every widget behaves the same way.
Item {
    id: root

    property string widgetId: ""
    property int edgeMargin: 4
    property bool draggable: true
    property bool snapToGrid: false
    property real gridSize: 40

    readonly property bool hovered: dragArea.containsMouse
    readonly property bool dragging: dragArea.activeDrag
    readonly property bool active: hovered || dragging

    signal moved(string id, real x, real y)
    signal contextRequested(string id, real x, real y)

    default property alias content: contentHost.data

    implicitWidth: contentHost.childrenRect.width
    implicitHeight: contentHost.childrenRect.height
    // Collapse hidden widgets so they never take input.
    width: visible ? implicitWidth : 0
    height: visible ? implicitHeight : 0
    opacity: Config.desktop.opacity

    z: dragging ? 100 : (hovered ? 10 : 0)

    Item {
        id: contentHost
    }

    // A quiet outline on hover: the only hint needed that the widget can be
    // grabbed, and it disappears as soon as the pointer leaves.
    Rectangle {
        anchors.fill: parent
        visible: root.active && root.draggable
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Theme.accent, root.dragging ? 0.85 : 0.55)
        radius: Theme.radiusSmall + 2

        Behavior on border.color {
            ColorAnimation {
                duration: Theme.animFast
            }
        }
    }

    // Manual drag instead of MouseArea's Drag group: mapping the pointer into
    // the window every move keeps the grab offset stable even as the widget
    // itself moves under the cursor.
    MouseArea {
        id: dragArea

        anchors.fill: parent
        enabled: root.draggable
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: activeDrag ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        property bool activeDrag: false
        property bool rightPress: false
        property bool didDrag: false
        property real pressX: 0
        property real pressY: 0
        property real originX: 0
        property real originY: 0

        function clamp(value, low, high) {
            return Math.max(low, Math.min(high, value));
        }

        function onClicked(mouse) {
            if (mouse.button !== Qt.RightButton || !root.parent)
                return;
            const point = mapToItem(root.parent, mouse.x, mouse.y);
            root.contextRequested(root.widgetId, point.x, point.y);
        }

        function onPressed(mouse) {
            if (!root.parent)
                return;

            // Only a right press opens the menu; a left press (or a platform
            // that reports NoButton for a tap) starts a drag.
            rightPress = mouse.button === Qt.RightButton;
            if (rightPress)
                return;

            const point = mapToItem(root.parent, mouse.x, mouse.y);
            pressX = point.x;
            pressY = point.y;
            originX = root.x;
            originY = root.y;
            didDrag = false;
            activeDrag = false;
        }

        function onPositionChanged(mouse) {
            if (rightPress || !root.parent)
                return;
            // `pressed` is the normal case; the button mask keeps the drag
            // alive if the platform reports the grab as canceled mid-move.
            if (!pressed && !(mouse.buttons & Qt.LeftButton))
                return;

            const point = mapToItem(root.parent, mouse.x, mouse.y);
            const dx = point.x - pressX;
            const dy = point.y - pressY;
            if (!didDrag && Math.abs(dx) + Math.abs(dy) < 6)
                return;

            didDrag = true;
            activeDrag = true;
            root.x = clamp(originX + dx, root.edgeMargin, Math.max(root.edgeMargin, root.parent.width - root.width - root.edgeMargin));
            root.y = clamp(originY + dy, root.edgeMargin, Math.max(root.edgeMargin, root.parent.height - root.height - root.edgeMargin));
        }

        function onReleased() {
            if (didDrag) {
                if (root.snapToGrid && root.gridSize > 0) {
                    const step = root.gridSize;
                    root.x = clamp(Math.round(root.x / step) * step, root.edgeMargin, Math.max(root.edgeMargin, root.parent.width - root.width - root.edgeMargin));
                    root.y = clamp(Math.round(root.y / step) * step, root.edgeMargin, Math.max(root.edgeMargin, root.parent.height - root.height - root.edgeMargin));
                }
                root.moved(root.widgetId, root.x, root.y);
            }
            rightPress = false;
            activeDrag = false;
            didDrag = false;
        }

        function onCanceled() {
            rightPress = false;
            activeDrag = false;
        }
    }
}
