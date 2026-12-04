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
        title: "Default corner"
        description: "Used for widgets you have not dragged yet. Move a widget on the desktop to place it."

        Segmented {
            options: [
                {
                    label: "Top left",
                    value: "top-left"
                },
                {
                    label: "Top right",
                    value: "top-right"
                },
                {
                    label: "Bottom left",
                    value: "bottom-left"
                },
                {
                    label: "Bottom right",
                    value: "bottom-right"
                }
            ]
            current: Config.desktop.position
            onSelected: v => Config.desktop.position = v
        }
    }

    SettingRow {
        title: "Widget positions"
        description: "Each widget remembers where you drop it, per monitor. Reset puts them back in the default corner."

        ActionButton {
            label: "Reset positions"
            glyph: Icons.refresh
            onClicked: Config.desktop.layout = "{}"
        }
    }

    SettingRow {
        title: "Scale"
        description: "Grows the clock and the cards together."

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
        description: "Shown only while a media player has a track."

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
        text: "Clock"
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
            text: "The widgets use the same palette as the rest of the shell, so a wallpaper change with Auto (Matugen) retints them immediately."
        }
    }
}
