import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

// Keyboard, mouse, touchpad and cursor. Values go through Hypr.applyInput(),
// which pushes them with hyprctl eval and writes the same table into
// settings.lua for 80-input.lua / 30-environment.lua to restore at login.
SettingsPage {
    id: page

    title: "Input"
    subtitle: "Keyboard layout, pointer feel, touchpad gestures and the cursor theme."

    function apply() {
        applyTimer.restart();
    }

    Timer {
        id: applyTimer
        interval: 150
        onTriggered: Hypr.applyInput()
    }

    SettingRow {
        title: "Apply input settings from Hexin"
        description: "When on, changes below apply live and are saved to " + Hypr.confPath + "."

        Toggle {
            checked: Config.hyprland.manage
            onToggled: v => {
                Config.hyprland.manage = v;
                if (v)
                    Hypr.applyInput();
            }
        }
    }

    SectionLabel {
        text: "Keyboard"
    }

    SettingRow {
        title: "Layout"
        description: "An XKB layout name, e.g. us, gb, de or pk."

        Input {
            Layout.preferredWidth: 160
            text: Config.hyprland.kbLayout
            placeholder: "us"
            onCommitted: v => {
                Config.hyprland.kbLayout = v.trim();
                page.apply();
            }
        }
    }

    SettingRow {
        title: "Variant"
        description: "Optional XKB variant, e.g. intl or dvorak. Leave empty for the layout's default."

        Input {
            Layout.preferredWidth: 160
            text: Config.hyprland.kbVariant
            placeholder: "—"
            onCommitted: v => {
                Config.hyprland.kbVariant = v.trim();
                page.apply();
            }
        }
    }

    SettingRow {
        title: "Options"
        description: "Comma-separated XKB options such as ctrl:nocaps or compose:ralt."

        Input {
            Layout.preferredWidth: 220
            text: Config.hyprland.kbOptions
            placeholder: "—"
            onCommitted: v => {
                Config.hyprland.kbOptions = v.trim();
                page.apply();
            }
        }
    }

    SettingRow {
        title: "Repeat rate"
        description: "Key repeats per second while held."

        ValueSlider {
            from: 10
            to: 100
            step: 1
            suffix: " /s"
            value: Config.hyprland.repeatRate
            onMoved: v => {
                Config.hyprland.repeatRate = Math.round(v);
                page.apply();
            }
        }
    }

    SettingRow {
        title: "Repeat delay"
        description: "How long a key is held before it starts repeating."

        ValueSlider {
            from: 100
            to: 1000
            step: 50
            suffix: " ms"
            value: Config.hyprland.repeatDelay
            onMoved: v => {
                Config.hyprland.repeatDelay = Math.round(v);
                page.apply();
            }
        }
    }

    SectionLabel {
        text: "Pointer"
    }

    SettingRow {
        title: "Focus follows the mouse"
        description: "Move the pointer over a window to focus it without clicking."

        Toggle {
            checked: Config.hyprland.followMouse !== 0
            onToggled: v => {
                Config.hyprland.followMouse = v ? 1 : 0;
                page.apply();
            }
        }
    }

    SettingRow {
        title: "Sensitivity"
        description: "Negative is slower, positive is faster."

        ValueSlider {
            from: -1
            to: 1
            step: 0.05
            decimals: 2
            value: Config.hyprland.sensitivity
            onMoved: v => {
                Config.hyprland.sensitivity = Math.round(v * 100) / 100;
                page.apply();
            }
        }
    }

    SettingRow {
        title: "Acceleration profile"
        description: "Adaptive accelerates with speed; flat keeps movement linear."

        Segmented {
            options: [
                { label: "Adaptive", value: "adaptive" },
                { label: "Flat", value: "flat" }
            ]
            current: Config.hyprland.accelProfile
            onSelected: v => {
                Config.hyprland.accelProfile = v;
                page.apply();
            }
        }
    }

    SectionLabel {
        text: "Touchpad"
    }

    SettingRow {
        title: "Natural scrolling"
        description: "Content follows your fingers, like a phone."

        Toggle {
            checked: Config.hyprland.naturalScroll
            onToggled: v => {
                Config.hyprland.naturalScroll = v;
                page.apply();
            }
        }
    }

    SettingRow {
        title: "Tap to click"
        description: "A quick tap on the touchpad acts as a left click."

        Toggle {
            checked: Config.hyprland.tapToClick
            onToggled: v => {
                Config.hyprland.tapToClick = v;
                page.apply();
            }
        }
    }

    SettingRow {
        title: "Disable while typing"
        description: "Ignore accidental touches while the keyboard is in use."

        Toggle {
            checked: Config.hyprland.disableWhileTyping
            onToggled: v => {
                Config.hyprland.disableWhileTyping = v;
                page.apply();
            }
        }
    }

    SectionLabel {
        text: "Cursor"
    }

    SettingRow {
        title: "Cursor theme"
        description: "An installed XCursor theme name, e.g. Bibata-Modern-Ice."

        Input {
            Layout.preferredWidth: 220
            text: Config.hyprland.cursorTheme
            placeholder: "Bibata-Modern-Ice"
            onCommitted: v => {
                if (v.trim() === "")
                    return;
                Config.hyprland.cursorTheme = v.trim();
                page.apply();
            }
        }
    }

    SettingRow {
        title: "Cursor size"
        description: "Applied live with hyprctl setcursor."

        ValueSlider {
            from: 16
            to: 48
            step: 2
            suffix: " px"
            value: Config.hyprland.cursorSize
            onMoved: v => {
                Config.hyprland.cursorSize = Math.round(v);
                page.apply();
            }
        }
    }

    Card {
        Layout.fillWidth: true
        spacing: 4

        Txt {
            text: "Where these are saved"
            font.bold: true
        }
        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.subtext
            text: "settings.lua carries the input table and cursor values. 80-input.lua and 30-environment.lua read them at login, while the controls above also apply to the running session."
        }
        Txt {
            Layout.fillWidth: true
            wrapMode: Text.WrapAnywhere
            color: Theme.accent
            font.family: "monospace"
            font.pixelSize: Theme.fontSmall + 1
            text: Hypr.confPath
        }
    }
}
