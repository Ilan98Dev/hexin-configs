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
// the house Hexin palette is selected, the mark is rendered as a monochrome,
// accent-tinted glyph. The tint is lightened or darkened until it clears the
// bar background, so dark accent colours (for example a Matugen palette) stay
// visible instead of blending into the pill.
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

    // Keep the tint recognisably the theme accent, but give it enough
    // luminance to read on the current base colour. We blend towards white on
    // dark bases and towards black on light ones, so a muddy accent (or a
    // near-white yellow) never disappears into the pill.
    function readableTint(c, bg) {
        const dark = Theme.luminance(bg) < 0.5;
        const target = dark ? 0.62 : 0.36;
        const l0 = Theme.luminance(c);
        if (dark ? l0 >= target : l0 <= target)
            return c;
        const towards = dark ? 1.0 : 0.0;
        let lo = 0;
        let hi = 1;
        for (let i = 0; i < 10; i++) {
            const t = (lo + hi) * 0.5;
            const r = c.r + (towards - c.r) * t;
            const g = c.g + (towards - c.g) * t;
            const b = c.b + (towards - c.b) * t;
            const l = 0.299 * r + 0.587 * g + 0.114 * b;
            if (dark ? l < target : l > target)
                lo = t;
            else
                hi = t;
        }
        return Qt.rgba(c.r + (towards - c.r) * hi, c.g + (towards - c.g) * hi, c.b + (towards - c.b) * hi, 1);
    }

    readonly property color tintColor: readableTint(Theme.accent, Theme.base)
    readonly property real tintBrightness: Theme.luminance(Theme.base) < 0.5 ? 0.12 : -0.08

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
        // 0 is the artwork's natural saturation; positive values oversaturate
        // and negative values desaturate.
        saturation: 0.0
        colorization: root.tinted ? 1.0 : 0.0
        colorizationColor: root.tintColor
        brightness: root.tinted ? root.tintBrightness : 0.0

        Behavior on colorization {
            NumberAnimation {
                duration: Theme.animFast
            }
        }
        Behavior on brightness {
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
