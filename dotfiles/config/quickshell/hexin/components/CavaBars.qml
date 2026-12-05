import QtQuick
import qs.config

// A compact bar equaliser fed by services/Cava.qml. Bars are always drawn
// (at a short resting height) so the music widget keeps its shape when nothing
// is playing or cava is still starting.
Item {
    id: root

    property var levels: []
    property int barCount: 14
    property int gap: 2
    property real minBar: 3

    readonly property real barWidth: Math.max(1, (width - gap * (barCount - 1)) / barCount)

    implicitHeight: 20
    implicitWidth: 200
    clip: false

    Row {
        anchors.fill: parent
        spacing: root.gap

        Repeater {
            model: root.barCount

            Item {
                required property int index

                width: root.barWidth
                height: root.height

                readonly property real level: root.levels && index < root.levels.length
                    ? Math.max(0, Math.min(1, root.levels[index]))
                    : 0
                readonly property real shown: Math.pow(level, 0.7)

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(root.minBar, Math.round(parent.height * parent.shown))
                    radius: width / 2
                    color: Theme.accent
                    opacity: 0.3 + 0.7 * parent.shown

                    Behavior on height {
                        NumberAnimation {
                            duration: 80
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
    }
}
