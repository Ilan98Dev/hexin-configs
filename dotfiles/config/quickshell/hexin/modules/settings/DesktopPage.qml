import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

SettingsPage {
    title: "Desktop"
    subtitle: "Quiet widgets on the wallpaper: a clock, live readings, now playing and the battery. Drag any of them where you want."

    SettingRow {
        title: "Desktop widgets"
        description: "Drawn on their own layer between the wallpaper and normal windows. Drag any widget to move it; the bar and normal windows still sit above and take clicks first."

        Toggle {
            checked: Config.desktop.enabled
            onToggled: v => Config.desktop.enabled = v
        }
    }

    SectionLabel {
        text: "Placement"
    }

    SettingRow {
        title: "Global scale"
        description: "Multiplies every widget size. Individual sizes are below."

        ValueSlider {
            from: 0.75
            to: 1.5
            step: 0.05
            decimals: 2
            suffix: "×"
            value: Config.desktop.scale
            onMoved: v => Config.desktop.scale = v
        }
    }

    SettingRow {
        title: "Opacity"

        ValueSlider {
            from: 0.4
            to: 1.0
            step: 0.02
            decimals: 2
            value: Config.desktop.opacity
            onMoved: v => Config.desktop.opacity = v
        }
    }

    SettingRow {
        title: "Widget positions"
        description: "Each widget remembers where you drop it, per monitor. Reset puts the other widgets back in the bottom-right corner and the music widget bottom-centre."

        ActionButton {
            label: "Reset positions"
            glyph: Icons.refresh
            onClicked: Config.desktop.layout = "{}"
        }
    }

    SectionLabel {
        text: "Grid"
    }

    SettingRow {
        title: "Snap to grid"
        description: "Show a grid while dragging and snap the widget to it when you let go."

        Toggle {
            checked: Config.desktop.snapToGrid
            onToggled: v => Config.desktop.snapToGrid = v
        }
    }

    SettingRow {
        title: "Grid size"
        description: "Spacing of the snap grid."

        ValueSlider {
            from: 20
            to: 80
            step: 4
            decimals: 0
            suffix: " px"
            value: Config.desktop.gridSize
            onMoved: v => Config.desktop.gridSize = Math.round(v)
        }
    }

    SectionLabel {
        text: "Widgets"
    }

    SettingRow {
        title: "Clock"

        Toggle {
            checked: Config.desktop.showClock
            onToggled: v => Config.desktop.showClock = v
        }
    }

    SettingRow {
        title: "Date"

        Toggle {
            checked: Config.desktop.showDate
            onToggled: v => Config.desktop.showDate = v
        }
    }

    SettingRow {
        title: "System readings"
        description: "CPU, memory and root-disk usage."

        Toggle {
            checked: Config.desktop.showStats
            onToggled: v => Config.desktop.showStats = v
        }
    }

    SettingRow {
        title: "Now playing"
        description: "Always visible, with a live cava equaliser. Shows “Nothing playing” until a player has a track."

        Toggle {
            checked: Config.desktop.showMedia
            onToggled: v => Config.desktop.showMedia = v
        }
    }

    SettingRow {
        title: "Battery"
        description: "Shown only on a machine with a battery."

        Toggle {
            checked: Config.desktop.showBattery
            onToggled: v => Config.desktop.showBattery = v
        }
    }

    SectionLabel {
        text: "Widget sizes"
    }

    SettingRow {
        title: "Clock size"

        ValueSlider {
            from: 0.6
            to: 1.8
            step: 0.05
            decimals: 2
            suffix: "×"
            value: Config.desktop.clockScale
            onMoved: v => Config.desktop.clockScale = v
        }
    }

    SettingRow {
        title: "System readings size"

        ValueSlider {
            from: 0.6
            to: 1.8
            step: 0.05
            decimals: 2
            suffix: "×"
            value: Config.desktop.statsScale
            onMoved: v => Config.desktop.statsScale = v
        }
    }

    SettingRow {
        title: "Now playing size"

        ValueSlider {
            from: 0.6
            to: 1.8
            step: 0.05
            decimals: 2
            suffix: "×"
            value: Config.desktop.mediaScale
            onMoved: v => Config.desktop.mediaScale = v
        }
    }

    SettingRow {
        title: "Battery size"

        ValueSlider {
            from: 0.6
            to: 1.8
            step: 0.05
            decimals: 2
            suffix: "×"
            value: Config.desktop.batteryScale
            onMoved: v => Config.desktop.batteryScale = v
        }
    }

    SectionLabel {
        text: "Clock"
    }

    SettingRow {
        title: "Clock style"
        description: "Horizontal is the classic digital clock, Vertical is the Pixel clock with four oversized digits, and Cookie is the Material You analog face."

        Segmented {
            options: [
                {
                    label: "Horizontal",
                    value: "horizontal"
                },
                {
                    label: "Vertical",
                    value: "vertical"
                },
                {
                    label: "Cookie",
                    value: "cookie"
                }
            ]
            current: Config.desktop.clockStyle
            onSelected: v => Config.desktop.clockStyle = v
        }
    }

    SettingRow {
        title: "24-hour time"

        Toggle {
            checked: Config.desktop.clock24h
            onToggled: v => Config.desktop.clock24h = v
        }
    }

    SettingRow {
        title: "Seconds"

        Toggle {
            checked: Config.desktop.clockSeconds
            onToggled: v => Config.desktop.clockSeconds = v
        }
    }

    Card {
        Layout.fillWidth: true
        spacing: 4

        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.subtext
            text: "Right-click any widget on the desktop to change its clock style or size, reset its position, or hide it. The clock text aligns to the nearest side of the screen as you move it."
        }
    }
}
