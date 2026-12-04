import QtQuick

// Applies a per-widget scale without disturbing the layout maths: the content
// is scaled from the top-left, and this wrapper reports the scaled bounds so
// DesktopWidget can size and clamp the widget correctly.
Item {
    id: root

    property real factor: 1
    default property alias content: host.data

    implicitWidth: host.childrenRect.width * factor
    implicitHeight: host.childrenRect.height * factor
    width: implicitWidth
    height: implicitHeight

    Item {
        id: host

        transform: Scale {
            origin.x: 0
            origin.y: 0
            xScale: root.factor
            yScale: root.factor
        }
    }
}
