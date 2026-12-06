import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

// System timezone (systemd-timedated), NTP and the shell's clock format.
SettingsPage {
    id: page

    title: "Date & Time"
    subtitle: "Timezone, automatic time, calendar and how the clock is written."

    readonly property var zoneOptions: Timezone.zones.map(z => ({ label: z, value: z }))

    Component.onCompleted: {
        Timezone.refresh();
        Timezone.loadZones();
    }

    SectionLabel {
        text: "System time"
    }

    SettingRow {
        title: "Time zone"
        description: Timezone.zone !== "" ? "Current: " + Timezone.zone : "Reading the system timezone…"

        Select {
            Layout.preferredWidth: 260
            options: page.zoneOptions
            current: Timezone.zone
            enabled: Timezone.zonesLoaded
            onSelected: v => Timezone.setZone(v)
        }
    }

    SettingRow {
        title: "Set time automatically"
        description: Timezone.ntp
            ? (Timezone.synced ? "Network time is on and synchronised." : "Network time is on; waiting for a server.")
            : "Network time is off; the clock uses the hardware clock."

        Toggle {
            checked: Timezone.ntp
            onToggled: v => Timezone.setNtp(v)
        }
    }

    SettingRow {
        visible: Timezone.lastError !== ""
        title: "Could not change the system time"
        description: Timezone.lastError
    }

    SectionLabel {
        text: "Clock"
    }

    SettingRow {
        title: "24-hour time"
        description: "Used by the bar, the desktop clock and the lock screen."

        Toggle {
            checked: Config.bar.clock24h
            onToggled: v => Config.bar.clock24h = v
        }
    }

    SettingRow {
        title: "Show seconds"

        Toggle {
            checked: Config.bar.clockSeconds
            onToggled: v => Config.bar.clockSeconds = v
        }
    }

    SettingRow {
        title: "Date format"
        description: "A Qt date pattern such as dddd d MMMM or ddd, d MMM."

        Input {
            Layout.preferredWidth: 220
            text: Config.bar.dateFormat
            placeholder: "dddd d MMMM"
            onCommitted: v => {
                if (v.trim() !== "")
                    Config.bar.dateFormat = v.trim();
            }
        }
    }

    SettingRow {
        title: "Week starts on Monday"

        Toggle {
            checked: Config.general.weekStartsMonday
            onToggled: v => Config.general.weekStartsMonday = v
        }
    }

    SectionLabel {
        text: "Region & language"
    }

    SettingRow {
        title: "System locale"
        description: Timezone.locale !== "" ? Timezone.locale : "Not set in this session"

        ActionButton {
            label: "Keyboard layout"
            onClicked: Panels.settingsPage = "input"
        }
    }

    SettingRow {
        title: "Keyboard layout"
        description: Config.hyprland.kbLayout + (Config.hyprland.kbVariant !== "" ? " (" + Config.hyprland.kbVariant + ")" : "")

        ActionButton {
            label: "Open Input"
            onClicked: Panels.settingsPage = "input"
        }
    }

    Card {
        Layout.fillWidth: true
        spacing: 4

        Txt {
            text: "Changing the system locale"
            font.bold: true
        }
        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.subtext
            text: "Language and locale are managed by systemd-localed and apply to new sessions. Use localectl set-locale in a terminal when you want to change them; the shell follows the session environment on the next login."
        }
    }
}
