import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

// The same keybind list as SUPER + K, editable at its source.
SettingsPage {
    id: page

    title: "Keybinds"
    subtitle: "Every shortcut in 90-keybinds.lua, searchable."

    property string query: ""

    readonly property var results: {
        const q = page.query.trim().toLowerCase();
        if (!q.length)
            return Keybinds.binds;
        const tokens = q.split(/\s+/).filter(t => t.length && t !== "+");
        if (!tokens.length)
            return Keybinds.binds;
        return Keybinds.binds.filter(b => tokens.every(t => b.search.includes(t)));
    }

    // Split the filtered list down the middle so the page reads as two
    // independent columns instead of one very long strip.
    readonly property int splitAt: Math.ceil(results.length / 2)
    readonly property var leftResults: results.slice(0, splitAt)
    readonly property var rightResults: results.slice(splitAt)

    Component.onCompleted: Keybinds.refresh()

    SettingRow {
        title: "Search"
        description: Keybinds.loaded ? Keybinds.binds.length + " shortcuts loaded" : "Reading 90-keybinds.lua…"

        RowLayout {
            spacing: 8

            Input {
                Layout.preferredWidth: 260
                text: page.query
                placeholder: "workspace, screenshot, volume…"
                onCommitted: v => page.query = v
            }
            IconButton {
                glyph: Icons.refresh
                size: 30
                onClicked: Keybinds.refresh()
            }
        }
    }

    Txt {
        visible: Keybinds.error !== ""
        text: Keybinds.error
        color: Theme.red
        wrapMode: Text.Wrap
        Layout.fillWidth: true
    }

    RowLayout {
        visible: page.results.length > 0
        Layout.fillWidth: true
        spacing: 10

        Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            spacing: 2

            Repeater {
                model: page.leftResults

                ListRow {
                    required property var modelData
                    Layout.fillWidth: true
                    glyph: Icons.keyboard
                    title: modelData.caps.join(" + ") + "  ·  " + modelData.label
                    subtitle: modelData.section + (modelData.hint !== "" ? " · " + modelData.hint : "")
                }
            }
        }

        Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            spacing: 2

            Repeater {
                model: page.rightResults

                ListRow {
                    required property var modelData
                    Layout.fillWidth: true
                    glyph: Icons.keyboard
                    title: modelData.caps.join(" + ") + "  ·  " + modelData.label
                    subtitle: modelData.section + (modelData.hint !== "" ? " · " + modelData.hint : "")
                }
            }
        }
    }

    Txt {
        visible: page.results.length === 0 && Keybinds.loaded
        text: page.query !== "" ? "No shortcut matches “" + page.query + "”." : "No shortcuts found."
        color: Theme.subtext
        Layout.alignment: Qt.AlignHCenter
        Layout.fillWidth: true
        Layout.topMargin: 8
        Layout.bottomMargin: 8
    }

    Card {
        Layout.fillWidth: true
        spacing: 4

        Txt {
            text: "Edit the source"
            font.bold: true
        }
        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.subtext
            text: "Saving the file refreshes this list without reloading the shell. Reload Hyprland to make a changed binding live."
        }
        Txt {
            Layout.fillWidth: true
            wrapMode: Text.WrapAnywhere
            color: Theme.accent
            font.family: "monospace"
            font.pixelSize: Theme.fontSmall + 1
            text: Keybinds.sourcePath
        }
    }
}
