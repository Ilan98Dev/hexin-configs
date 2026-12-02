import QtQuick
import QtQuick.Layouts
import qs.config

// Rounded surface; children are stacked in a column.
Rectangle {
    id: root

    default property alias content: lay.data
    property int padding: 12
    property alias spacing: lay.spacing
    // Desktop widgets sit directly on the wallpaper, so they can opt into a
    // denser background instead of the usual translucent panel surface.
    property bool strong: false

    implicitHeight: lay.implicitHeight + padding * 2
    radius: Theme.radiusSmall + 2
    color: strong ? Theme.cardStrong : Theme.card
    border.width: strong ? 1 : 0
    border.color: Theme.border

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim
        }
    }

    ColumnLayout {
        id: lay
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: root.padding
        }
        spacing: 8
    }
}
