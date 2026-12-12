import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.components

// SDDM starts before the user session, so its greeter cannot read
// ~/.config/hexin. This page stores the chosen look in settings.json and
// pushes it into the installed system theme through a small pkexec helper.
// The in-session lock screen follows wallpaper + Theme on its own.
SettingsPage {
    id: page

    title: "Lockscreen"
    subtitle: "Wallpaper and colours for the SDDM login screen. The in-session lock screen already follows Wallpaper and Appearance."

    property bool pickerMissing: false

    readonly property color scrim: textIsDark(SddmTheme.text) ? "#ffffff" : "#000000"

    function textIsDark(hex) {
        const m = /^#([0-9a-fA-F]{6})$/.exec(String(hex));
        if (!m)
            return false;
        const n = parseInt(m[1], 16);
        const r = ((n >> 16) & 255) / 255;
        const g = ((n >> 8) & 255) / 255;
        const b = (n & 255) / 255;
        return (0.299 * r + 0.587 * g + 0.114 * b) < 0.55;
    }

    function followDesktop() {
        SddmTheme.followDesktop();
        wallField.text = "";
    }

    function browse() {
        const home = Quickshell.env("HOME") || "";
        let folder = String(Config.wallpaper.folder || "").replace(/^~/, home);
        if (!folder.length)
            folder = home;
        picker.command = ["sh", "-c",
            'd="$1"; [ -d "$d" ] || d="$HOME"; ' +
            'if command -v zenity >/dev/null 2>&1; then ' +
            'exec zenity --file-selection --title="Choose a login wallpaper" ' +
            '--file-filter="Images | *.png *.jpg *.jpeg *.webp *.bmp" --filename="$d/"; ' +
            'elif command -v kdialog >/dev/null 2>&1; then ' +
            'exec kdialog --getopenfilename "$d" "Images (*.png *.jpg *.jpeg *.webp *.bmp)"; ' +
            'else exit 127; fi', "sh", folder];
        picker.running = true;
    }

    SectionLabel {
        text: "SDDM login screen"
    }

    // ── live preview ───────────────────────────────────────────────
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 196
        radius: Theme.radiusSmall + 2
        color: SddmTheme.base
        clip: true
        border.width: 1
        border.color: Theme.border

        Image {
            anchors.fill: parent
            source: SddmTheme.previewSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
        }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: SddmTheme.dim
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Qt.rgba(page.scrim.r, page.scrim.g, page.scrim.b, 0.40)
                }
                GradientStop {
                    position: 0.35
                    color: Qt.rgba(page.scrim.r, page.scrim.g, page.scrim.b, 0.0)
                }
                GradientStop {
                    position: 0.62
                    color: Qt.rgba(page.scrim.r, page.scrim.g, page.scrim.b, 0.0)
                }
                GradientStop {
                    position: 1.0
                    color: Qt.rgba(page.scrim.r, page.scrim.g, page.scrim.b, 0.52)
                }
            }
        }

        Column {
            x: 18
            y: 13
            spacing: 0

            Txt {
                text: Time.dateString
                color: SddmTheme.text
                opacity: 0.92
                font.pixelSize: 10
            }
            Txt {
                text: Time.timeString
                color: SddmTheme.text
                font.pixelSize: 30
                font.weight: Font.Light
                font.letterSpacing: -1
            }
        }

        Rectangle {
            anchors {
                top: parent.top
                right: parent.right
                margins: 14
            }
            width: statusRow.implicitWidth + 16
            height: 22
            radius: 11
            color: Qt.rgba(page.scrim.r, page.scrim.g, page.scrim.b, 0.25)

            Row {
                id: statusRow
                anchors.centerIn: parent
                spacing: 6

                Glyph {
                    text: Icons.lock
                    color: SddmTheme.text
                    opacity: 0.85
                    font.pixelSize: 9
                }
                Txt {
                    text: "hexin"
                    color: SddmTheme.text
                    opacity: 0.9
                    font.pixelSize: 9
                }
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 13
            spacing: 5

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 32
                height: 32
                radius: 16
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0.0
                        color: SddmTheme.accent
                    }
                    GradientStop {
                        position: 1.0
                        color: SddmTheme.secondary
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width - 4
                    height: width
                    radius: width / 2
                    color: SddmTheme.base

                    Txt {
                        anchors.centerIn: parent
                        text: "IH"
                        color: SddmTheme.text
                        font.bold: true
                        font.pixelSize: 11
                    }
                }
            }

            Txt {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Ilhan Zafar"
                color: SddmTheme.text
                opacity: 0.95
                font.pixelSize: 10
            }

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 150
                height: 24

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: SddmTheme.base
                    opacity: 0.62
                }
                Txt {
                    anchors.centerIn: parent
                    text: "Password"
                    color: SddmTheme.text
                    opacity: 0.55
                    font.pixelSize: 9
                }
            }
        }

        Glyph {
            anchors {
                left: parent.left
                bottom: parent.bottom
                margins: 14
            }
            text: Icons.desktop
            color: SddmTheme.text
            opacity: 0.82
            font.pixelSize: 11
        }

        Glyph {
            anchors {
                right: parent.right
                bottom: parent.bottom
                margins: 14
            }
            text: Icons.power
            color: SddmTheme.text
            opacity: 0.82
            font.pixelSize: 11
        }
    }

    // ── wallpaper ──────────────────────────────────────────────────
    Card {
        Layout.fillWidth: true
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Txt {
                text: "Image"
                color: Theme.subtext
                Layout.preferredWidth: 78
            }

            Input {
                id: wallField
                Layout.fillWidth: true
                text: Config.sddm.wallpaper
                placeholder: SddmTheme.desktopWallpaper
                valid: text === "" || text.startsWith("/") || text.startsWith("file://")
                onCommitted: v => Config.sddm.wallpaper = v
            }

            ActionButton {
                label: "Desktop"
                glyph: Icons.desktop
                onClicked: {
                    Config.sddm.wallpaper = "";
                    wallField.text = "";
                }
            }
            ActionButton {
                label: "Browse"
                glyph: Icons.image
                onClicked: page.browse()
            }
        }

        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.subtext
            font.pixelSize: Theme.fontSmall + 1
            text: "Empty uses the desktop wallpaper at the moment you press Apply. The picture is copied into the system theme so the greeter can read it before you log in."
        }

        Txt {
            visible: page.pickerMissing
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.yellow
            font.pixelSize: Theme.fontSmall + 1
            text: "No file picker found (zenity or kdialog). Type the absolute path instead."
        }
    }

    SettingRow {
        title: "Wallpaper dim"
        description: "Extra scrim over the picture. The greeter lightens it automatically when the text colour is dark."

        ValueSlider {
            from: 0
            to: 0.7
            step: 0.05
            decimals: 2
            value: Config.sddm.dim
            onMoved: v => Config.sddm.dim = v
        }
    }

    // ── colours ────────────────────────────────────────────────────
    SectionLabel {
        text: "Colours"
    }

    Card {
        Layout.fillWidth: true
        spacing: 10

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 18
            rowSpacing: 8

            ColorField {
                Layout.fillWidth: true
                label: "Accent"
                value: Config.sddm.accent
                effective: SddmTheme.desktopAccent
                onEdited: v => Config.sddm.accent = v
            }
            ColorField {
                Layout.fillWidth: true
                label: "Background"
                value: Config.sddm.base
                effective: SddmTheme.desktopBase
                onEdited: v => Config.sddm.base = v
            }
            ColorField {
                Layout.fillWidth: true
                label: "Text"
                value: Config.sddm.text
                effective: SddmTheme.desktopText
                onEdited: v => Config.sddm.text = v
            }
            ColorField {
                Layout.fillWidth: true
                label: "Secondary"
                value: Config.sddm.secondary
                effective: SddmTheme.desktopSecondary
                onEdited: v => Config.sddm.secondary = v
            }
        }

        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.subtext
            font.pixelSize: Theme.fontSmall + 1
            text: "Leave a field empty to use the active desktop palette when you press Apply. Accent drives selected rows, the caret and the avatar; Secondary is the other half of the avatar gradient."
        }
    }

    // ── apply ──────────────────────────────────────────────────────
    Card {
        Layout.fillWidth: true

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Txt {
                    Layout.fillWidth: true
                    text: !SddmTheme.installed ? "SDDM theme not installed" : (SddmTheme.themeCurrent ? "Hexin SDDM theme is up to date" : "SDDM theme needs updating")
                    font.bold: true
                    color: (SddmTheme.installed && SddmTheme.themeCurrent) ? Theme.text : Theme.red
                }

                Txt {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    color: SddmTheme.statusError ? Theme.red : Theme.subtext
                    font.pixelSize: Theme.fontSmall + 1
                    text: {
                        if (SddmTheme.statusText.length > 0)
                            return SddmTheme.statusText;
                        if (!SddmTheme.installed)
                            return "Install " + SddmTheme.themeDir + " first; see sddm/hexin/README.md in the config repo.";
                        if (!SddmTheme.themeCurrent)
                            return "The installed theme is out of date. Copy the current sddm/hexin files into " + SddmTheme.themeDir + ".";
                        if (!SddmTheme.helperPath.length)
                            return "The hexin-sddm-theme helper is missing. Update the hexin package or run `hexin materialize`.";
                        return "Applying asks for your password once and takes effect on the next SDDM login.";
                    }
                }
            }

            ActionButton {
                label: "Follow desktop"
                onClicked: page.followDesktop()
            }

            ActionButton {
                label: "Apply"
                glyph: Icons.check
                primary: true
                enabled: SddmTheme.available && !SddmTheme.running
                onClicked: SddmTheme.apply()
            }
        }
    }

    Process {
        id: picker
        running: false

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const chosen = text.trim();
                if (chosen.length > 0) {
                    Config.sddm.wallpaper = chosen;
                    wallField.text = chosen;
                    page.pickerMissing = false;
                }
            }
        }

        onExited: (code, status) => {
            if (code === 127)
                page.pickerMissing = true;
        }
    }
}
