import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

// Desktop widgets: clock, system readings, now playing and battery.
//
// Lives on WlrLayer.Bottom, so it sits above the wallpaper and below every
// normal window. The surface is click-through (an empty input mask), which
// means it never steals a click from a window or the desktop.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win

        required property var modelData

        readonly property string pos: Config.desktop.position
        readonly property bool isTop: pos.startsWith("top")
        readonly property bool isLeft: pos.endsWith("left")
        readonly property real scale: Math.max(0.6, Config.desktop.scale)

        screen: modelData
        visible: Config.desktop.enabled
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        focusable: false
        mask: Region {}

        implicitWidth: Math.round(380 * scale)
        implicitHeight: content.implicitHeight + 32

        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "qs-desktop-widgets"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: isTop
            bottom: !isTop
            left: isLeft
            right: !isLeft
        }
        margins {
            top: isTop ? 32 : 0
            bottom: !isTop ? 32 : 0
            left: isLeft ? 32 : 0
            right: !isLeft ? 32 : 0
        }

        SystemClock {
            id: clock
            precision: Config.desktop.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
        }

        readonly property string timeText: Qt.formatDateTime(clock.date, Config.desktop.clock24h ? (Config.desktop.clockSeconds ? "HH:mm:ss" : "HH:mm") : (Config.desktop.clockSeconds ? "h:mm:ss AP" : "h:mm AP"))
        readonly property string dateText: Qt.formatDateTime(clock.date, "dddd d MMMM")

        // ── wallpaper-aware clock colour ──────────────────────────────
        // The clock sits straight on the wallpaper, so pick black or white
        // from the actual pixels behind it instead of assuming a dark theme.
        readonly property string wallpaperSource: {
            if (Config.wallpaper.type === "default")
                return Config.defaultWallpaper.toString();
            if (Config.wallpaper.type === "image" && Config.wallpaper.image) {
                const p = String(Config.wallpaper.image);
                return p.indexOf("://") >= 0 ? p : "file://" + p;
            }
            return "";
        }
        property bool clockOnLight: Theme.luminance(Theme.base) > 0.55
        readonly property color clockColor: clockOnLight ? "#101014" : "#ffffff"
        readonly property color clockHalo: clockOnLight ? Qt.alpha("#ffffff", 0.65) : Qt.alpha("#000000", 0.5)
        readonly property color dateColor: clockOnLight ? Qt.alpha("#101014", 0.85) : Qt.alpha("#ffffff", 0.82)

        function srgb(c) {
            c /= 255;
            return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
        }

        function requestSample() {
            sampleTimer.restart();
        }

        // Average the wallpaper pixels behind the clock/date block. The image
        // is cropped the same way Wallpaper.qml draws it (PreserveAspectCrop)
        // and the theme's dim scrim is composited in before measuring.
        function paintSample(canvas) {
            const img = wallpaperImage;
            if (img.status !== Image.Ready || img.implicitWidth <= 0 || img.implicitHeight <= 0)
                return;
            const screenW = win.screen ? win.screen.width : 0;
            const screenH = win.screen ? win.screen.height : 0;
            if (screenW <= 0 || screenH <= 0)
                return;

            const s = Math.max(screenW / img.implicitWidth, screenH / img.implicitHeight);
            const drawW = img.implicitWidth * s;
            const drawH = img.implicitHeight * s;
            const offX = (screenW - drawW) / 2;
            const offY = (screenH - drawH) / 2;

            // Widget and clock-block rectangles on screen (32px margins).
            const wx = win.isLeft ? 32 : screenW - 32 - win.width;
            const wy = win.isTop ? 32 : screenH - 32 - win.height;
            const rx = wx + 16;
            const ry = wy + 16;
            const rw = Math.max(1, win.width - 32);
            const rh = Math.max(1, Math.round(96 * win.scale));

            let ix = (rx - offX) / s;
            let iy = (ry - offY) / s;
            let iw = rw / s;
            let ih = rh / s;
            ix = Math.max(0, Math.min(img.implicitWidth - 1, ix));
            iy = Math.max(0, Math.min(img.implicitHeight - 1, iy));
            iw = Math.min(img.implicitWidth - ix, Math.max(1, iw));
            ih = Math.min(img.implicitHeight - iy, Math.max(1, ih));

            const ctx = canvas.getContext("2d");
            ctx.clearRect(0, 0, 8, 8);
            ctx.imageSmoothingEnabled = true;
            ctx.drawImage(img, ix, iy, iw, ih, 0, 0, 8, 8);
            const data = ctx.getImageData(0, 0, 8, 8).data;

            // Wallpaper.qml paints rgba(0.05, 0.04, 0.09, dim) over the picture.
            const dim = Math.max(0, Math.min(0.8, Config.wallpaper.dim));
            const sr = 13, sg = 10, sb = 23;
            let lum = 0;
            let n = 0;
            for (let i = 0; i < data.length; i += 4) {
                if (data[i + 3] < 8)
                    continue;
                const r = data[i] * (1 - dim) + sr * dim;
                const g = data[i + 1] * (1 - dim) + sg * dim;
                const b = data[i + 2] * (1 - dim) + sb * dim;
                lum += 0.2126 * srgb(r) + 0.7152 * srgb(g) + 0.0722 * srgb(b);
                n++;
            }
            if (n === 0)
                return;
            // WCAG crossover: black text wins above ~0.18 relative luminance.
            win.clockOnLight = lum / n > 0.18;
        }

        onWallpaperSourceChanged: {
            clockOnLight = Theme.luminance(Theme.base) > 0.55;
            requestSample();
        }
        onWidthChanged: requestSample()
        onHeightChanged: requestSample()
        onScaleChanged: requestSample()

        Connections {
            target: Config.wallpaper
            function onDimChanged() {
                win.requestSample();
            }
        }

        Image {
            id: wallpaperImage
            source: win.wallpaperSource
            asynchronous: true
            cache: true
            visible: false
            onStatusChanged: if (status === Image.Ready) win.requestSample()
        }

        Canvas {
            id: sampler
            width: 8
            height: 8
            x: 0
            y: 0
            opacity: 0.01
            onPaint: win.paintSample(sampler)
        }

        Timer {
            id: sampleTimer
            interval: 120
            onTriggered: sampler.requestPaint()
        }


        ColumnLayout {
            id: content

            anchors {
                fill: parent
                margins: 16
            }
            spacing: Math.round(10 * win.scale)
            opacity: Config.desktop.opacity

            Txt {
                visible: Config.desktop.showClock
                text: win.timeText
                color: win.clockColor
                font.pixelSize: Math.round(64 * win.scale)
                font.bold: true
                // Halo in the opposite tone keeps the clock readable while the
                // wallpaper-aware colour settles on busy art.
                style: Text.Outline
                styleColor: win.clockHalo
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
            }

            Txt {
                visible: Config.desktop.showDate
                text: win.dateText
                color: win.dateColor
                font.pixelSize: Math.round(15 * win.scale)
                style: Text.Outline
                styleColor: win.clockHalo
                Layout.fillWidth: true
                Layout.topMargin: -Math.round(8 * win.scale)
                horizontalAlignment: Text.AlignRight
            }

            Card {
                visible: Config.desktop.showStats
                strong: true
                Layout.fillWidth: true
                spacing: 6

                Meter {
                    Layout.fillWidth: true
                    glyph: Icons.cpu
                    label: "CPU"
                    value: SysStats.cpu
                    barColor: Theme.accent
                    valueText: Math.round(SysStats.cpu * 100) + "%"
                }
                Meter {
                    Layout.fillWidth: true
                    glyph: Icons.ram
                    label: "RAM"
                    value: SysStats.mem
                    barColor: Theme.green
                    valueText: Math.round(SysStats.mem * 100) + "%"
                }
                Meter {
                    Layout.fillWidth: true
                    glyph: Icons.disk
                    label: "Disk"
                    value: SysStats.disk
                    barColor: Theme.yellow
                    valueText: Math.round(SysStats.disk * 100) + "%"
                }
            }

            Card {
                visible: Config.desktop.showMedia && Media.player !== null && Media.title !== ""
                strong: true
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Glyph {
                        text: Media.playing ? Icons.pause : Icons.play
                        color: Theme.accent
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Txt {
                            text: Media.title
                            font.bold: true
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Txt {
                            visible: Media.artist !== ""
                            text: Media.artist
                            color: Theme.subtext
                            font.pixelSize: Theme.fontSmall
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }
            }

            Card {
                visible: Config.desktop.showBattery && Power.present
                strong: true
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Glyph {
                        text: Power.icon
                        color: Power.color
                    }
                    Txt {
                        text: "Battery"
                        Layout.fillWidth: true
                    }
                    Txt {
                        text: Power.percent + "%"
                        color: Power.color
                        font.bold: true
                    }
                }
                Txt {
                    visible: Power.eta !== ""
                    text: Power.eta
                    color: Theme.subtext
                    font.pixelSize: Theme.fontSmall
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                }
            }
        }
    }
}
