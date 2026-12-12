import QtQuick
import QtQuick.Effects
import qs.config

// The Hexin brand mark.
//
// The default image is the wolf (`assets/logo.png`). HexinAgent keeps the
// original star via `agent: true` (`assets/agent-logo.png`).
//
// Callers that have their own "ASCII" logo can pass `useImage: false` and a
// `glyph`; the bar launcher does this when Config.bar.launcherIcon is set.
//
// `adaptive: true` is for the bar and HexinAgent: while any preset other than
// the house Hexin palette is selected, the mark is desaturated and tinted with
// the current accent so it sits with the rest of the theme.
Item {
    id: root

    property int size: 24
    // Leave true for the image; set false to draw the glyph instead.
    property bool useImage: true
    // Use the star instead of the wolf (HexinAgent).
    property bool agent: false
    // Follow non-Hexin presets with a greyscale, accent-tinted mark.
    property bool adaptive: false
    property string glyph: Icons.rocket
    property color glyphColor: Theme.accent
    property int glyphSize: Math.round(size * 0.62)

    readonly property bool tinted: root.adaptive && Config.appearance.preset !== "Hexin"
    readonly property url imageSource: Qt.resolvedUrl(root.agent ? "../assets/agent-logo.png" : "../assets/logo.png")

    implicitWidth: size
    implicitHeight: size

    Image {
        id: image
        anchors.fill: parent
        // MultiEffect draws the image; keeping this invisible prevents a
        // double draw and lets the tint apply everywhere.
        visible: false
        source: root.imageSource
        sourceSize.width: Math.max(64, root.size * 2)
        sourceSize.height: Math.max(64, root.size * 2)
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
    }

    MultiEffect {
        anchors.fill: parent
        visible: root.useImage
        source: image
        saturation: root.tinted ? 0.0 : 1.0
        colorization: root.tinted ? 0.8 : 0.0
        colorizationColor: Theme.accent

        Behavior on saturation {
            NumberAnimation {
                duration: Theme.animFast
            }
        }
        Behavior on colorization {
            NumberAnimation {
                duration: Theme.animFast
            }
        }
        Behavior on colorizationColor {
            ColorAnimation {
                duration: Theme.animFast
            }
        }
    }

    Glyph {
        anchors.centerIn: parent
        visible: !root.useImage
        text: root.glyph
        color: root.glyphColor
        font.pixelSize: root.glyphSize
    }
}
