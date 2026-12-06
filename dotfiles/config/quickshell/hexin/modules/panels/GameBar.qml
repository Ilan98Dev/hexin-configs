import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components

// Game Bar telemetry & quick-tuning drawer.
// Opened from the bar's GAME pill, `qs ipc call actions gameBar`, or the
// `quickshell:gamebar` global shortcut.
Rectangle {
    id: root

    property int maxHeight: 800
    // Room for "100% · 105°C" without the readout overlapping the bar.
    readonly property int meterValueWidth: Math.max(48, Math.round(Theme.fontSize * 7.7))

    implicitWidth: 380
    implicitHeight: Math.min(maxHeight, col.implicitHeight + 32)
    radius: Theme.radius
    color: Theme.bg
    border.width: 1
    border.color: Theme.border
    clip: true

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Theme.anim
            easing.type: Easing.OutCubic
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: Theme.anim
        }
    }
    Behavior on border.color {
        ColorAnimation {
            duration: Theme.anim
        }
    }

    MouseArea {
        anchors.fill: parent
    }

    Flickable {
        id: flick
        anchors {
            fill: parent
            margins: 16
        }
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: col
            width: flick.width
            spacing: 12

            // ───── header ─────
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Glyph {
                    text: Icons.gamepad
                    color: Actions.gameMode ? Theme.green : Theme.accent
                    font.pixelSize: Theme.fontLarge + 2
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Txt {
                        text: "Game Bar"
                        font.pixelSize: Theme.fontLarge
                        font.bold: true
                    }
                    Txt {
                        text: Actions.gameMode ? "Chrome stripped · live telemetry" : "Telemetry & quick performance controls"
                        color: Actions.gameMode ? Theme.green : Theme.subtext
                        font.pixelSize: Theme.fontSmall
                    }
                }
                IconButton {
                    glyph: Icons.cog
                    onClicked: {
                        Panels.settingsPage = "power";
                        Panels.openSettings();
                    }
                }
            }

            // ───── telemetry meters ─────
            Card {
                Layout.fillWidth: true
                spacing: 8

                Meter {
                    Layout.fillWidth: true
                    glyph: Icons.cpu
                    label: "CPU"
                    value: SysStats.cpu
                    barColor: Theme.blue
                    valueWidth: root.meterValueWidth
                    valueText: Math.round(SysStats.cpu * 100) + "%" + (SysStats.cpuTempC > 0 ? " · " + SysStats.cpuTempC + "°C" : "")
                }
                Meter {
                    Layout.fillWidth: true
                    glyph: Icons.ram
                    label: "RAM"
                    value: SysStats.mem
                    barColor: Theme.green
                    valueWidth: root.meterValueWidth
                    valueText: SysStats.gb(SysStats.memUsed)
                }
                Meter {
                    visible: SysStats.gpuLoad >= 0 || SysStats.gpuTempC > 0
                    Layout.fillWidth: true
                    glyph: Icons.desktop
                    label: "GPU"
                    value: SysStats.gpuLoad >= 0 ? Math.min(1, SysStats.gpuLoad / 100) : Math.min(1, SysStats.gpuTempC / 100)
                    barColor: Theme.accent
                    valueWidth: root.meterValueWidth
                    valueText: {
                        const parts = [];
                        if (SysStats.gpuLoad >= 0)
                            parts.push(SysStats.gpuLoad + "%");
                        if (SysStats.gpuTempC > 0)
                            parts.push(SysStats.gpuTempC + "°C");
                        return parts.join(" · ");
                    }
                }
                Meter {
                    visible: Power.present
                    Layout.fillWidth: true
                    glyph: Power.icon
                    label: "BAT"
                    value: Power.percent / 100
                    barColor: Power.charging ? Theme.green : (Power.low ? Theme.red : Theme.accent)
                    valueWidth: root.meterValueWidth
                    valueText: Power.percent + "%" + (Power.charging ? " ⚡" : "")
                }

                RowLayout {
                    visible: SysStats.fanRpm >= 0 || SysStats.powerWatts > 0
                    Layout.fillWidth: true
                    spacing: 10

                    Txt {
                        visible: SysStats.fanRpm >= 0
                        text: "Fan " + SysStats.fanRpm + " RPM"
                        color: Theme.subtext
                        font.pixelSize: Theme.fontSmall
                    }
                    Txt {
                        visible: SysStats.powerWatts > 0
                        text: "Draw " + SysStats.powerWatts.toFixed(1) + " W"
                        color: Theme.subtext
                        font.pixelSize: Theme.fontSmall
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                }
            }

            // ───── power profile ─────
            Card {
                visible: Power.hasProfiles
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true

                    Txt {
                        text: "Power profile"
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    Txt {
                        visible: Config.power.gameBoost
                        text: "Auto-boost on"
                        color: Theme.accent
                        font.pixelSize: Theme.fontSmall
                    }
                }

                Segmented {
                    Layout.fillWidth: true
                    options: [
                        { label: "Saver", value: "saver" },
                        { label: "Balanced", value: "balanced" },
                        { label: "Performance", value: "performance" }
                    ]
                    current: Power.profileKey
                    onSelected: v => Power.setProfile(v)
                }
            }

            // ───── gaming toggles ─────
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 8
                rowSpacing: 8

                Tile {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 100
                    glyph: Icons.gamepad
                    title: "Game Mode"
                    subtitle: Actions.gameMode ? "Active" : "Off"
                    active: Actions.gameMode
                    onClicked: Actions.gameMode = !Actions.gameMode
                }
                Tile {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 100
                    glyph: Notifs.dnd ? Icons.bellSlash : Icons.bell
                    title: "Silence Alerts"
                    subtitle: Notifs.dnd ? "DND On" : "DND Off"
                    active: Notifs.dnd
                    onClicked: Notifs.toggleDnd()
                }
                Tile {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 100
                    glyph: Icons.coffee
                    title: "Keep Awake"
                    subtitle: Actions.caffeine ? "Caffeine On" : "Off"
                    active: Actions.caffeine
                    onClicked: Actions.caffeine = !Actions.caffeine
                }
                Tile {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 100
                    glyph: Icons.moon
                    title: "Night Light"
                    subtitle: Actions.nightLight ? Config.controlPanel.nightLightTemp + " K" : "Off"
                    active: Actions.nightLight
                    onClicked: Actions.nightLight = !Actions.nightLight
                }
            }

            // ───── capture & audio ─────
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                ActionButton {
                    Layout.fillWidth: true
                    label: "Screenshot"
                    glyph: Icons.camera
                    onClicked: Actions.screenshot()
                }
                ActionButton {
                    Layout.fillWidth: true
                    label: Recorder.recording ? ("Stop " + Recorder.elapsedLabel) : "Record"
                    glyph: Recorder.recording ? Icons.stop : Icons.record
                    danger: Recorder.recording
                    onClicked: Recorder.startDefault()
                }
                ActionButton {
                    label: Audio.muted ? "Unmute" : "Mute"
                    glyph: Audio.muted ? Icons.volumeMute : Icons.volumeHigh
                    onClicked: Audio.toggleMute()
                }
            }
        }
    }
}
