import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

// Monitors, brightness and night light. The compositor options themselves stay
// on the Hyprland page; this is the everyday display surface.
SettingsPage {
    id: page

    title: "Displays"
    subtitle: "Monitors, scale, orientation, brightness and night light."

    Component.onCompleted: Hypr.refreshMonitors()

    readonly property var rotations: [
        {
            label: "0°",
            value: "0"
        },
        {
            label: "90°",
            value: "1"
        },
        {
            label: "180°",
            value: "2"
        },
        {
            label: "270°",
            value: "3"
        }
    ]

    function modeLabel(mode) {
        const m = /^(\d+)x(\d+)@([\d.]+)Hz$/.exec(String(mode));
        if (!m)
            return String(mode);
        return m[1] + "×" + m[2] + " @ " + (Math.round(parseFloat(m[3]) * 100) / 100) + " Hz";
    }

    function modeOptions(m) {
        const out = [
            {
                label: "Preferred",
                value: "preferred"
            }
        ];
        const seen = {};
        for (const raw of (m.availableModes || [])) {
            if (seen[raw])
                continue;
            seen[raw] = true;
            out.push({
                label: modeLabel(raw),
                value: raw
            });
        }
        return out;
    }

    function currentMode(m) {
        const r = Hypr.savedRule(m.name);
        if (r && r.mode)
            return r.mode;
        // No saved rule yet: show the mode the compositor is actually using.
        const modes = m.availableModes || [];
        const exact = modes.find(x => {
            const p = /^(\d+)x(\d+)@([\d.]+)Hz$/.exec(x);
            return p && Number(p[1]) === m.width && Number(p[2]) === m.height && Math.abs(Number(p[3]) - Number(m.refreshRate || 0)) < 0.6;
        });
        return exact || "preferred";
    }

    function currentTransform(m) {
        const r = Hypr.savedRule(m.name);
        return (r && r.transform !== undefined) ? r.transform : (m.transform || 0);
    }

    function currentMirror(m) {
        const r = Hypr.savedRule(m.name);
        if (r && r.mirror)
            return r.mirror;
        return (m.mirrorOf && m.mirrorOf !== "none") ? m.mirrorOf : "";
    }

    function mirrorOptions(m) {
        const out = [
            {
                label: "None",
                value: ""
            }
        ];
        for (const o of Hypr.monitors)
            if (o.name !== m.name)
                out.push({
                    label: o.name,
                    value: o.name
                });
        return out;
    }

    SectionLabel {
        text: "Brightness"
    }

    SettingRow {
        visible: Brightness.available
        title: "Screen brightness"
        description: "The panel backlight, through brightnessctl."

        ValueSlider {
            from: 5
            to: 100
            step: 1
            suffix: "%"
            value: Math.round(Brightness.value * 100)
            onMoved: v => Brightness.set(v / 100)
        }
    }

    SettingRow {
        visible: !Brightness.available
        title: "No backlight detected"
        description: "This output has no brightnessctl backlight; external monitors usually expose brightness on the monitor itself."
    }

    SectionLabel {
        text: "Night light"
    }

    SettingRow {
        title: "Night light"
        description: "Warm the screen with hyprsunset in the evening."

        Toggle {
            checked: Actions.nightLight
            onToggled: v => Actions.nightLight = v
        }
    }

    SettingRow {
        visible: Actions.nightLight
        title: "Colour temperature"
        description: "Lower is warmer. Re-toggle Night light after changing this."

        ValueSlider {
            from: 2000
            to: 6000
            step: 100
            suffix: " K"
            value: Config.controlPanel.nightLightTemp
            onMoved: v => Config.controlPanel.nightLightTemp = Math.round(v)
        }
    }

    SectionLabel {
        text: "Monitors"
    }

    SettingRow {
        title: "Manage displays from Hexin"
        description: "Save scales and layouts into settings.lua so they are restored on reload and at login."

        Toggle {
            checked: Config.hyprland.manageMonitors
            onToggled: v => {
                Config.hyprland.manageMonitors = v;
                if (v)
                    Hypr.writeConf();
            }
        }
    }

    SettingRow {
        visible: Hypr.monitors.length > 1
        title: "Multi-display layout"
        description: "Arrange connected monitors relative to the primary display."

        RowLayout {
            spacing: 6

            ActionButton {
                label: "Extend right"
                onClicked: Hypr.applyDisplayLayout("extend-right")
            }
            ActionButton {
                label: "Extend left"
                onClicked: Hypr.applyDisplayLayout("extend-left")
            }
            ActionButton {
                label: "Primary only"
                onClicked: Hypr.applyDisplayLayout("primary")
            }
            ActionButton {
                label: "External only"
                onClicked: Hypr.applyDisplayLayout("external")
            }
            ActionButton {
                label: "Mirror"
                onClicked: Hypr.applyDisplayLayout("mirror")
            }
        }
    }

    Card {
        Layout.fillWidth: true
        spacing: 8

        RowLayout {
            Layout.fillWidth: true

            Txt {
                text: Hypr.monitors.length > 0 ? Hypr.monitors.length + " connected display(s)" : (Hypr.active ? "No displays reported" : "Displays require a running Hyprland session")
                color: Theme.subtext
                Layout.fillWidth: true
            }
            ActionButton {
                label: Hypr.loadingMonitors ? "Scanning…" : "Refresh"
                glyph: Icons.refresh
                enabled: Hypr.active && !Hypr.loadingMonitors
                onClicked: Hypr.refreshMonitors()
            }
        }

        Repeater {
            model: Hypr.monitors

            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.border
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Txt {
                            text: modelData.name + (modelData.focused ? " · primary" : "") + (modelData.disabled ? " · off" : "")
                            font.bold: true
                        }
                        Txt {
                            text: modelData.disabled
                                ? (modelData.description || "Disabled output")
                                : (modelData.width + "×" + modelData.height + " @ " + Math.round(modelData.refreshRate) + " Hz · pos " + modelData.x + "," + modelData.y)
                            color: Theme.subtext
                            font.pixelSize: Theme.fontSmall
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    Segmented {
                        enabled: Hypr.active && !modelData.disabled
                        options: [
                            { label: "1×", value: "1" },
                            { label: "1.25×", value: "1.25" },
                            { label: "1.5×", value: "1.5" },
                            { label: "2×", value: "2" }
                        ]
                        current: String(Math.round((modelData.scale || 1) * 100) / 100)
                        onSelected: v => Hypr.setMonitorScale(modelData.name, parseFloat(v))
                    }

                    Toggle {
                        visible: Hypr.monitors.length > 1
                        checked: !modelData.disabled
                        onToggled: v => Hypr.setMonitorEnabled(modelData.name, v)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    visible: !modelData.disabled

                    Txt {
                        text: "Mode"
                        color: Theme.subtext
                        font.pixelSize: Theme.fontSmall + 1
                    }
                    Select {
                        Layout.preferredWidth: 190
                        options: page.modeOptions(modelData)
                        current: page.currentMode(modelData)
                        onSelected: v => Hypr.setMonitorMode(modelData.name, v)
                    }

                    Txt {
                        text: "Rotation"
                        color: Theme.subtext
                        font.pixelSize: Theme.fontSmall + 1
                    }
                    Segmented {
                        options: page.rotations
                        current: String(page.currentTransform(modelData))
                        onSelected: v => Hypr.setMonitorTransform(modelData.name, parseInt(v))
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Txt {
                        visible: Hypr.monitors.length > 1
                        text: "Mirror"
                        color: Theme.subtext
                        font.pixelSize: Theme.fontSmall + 1
                    }
                    Select {
                        visible: Hypr.monitors.length > 1
                        Layout.preferredWidth: 120
                        options: page.mirrorOptions(modelData)
                        current: page.currentMirror(modelData)
                        onSelected: v => Hypr.setMonitorMirror(modelData.name, v)
                    }
                }
            }
        }
    }
}
