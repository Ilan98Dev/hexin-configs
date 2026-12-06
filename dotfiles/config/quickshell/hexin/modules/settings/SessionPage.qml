import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

// Session actions, login commands and screen-capture defaults.
SettingsPage {
    id: page

    title: "Session"
    subtitle: "Lock, leave or restart the session, choose login commands and set up recordings."

    property string newCommand: ""

    readonly property var startCommands: {
        try {
            const a = JSON.parse(Config.session.autostart || "[]");
            return Array.isArray(a) ? a : [];
        } catch (e) {
            return [];
        }
    }

    function addCommand() {
        const cmd = page.newCommand.trim();
        if (cmd === "")
            return;
        const list = page.startCommands.slice();
        list.push(cmd);
        Hypr.setSessionAutostart(list);
        page.newCommand = "";
    }

    function removeCommand(index) {
        const list = page.startCommands.slice();
        list.splice(index, 1);
        Hypr.setSessionAutostart(list);
    }

    SectionLabel {
        text: "Session"
    }

    Card {
        Layout.fillWidth: true
        spacing: 10

        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.subtext
            text: "These run the same commands as the control panel and the Super key bindings."
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ActionButton {
                label: "Lock"
                glyph: Icons.lock
                onClicked: Actions.lock()
            }
            ActionButton {
                label: "Log out"
                glyph: Icons.signOut
                onClicked: Actions.logout()
            }
            ActionButton {
                label: "Suspend"
                glyph: Icons.moon
                onClicked: Actions.suspend()
            }
            ActionButton {
                label: "Reboot"
                glyph: Icons.refresh
                onClicked: Actions.reboot()
            }
            ActionButton {
                label: "Shut down"
                glyph: Icons.power
                danger: true
                onClicked: Actions.shutdown()
            }
        }

        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.subtext
            font.pixelSize: Theme.fontSmall
            text: "Commands are configured in Settings ▸ Commands, so an external locker or a custom power menu keeps working."
        }
    }

    SectionLabel {
        text: "At login"
    }

    Card {
        Layout.fillWidth: true
        spacing: 8

        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.subtext
            text: "Extra commands run once when Hyprland starts, after the shell. They are written into settings.lua, so they survive updates."
        }

        Repeater {
            model: page.startCommands

            RowLayout {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: 8

                Txt {
                    Layout.fillWidth: true
                    text: String(modelData)
                    elide: Text.ElideRight
                    font.family: "monospace"
                    font.pixelSize: Theme.fontSmall + 1
                }
                IconButton {
                    glyph: Icons.trash
                    size: 28
                    glyphSize: Theme.fontSmall
                    onClicked: page.removeCommand(index)
                }
            }
        }

        Txt {
            visible: page.startCommands.length === 0
            text: "No extra login commands."
            color: Theme.subtext
            Layout.alignment: Qt.AlignHCenter
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Input {
                Layout.fillWidth: true
                text: page.newCommand
                placeholder: "e.g. firefox"
                onCommitted: v => page.newCommand = v
            }
            ActionButton {
                label: "Add"
                primary: true
                enabled: page.newCommand.trim() !== ""
                onClicked: page.addCommand()
            }
        }
    }

    SectionLabel {
        text: "Screen recording"
    }

    SettingRow {
        title: "Frame rate"
        description: "Used by gpu-screen-recorder for the next recording."

        ValueSlider {
            from: 15
            to: 240
            step: 15
            suffix: " fps"
            value: Config.recording.fps
            onMoved: v => Config.recording.fps = Math.round(v)
        }
    }

    SettingRow {
        title: "Record desktop audio"

        Toggle {
            checked: Config.recording.audio
            onToggled: v => Config.recording.audio = v
        }
    }

    SettingRow {
        title: "Save recordings to"
        description: "A folder path; ~ expands to your home directory."

        Input {
            Layout.preferredWidth: 260
            text: Config.recording.outputDir
            placeholder: "~/Videos"
            onCommitted: v => {
                if (v.trim() !== "")
                    Config.recording.outputDir = v.trim();
            }
        }
    }
}
