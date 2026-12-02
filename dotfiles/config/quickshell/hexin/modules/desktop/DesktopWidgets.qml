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
                font.pixelSize: Math.round(64 * win.scale)
                font.bold: true
                // The clock sits straight on the wallpaper; an outline in the
                // theme base colour keeps it readable on light and dark art.
                style: Text.Outline
                styleColor: Qt.alpha(Theme.base, 0.75)
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
            }

            Txt {
                visible: Config.desktop.showDate
                text: win.dateText
                color: Theme.subtext
                font.pixelSize: Math.round(15 * win.scale)
                style: Text.Outline
                styleColor: Qt.alpha(Theme.base, 0.75)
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
