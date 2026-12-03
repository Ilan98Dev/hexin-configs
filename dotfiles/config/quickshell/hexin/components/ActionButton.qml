import QtQuick
import QtQuick.Layouts
import qs.config

// Compact action button for Settings pages.
//
// `primary` uses the accent fill; `danger` uses a red wash. Both stay legible
// with every shipped palette because the foreground follows Theme.onAccent /
// Theme.text instead of a fixed white.
Rectangle {
    id: root

    property string label: ""
    property string glyph: ""
    property bool primary: false
    property bool danger: false

    signal clicked

    implicitWidth: row.implicitWidth + 22
    implicitHeight: 32
    radius: Theme.radiusSmall
    opacity: enabled ? 1 : 0.45

    readonly property color fg: primary ? Theme.onAccent : (danger ? Theme.red : Theme.text)

    color: !enabled ? Theme.surfaceHi
        : primary ? (ma.pressed ? Qt.darker(Theme.accent, 1.12)
                   : ma.containsMouse ? Qt.lighter(Theme.accent, 1.10)
                   : Theme.accent)
        : ma.pressed ? Theme.pressed
        : danger ? (ma.containsMouse ? Qt.alpha(Theme.red, 0.28) : Qt.alpha(Theme.red, 0.14))
        : (ma.containsMouse ? Theme.hover : Theme.surfaceHi)

    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Glyph {
            visible: root.glyph !== ""
            text: root.glyph
            color: root.fg
            font.pixelSize: Theme.fontSmall + 2
        }
        Txt {
            text: root.label
            color: root.fg
            font.bold: root.primary
            font.pixelSize: Theme.fontSmall + 1
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
