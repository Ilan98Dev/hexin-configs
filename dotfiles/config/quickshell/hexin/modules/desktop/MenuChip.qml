import QtQuick
import qs.config
import qs.components

// Small selectable chip used by the desktop widget context menu.
Rectangle {
    id: root

    property string label: ""
    property bool on: false

    signal clicked

    width: lbl.implicitWidth + 16
    height: 26
    radius: Theme.radiusSmall - 2
    color: on ? Theme.accent : (ma.containsMouse ? Theme.hover : Theme.surfaceHi)

    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
        }
    }

    Txt {
        id: lbl
        anchors.centerIn: parent
        text: root.label
        color: root.on ? Theme.onAccent : Theme.text
        font.pixelSize: Theme.fontSmall
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
