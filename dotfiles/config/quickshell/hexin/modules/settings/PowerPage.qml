import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

SettingsPage {
    title: "Power"
    subtitle: "Power profile, low-battery alerts and the idle chain written to hypridle.conf."

    function idleChanged() {
        Power.applyIdle();
    }

    SectionLabel {
        text: "Power profile"
    }

    SettingRow {
        title: "Profile"
        description: Power.hasProfiles ? "Provided by power-profiles-daemon. It also changes fan policy on hardware that exposes one." : "power-profiles-daemon is not available on this machine."

        Segmented {
            options: [
                {
                    label: "Saver",
                    value: "saver"
                },
                {
                    label: "Balanced",
                    value: "balanced"
                },
                {
                    label: "Performance",
                    value: "performance"
                }
            ]
            current: Power.profileKey
            onSelected: v => Power.setProfile(v)
        }
    }

    SettingRow {
        title: "Performance boost in Game Mode"
        description: Power.hasProfiles ? "Switch to the Performance profile while Game Mode is active, then restore the previous profile when it turns off." : "Requires power-profiles-daemon."

        Toggle {
            checked: Config.power.gameBoost
            enabled: Power.hasProfiles
            onToggled: v => Config.power.gameBoost = v
        }
    }

    SectionLabel {
        text: "Battery"
    }

    SettingRow {
        title: Power.present ? "Battery at " + Power.percent + "%" : "No battery detected"
        description: Power.present ? (Power.eta !== "" ? Power.eta + (Power.healthLabel !== "" ? " · " + Power.healthLabel : "") : Power.healthLabel) : "Alerts apply to machines with a battery."

        Toggle {
            checked: Config.power.batteryAlerts
            enabled: Power.present
            onToggled: v => Config.power.batteryAlerts = v
        }
    }

    SettingRow {
        title: "Warning threshold"
        description: "A single notification when the battery falls to this level."

        ValueSlider {
            from: 5
            to: 50
            step: 1
            suffix: "%"
            value: Config.power.batteryWarning
            onMoved: v => {
                Config.power.batteryWarning = Math.round(v);
                if (Config.power.batteryCritical >= Config.power.batteryWarning)
                    Config.power.batteryCritical = Math.max(1, Math.round(v) - 1);
            }
        }
    }

    SettingRow {
        title: "Critical threshold"
        description: "A second, more urgent notification below the warning level."

        ValueSlider {
            from: 1
            to: Math.max(1, Config.power.batteryWarning - 1)
            step: 1
            suffix: "%"
            value: Config.power.batteryCritical
            onMoved: v => Config.power.batteryCritical = Math.round(v)
        }
    }

    SettingRow {
        title: "Preview an alert"
        description: "Sends the warning notification with the current threshold."

        ActionButton {
            label: "Test"
            glyph: Icons.bell
            enabled: Power.present
            onClicked: Power.testBatteryAlert()
        }
    }

    SectionLabel {
        text: "Idle timers"
    }

    SettingRow {
        title: "Manage idle timers from Hexin"
        description: "Writes " + Power.idlePath + " and restarts hypridle. Off by default so a hand-written file is never overwritten."

        Toggle {
            checked: Config.power.manageIdle
            onToggled: v => {
                Config.power.manageIdle = v;
                if (v)
                    Power.applyIdle();
            }
        }
    }

    SettingRow {
        title: "Dim the screen"
        description: "Lower the backlight; restored when you come back."

        RowLayout {
            spacing: 10

            Toggle {
                checked: Config.power.idleDim
                onToggled: v => {
                    Config.power.idleDim = v;
                    page.idleChanged();
                }
            }
            ValueSlider {
                enabled: Config.power.idleDim
                from: 30
                to: 1800
                step: 30
                suffix: " s"
                value: Config.power.dimAfter
                onMoved: v => {
                    Config.power.dimAfter = Math.round(v);
                    page.idleChanged();
                }
            }
        }
    }

    SettingRow {
        title: "Lock the session"
        description: "Uses Hexin's built-in PAM lock screen."

        RowLayout {
            spacing: 10

            Toggle {
                checked: Config.power.idleLock
                onToggled: v => {
                    Config.power.idleLock = v;
                    page.idleChanged();
                }
            }
            ValueSlider {
                enabled: Config.power.idleLock
                from: 30
                to: 3600
                step: 30
                suffix: " s"
                value: Config.power.lockAfter
                onMoved: v => {
                    Config.power.lockAfter = Math.round(v);
                    page.idleChanged();
                }
            }
        }
    }

    SettingRow {
        title: "Turn the panel off"
        description: "DPMS off, then back on when there is input."

        RowLayout {
            spacing: 10

            Toggle {
                checked: Config.power.idleScreenOff
                onToggled: v => {
                    Config.power.idleScreenOff = v;
                    page.idleChanged();
                }
            }
            ValueSlider {
                enabled: Config.power.idleScreenOff
                from: 30
                to: 3600
                step: 30
                suffix: " s"
                value: Config.power.screenOffAfter
                onMoved: v => {
                    Config.power.screenOffAfter = Math.round(v);
                    page.idleChanged();
                }
            }
        }
    }

    SettingRow {
        title: "Suspend"
        description: "Sleep the machine after a long idle period."

        RowLayout {
            spacing: 10

            Toggle {
                checked: Config.power.idleSuspend
                onToggled: v => {
                    Config.power.idleSuspend = v;
                    page.idleChanged();
                }
            }
            ValueSlider {
                enabled: Config.power.idleSuspend
                from: 60
                to: 14400
                step: 60
                suffix: " s"
                value: Config.power.suspendAfter
                onMoved: v => {
                    Config.power.suspendAfter = Math.round(v);
                    page.idleChanged();
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        spacing: 4

        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.subtext
            text: "Idle timers are only written while “Manage idle timers from Hexin” is on. Turn it off to keep a hand-written hypridle.conf, then restart hypridle to pick it up."
        }
    }
}
