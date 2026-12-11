import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components

// The settings app: a normal floating window. Opened from the control panel,
// `qs ipc call settings toggle`, or the quickshell:settings global shortcut.
LazyLoader {
    active: Panels.settingsOpen

    FloatingWindow {
        id: win

        property int page: 0

        // Pages are grouped exactly like the sidebar renders them. The `key`
        // is what Panels.settingsPage ("system", "power", …) looks up.
        readonly property var pages: [
            {
                key: "general",
                name: "General",
                glyph: Icons.cog,
                group: "Overview"
            },
            {
                key: "hexinagent",
                name: "HexinAgent",
                glyph: Icons.star,
                group: "Overview"
            },
            {
                key: "connectivity",
                name: "Connectivity",
                glyph: Icons.wifi,
                group: "Connectivity"
            },
            {
                key: "sound",
                name: "Sound",
                glyph: Icons.volumeHigh,
                group: "Connectivity"
            },
            {
                key: "displays",
                name: "Displays",
                glyph: Icons.desktop,
                group: "Connectivity"
            },
            {
                key: "input",
                name: "Input",
                glyph: Icons.keyboard,
                group: "Connectivity"
            },
            {
                key: "appearance",
                name: "Appearance",
                glyph: Icons.paint,
                group: "Personalisation"
            },
            {
                key: "wallpaper",
                name: "Wallpaper",
                glyph: Icons.image,
                group: "Personalisation"
            },
            {
                key: "lockscreen",
                name: "Lockscreen",
                glyph: Icons.lock,
                group: "Personalisation"
            },
            {
                key: "bar",
                name: "Bar",
                glyph: Icons.bars,
                group: "Personalisation"
            },
            {
                key: "desktop",
                name: "Desktop",
                glyph: Icons.desktop,
                group: "Personalisation"
            },
            {
                key: "notifications",
                name: "Notifications",
                glyph: Icons.bell,
                group: "Personalisation"
            },
            {
                key: "control",
                name: "Control Panel",
                glyph: Icons.sliders,
                group: "Shell"
            },
            {
                key: "commands",
                name: "Commands",
                glyph: Icons.terminal,
                group: "Shell"
            },
            {
                key: "power",
                name: "Power",
                glyph: Icons.leaf,
                group: "System"
            },
            {
                key: "datetime",
                name: "Date & Time",
                glyph: Icons.clock,
                group: "System"
            },
            {
                key: "session",
                name: "Session",
                glyph: Icons.signOut,
                group: "System"
            },
            {
                key: "system",
                name: "System",
                glyph: Icons.system,
                group: "System"
            },
            {
                key: "hyprland",
                name: "Hyprland",
                glyph: Icons.layout,
                group: "Compositor"
            },
            {
                key: "keybinds",
                name: "Keybinds",
                glyph: Icons.keyboard,
                group: "Compositor"
            }
        ]

        // Flat list for the delegate: group caption rows followed by their
        // pages. `index` always points back into `pages`.
        readonly property var navRows: {
            const rows = [];
            let last = "";
            for (let i = 0; i < pages.length; i++) {
                const p = pages[i];
                if (p.group !== last) {
                    rows.push({
                        kind: "group",
                        label: p.group
                    });
                    last = p.group;
                }
                rows.push({
                    kind: "page",
                    page: p,
                    index: i
                });
            }
            return rows;
        }

        function revealRequestedPage() {
            if (!Panels.settingsPage.length)
                return;
            const wanted = Panels.settingsPage;
            Panels.settingsPage = "";
            const i = pages.findIndex(p => p.key === wanted);
            if (i >= 0)
                page = i;
        }

        Component.onCompleted: revealRequestedPage()

        Connections {
            target: Panels
            function onSettingsPageChanged() {
                if (Panels.settingsPage.length)
                    win.revealRequestedPage();
            }
        }

        title: "Shell Settings"
        color: Theme.base
        implicitWidth: 1170
        implicitHeight: 700
        visible: true

        onVisibleChanged: if (!visible) Panels.settingsOpen = false

        // Escape closes the window, like the panels and the welcome tour.
        Shortcut {
            sequence: "Escape"
            onActivated: Panels.settingsOpen = false
        }

        onPageChanged: if (Theme.anim > 0) pageAnim.restart()

        RowLayout {
            id: layout
            anchors.fill: parent
            spacing: 0
            opacity: 0

            transform: Translate {
                id: openShift
                y: 10
            }

            Component.onCompleted: {
                if (Theme.anim > 0) {
                    openAnim.start();
                } else {
                    layout.opacity = 1;
                    openShift.y = 0;
                }
            }

            // ───── sidebar ─────
            Rectangle {
                Layout.fillHeight: true
                // Wide enough for the longest label and the footer note, which
                // used to run into the right edge at 230.
                Layout.preferredWidth: 252
                color: Theme.mantle

                ColumnLayout {
                    anchors {
                        fill: parent
                        margins: 14
                    }
                    spacing: 4

                    Txt {
                        text: "Settings"
                        font.pixelSize: Theme.fontLarge + 4
                        font.bold: true
                        Layout.leftMargin: 8
                        Layout.topMargin: 6
                        Layout.bottomMargin: 10
                    }

                    Flickable {
                        id: navFlick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentHeight: navCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: navCol
                            width: navFlick.width
                            spacing: 2

                            Repeater {
                                model: win.navRows

                                Rectangle {
                                    id: navItem

                                    required property var modelData
                                    readonly property bool isGroup: modelData.kind === "group"
                                    readonly property bool on: !isGroup && win.page === modelData.index

                                    Layout.fillWidth: true
                                    implicitHeight: isGroup ? 27 : 38
                                    radius: Theme.radiusSmall
                                    color: isGroup ? "transparent" : (on ? Theme.accentSoft : (ma.containsMouse ? Theme.hover : "transparent"))

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.animFast
                                        }
                                    }

                                    Txt {
                                        visible: navItem.isGroup
                                        anchors {
                                            left: parent.left
                                            leftMargin: 10
                                            verticalCenter: parent.verticalCenter
                                        }
                                        text: navItem.isGroup ? navItem.modelData.label : ""
                                        color: Theme.accent
                                        font.bold: true
                                        font.pixelSize: Theme.fontSmall
                                        font.letterSpacing: 1
                                        font.capitalization: Font.AllUppercase
                                    }

                                    RowLayout {
                                        visible: !navItem.isGroup
                                        anchors {
                                            fill: parent
                                            leftMargin: 12
                                        }
                                        spacing: 12

                                        Item {
                                            Layout.preferredWidth: 22
                                            Layout.preferredHeight: navGlyph.implicitHeight

                                            Glyph {
                                                id: navGlyph
                                                anchors.centerIn: parent
                                                text: navItem.isGroup ? "" : navItem.modelData.page.glyph
                                                color: navItem.on ? Theme.accent : Theme.subtext
                                            }
                                        }
                                        Txt {
                                            text: navItem.isGroup ? "" : navItem.modelData.page.name
                                            font.bold: navItem.on
                                            Layout.fillWidth: true
                                        }
                                    }
                                    Rectangle {
                                        width: navItem.on ? 3 : 0
                                        height: parent.height - 16
                                        radius: 1.5
                                        anchors {
                                            left: parent.left
                                            leftMargin: 5
                                            verticalCenter: parent.verticalCenter
                                        }
                                        color: Theme.accent

                                        Behavior on width {
                                            NumberAnimation {
                                                duration: Theme.animFast
                                                easing.type: Easing.OutCubic
                                            }
                                        }
                                    }
                                    MouseArea {
                                        id: ma
                                        anchors.fill: parent
                                        enabled: !navItem.isGroup
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.page = navItem.modelData.index
                                    }
                                }
                            }
                        }
                    }

                    Txt {
                        text: "Changes are saved automatically"
                        color: Theme.subtext
                        font.pixelSize: Theme.fontSmall
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8
                        // Same breathing room as the left indent, so the note
                        // never looks pinned to the bottom edge.
                        Layout.bottomMargin: 8
                    }
                }
            }

            // ───── pages ─────
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                StackLayout {
                    id: stack
                    anchors.fill: parent
                    currentIndex: win.page

                    transform: Translate {
                        id: pageShift
                    }

                    GeneralPage {}
                    HexinAgentPage {}
                    ConnectivityPage {}
                    SoundPage {}
                    DisplaysPage {}
                    InputPage {}
                    AppearancePage {}
                    WallpaperPage {}
                    LockscreenPage {}
                    BarPage {}
                    DesktopPage {}
                    NotificationsPage {}
                    ControlPage {}
                    AppsPage {}
                    PowerPage {}
                    DateTimePage {}
                    SessionPage {}
                    SystemPage {}
                    HyprPage {}
                    KeybindsPage {}
                }
            }
        }

        SequentialAnimation {
            id: pageAnim
            ParallelAnimation {
                NumberAnimation {
                    target: stack
                    property: "opacity"
                    from: 0.35
                    to: 1
                    duration: Theme.anim
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: pageShift
                    property: "y"
                    from: 8
                    to: 0
                    duration: Theme.anim
                    easing.type: Easing.OutCubic
                }
            }
        }

        ParallelAnimation {
            id: openAnim
            NumberAnimation {
                target: layout
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.anim + 80
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: openShift
                property: "y"
                from: 10
                to: 0
                duration: Theme.anim + 120
                easing.type: Easing.OutCubic
            }
        }
    }
}
