import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

// PipeWire outputs and inputs. Choosing a device calls wpctl set-default, so
// the change is immediate for every app on the system, not just the shell.
SettingsPage {
    id: page

    title: "Sound"
    subtitle: "Output and input devices, volume and microphone mute."

    readonly property var sinks: Audio.sinks
    readonly property var sources: Audio.sources

    function isDefaultSink(node) {
        return Audio.sink !== null && node.id === Audio.sink.id;
    }

    function isDefaultSource(node) {
        return Audio.source !== null && node.id === Audio.source.id;
    }

    SectionLabel {
        text: "Output"
    }

    SettingRow {
        title: "Volume"
        description: Audio.ready ? Audio.label(Audio.sink) : "No output device"

        RowLayout {
            spacing: 8

            IconButton {
                glyph: Audio.icon
                active: Audio.muted
                onClicked: Audio.toggleMute()
            }
            ValueSlider {
                from: 0
                to: 100
                step: 1
                suffix: "%"
                value: Math.round(Audio.volume * 100)
                onMoved: v => Audio.setVolume(v / 100)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        spacing: 2

        Txt {
            text: "Output devices"
            color: Theme.subtext
            font.pixelSize: Theme.fontSmall
            Layout.leftMargin: 4
            Layout.bottomMargin: 4
        }

        Repeater {
            model: page.sinks

            ListRow {
                required property var modelData
                Layout.fillWidth: true
                glyph: Icons.volumeHigh
                title: Audio.label(modelData)
                subtitle: page.isDefaultSink(modelData) ? "Default output" : "Click to use"
                active: page.isDefaultSink(modelData)
                onClicked: Audio.setDefault(modelData)
            }
        }

        Txt {
            visible: page.sinks.length === 0
            text: "No output devices reported by PipeWire."
            color: Theme.subtext
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            Layout.bottomMargin: 6
        }
    }

    SectionLabel {
        text: "Input"
    }

    SettingRow {
        title: "Microphone"
        description: Audio.micReady ? Audio.label(Audio.source) : "No input device"

        RowLayout {
            spacing: 8

            IconButton {
                glyph: Audio.micMuted ? Icons.micOff : Icons.mic
                active: Audio.micMuted
                onClicked: Audio.toggleMicMute()
            }
            ValueSlider {
                from: 0
                to: 100
                step: 1
                suffix: "%"
                value: Math.round(Audio.micVolume * 100)
                onMoved: v => Audio.setMicVolume(v / 100)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        spacing: 2

        Txt {
            text: "Input devices"
            color: Theme.subtext
            font.pixelSize: Theme.fontSmall
            Layout.leftMargin: 4
            Layout.bottomMargin: 4
        }

        Repeater {
            model: page.sources

            ListRow {
                required property var modelData
                Layout.fillWidth: true
                glyph: Icons.mic
                title: Audio.label(modelData)
                subtitle: page.isDefaultSource(modelData) ? "Default input" : "Click to use"
                active: page.isDefaultSource(modelData)
                onClicked: Audio.setDefault(modelData)
            }
        }

        Txt {
            visible: page.sources.length === 0
            text: "No input devices reported by PipeWire."
            color: Theme.subtext
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            Layout.bottomMargin: 6
        }
    }
}
