// =====================================================================
//  LockScreen.qml — hexin's built-in session lock.
//
//  Rendered inside the WlSessionLockSurface declared in shell.qml.
//  Password verification goes through PAM, exactly like a login prompt.
//
//  The layout follows the familiar desktop-lock arrangement: the clock sits
//  in the top-left corner, live status icons in the top-right, and the
//  account / password controls in a single column near the bottom centre.
//  The current wallpaper fills the surface behind a soft top/bottom scrim,
//  so white type stays readable on bright pictures.
// =====================================================================
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.components
import qs.config
import qs.services

Rectangle {
    id: root

    color: Theme.base

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim
        }
    }

    /// Password waiting to be handed to PAM.
    property string pending: ""
    property string message: ""
    property string userName: ""
    property bool revealPassword: false
    property bool powerMenuOpen: false

    readonly property string displayName: root.userName.length > 0 ? root.userName : (Quickshell.env("USER") || "user")

    readonly property string initials: {
        const parts = root.displayName.split(/\s+/).filter(p => p.length > 0);
        if (parts.length === 0)
            return "?";
        if (parts.length === 1)
            return parts[0].charAt(0).toUpperCase();
        return (parts[0].charAt(0) + parts[1].charAt(0)).toUpperCase();
    }

    readonly property bool failed: root.message.length > 0 && root.message !== "Authenticating\u2026"

    // Everything below is sized from the surface height so a 768p panel and
    // a 1080p panel get the same composition, not a tiny UI on the big one.
    readonly property real s: Math.max(0.8, Math.min(1.5, root.height / 768))

    // Use the user's wallpaper when one is configured, else the bundled Hexin
    // picture. `none` means an external daemon owns the desktop; we still show
    // Hexin's own picture rather than a flat colour while locked.
    readonly property string wallpaper: {
        let p = Theme.wallpaperPath();
        if (!p.length)
            p = String(Config.defaultWallpaper || "");
        return String(p).replace(/^file:\/\//, "");
    }

    readonly property string wallpaperSource: root.wallpaper.length ? "file://" + root.wallpaper : ""

    // Follow the active palette everywhere, including light presets. The
    // scrim flips to white when the theme's text colour is dark so both
    // combinations stay readable over an arbitrary wallpaper.
    readonly property color fg: Theme.text
    readonly property color scrim: (0.299 * fg.r + 0.587 * fg.g + 0.114 * fg.b) > 0.55 ? "#000000" : "#ffffff"

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    // Real name from the passwd GECOS field ("Ilhan Zafar").
    Process {
        id: whoami
        command: ["sh", "-c", "getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        running: true

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const t = this.text.trim();
                if (t.length > 0)
                    root.userName = t;
            }
        }
    }

    PamContext {
        id: pam

        onPamMessage: {
            if (pam.responseRequired && root.pending.length > 0) {
                pam.respond(root.pending);
                root.pending = "";
            }
        }

        onCompleted: (result) => {
            if (result === PamResult.Success) {
                root.pending = "";
                root.message = "";
                input.text = "";
                Lock.unlock();
            } else {
                root.message = result === PamResult.MaxTries ? "Too many attempts" : "Incorrect password";
                root.pending = "";
                input.text = "";
                pam.abort();
            }
        }

        onError: (error) => {
            root.message = "Authentication error (" + PamError.toString(error) + ")";
            root.pending = "";
        }
    }

    function tryUnlock() {
        if (input.text.length === 0)
            return;

        root.powerMenuOpen = false;
        root.message = "Authenticating\u2026";
        root.pending = input.text;
        input.text = "";

        if (!pam.active) {
            if (!pam.start())
                root.message = "Could not start authentication";
        } else if (pam.responseRequired) {
            pam.respond(root.pending);
            root.pending = "";
        }
    }

    Component.onCompleted: {
        Qt.callLater(() => input.forceActiveFocus());
        if (Theme.anim > 0) {
            enterAnim.start();
        } else {
            root.ui = 1;
        }
    }

    // Drives the fade-in of the whole composition.
    property real ui: 0

    // Wrong password: nudge the account column side to side.
    property real shakeX: 0

    onFailedChanged: if (failed) shakeAnim.restart()

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation {
            target: root
            property: "shakeX"
            to: -9
            duration: 45
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            to: 8
            duration: 55
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            to: -5
            duration: 55
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            to: 4
            duration: 55
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            to: 0
            duration: 55
            easing.type: Easing.OutCubic
        }
    }

    // ── wallpaper ───────────────────────────────────────────────────
    Image {
        anchors.fill: parent
        source: root.wallpaperSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        smooth: true
        mipmap: true
    }

    // Slight overall dim plus stronger top/bottom bands keep the clock and
    // the password pill legible without hiding the picture.
    Rectangle {
        anchors.fill: parent
        color: root.scrim
        opacity: 0.08
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.alpha(root.scrim, 0.42)
            }
            GradientStop {
                position: 0.30
                color: root.alpha(root.scrim, 0.0)
            }
            GradientStop {
                position: 0.62
                color: root.alpha(root.scrim, 0.0)
            }
            GradientStop {
                position: 1.0
                color: root.alpha(root.scrim, 0.55)
            }
        }
    }

    // ── clock (top-left) ────────────────────────────────────────────
    Column {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: Math.round(root.width * 0.035)
        anchors.topMargin: Math.round(root.height * 0.05)
        spacing: Math.round(2 * root.s)
        opacity: root.ui

        Text {
            text: Qt.formatDateTime(clock.date, "dddd, MMMM d")
            color: root.fg
            font.family: Theme.font
            font.pixelSize: Math.round(19 * root.s)
            font.weight: Font.DemiBold
            opacity: 0.92
        }

        Text {
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: root.fg
            font.family: Theme.font
            font.pixelSize: Math.round(96 * root.s)
            font.weight: Font.Light
            font.letterSpacing: -2 * root.s
        }
    }

    // ── status (top-right) ──────────────────────────────────────────
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: Math.round(root.width * 0.025)
        anchors.topMargin: Math.round(root.height * 0.045)
        width: statusRow.implicitWidth + Math.round(30 * root.s)
        height: Math.round(36 * root.s)
        radius: height / 2
        color: root.alpha(Theme.base, 0.5)
        opacity: root.ui

        Row {
            id: statusRow
            anchors.centerIn: parent
            spacing: Math.round(16 * root.s)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Net.connected ? Net.icon : Icons.wifi
                color: root.fg
                opacity: Net.connected ? 0.95 : 0.45
                font.family: Theme.iconFont
                font.pixelSize: Math.round(14 * root.s)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Audio.icon
                color: root.fg
                opacity: 0.95
                font.family: Theme.iconFont
                font.pixelSize: Math.round(14 * root.s)
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.round(6 * root.s)
                visible: Power.present

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Power.icon
                    color: Power.low ? Theme.red : root.fg
                    font.family: Theme.iconFont
                    font.pixelSize: Math.round(14 * root.s)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Power.percent + "%"
                    color: Power.low ? Theme.red : root.fg
                    font.family: Theme.font
                    font.pixelSize: Math.round(12 * root.s)
                    font.weight: Font.Medium
                }
            }
        }
    }

    // ── account + password (bottom centre) ──────────────────────────
    Column {
        id: loginBlock

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(root.height * 0.055)
        spacing: Math.round(10 * root.s)
        opacity: root.ui

        transform: Translate {
            x: root.shakeX
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(54 * root.s)
            height: width

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0.0
                        color: Theme.accent
                    }
                    GradientStop {
                        position: 1.0
                        color: Theme.blue
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + Math.round(12 * root.s)
                    height: width
                    radius: width / 2
                    z: -1
                    color: Qt.alpha(Theme.accent, 0.16)
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: parent.width - Math.round(4 * root.s)
                height: width
                radius: width / 2
                color: Theme.surfaceHi

                Text {
                    anchors.centerIn: parent
                    text: root.initials
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Math.round(20 * root.s)
                    font.bold: true
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.displayName
            color: root.fg
            font.family: Theme.font
            font.pixelSize: Math.round(15 * root.s)
            font.weight: Font.Medium
            opacity: 0.95
        }

        Rectangle {
            id: field

            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(345 * root.s)
            height: Math.round(44 * root.s)
            radius: height / 2
            color: root.alpha(Theme.base, 0.55)
            border.width: 1
            border.color: root.failed ? Qt.alpha(Theme.red, 0.8) : input.activeFocus ? root.alpha(root.fg, 0.62) : root.alpha(root.fg, 0.24)

            Behavior on border.color {
                ColorAnimation {
                    duration: Theme.animFast
                }
            }

            TextInput {
                id: input

                anchors.left: parent.left
                anchors.leftMargin: Math.round(18 * root.s)
                anchors.right: revealButton.left
                anchors.rightMargin: Math.round(6 * root.s)
                anchors.verticalCenter: parent.verticalCenter
                echoMode: root.revealPassword ? TextInput.Normal : TextInput.Password
                passwordCharacter: "\u2022"
                color: root.fg
                font.family: Theme.font
                font.pixelSize: Math.round(14 * root.s)
                selectionColor: Theme.accent
                selectedTextColor: Theme.onAccent
                // Mask every character the instant it is typed. Qt's default is
                // 0; the explicit value keeps the behaviour if a platform theme
                // ever raises it.
                passwordMaskDelay: 0
                clip: true

                onAccepted: root.tryUnlock()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text.length === 0
                    text: "Password"
                    color: root.fg
                    opacity: 0.55
                    font.family: Theme.font
                    font.pixelSize: Math.round(14 * root.s)
                }
            }

            Text {
                id: revealButton

                anchors.right: parent.right
                anchors.rightMargin: Math.round(16 * root.s)
                anchors.verticalCenter: parent.verticalCenter
                text: root.revealPassword ? Icons.eyeSlash : Icons.eye
                color: root.fg
                opacity: revealHover.containsMouse ? 0.95 : 0.55
                font.family: Theme.iconFont
                font.pixelSize: Math.round(13 * root.s)

                MouseArea {
                    id: revealHover
                    anchors.fill: parent
                    anchors.margins: -8
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.revealPassword = !root.revealPassword;
                        input.forceActiveFocus();
                    }
                }
            }

        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            height: Math.round(17 * root.s)
            text: root.message
            color: root.failed ? Theme.red : root.fg
            opacity: root.message.length > 0 ? 0.9 : 0
            font.family: Theme.font
            font.pixelSize: Math.round(11 * root.s)

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.animFast
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: Theme.animFast
                }
            }
        }
    }

    // ── brand badge (bottom-left) ───────────────────────────────────
    Rectangle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: Math.round(root.width * 0.03)
        anchors.bottomMargin: Math.round(root.height * 0.045)
        width: Math.round(42 * root.s)
        height: width
        radius: width / 2
        color: root.alpha(Theme.base, 0.5)
        border.width: 1
        border.color: root.alpha(root.fg, 0.14)
        opacity: root.ui

        Logo {
            anchors.centerIn: parent
            size: Math.round(22 * root.s)
        }
    }

    // ── power (bottom-right) ────────────────────────────────────────
    Item {
        id: powerCorner

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: Math.round(root.width * 0.03)
        anchors.bottomMargin: Math.round(root.height * 0.045)
        width: Math.round(42 * root.s)
        height: width
        opacity: root.ui

        Rectangle {
            id: powerButton

            anchors.fill: parent
            radius: width / 2
            color: powerHover.containsMouse || root.powerMenuOpen ? root.alpha(root.fg, 0.26) : root.alpha(Theme.base, 0.5)
            border.width: 1
            border.color: root.alpha(root.fg, 0.14)

            Behavior on color {
                ColorAnimation {
                    duration: Theme.animFast
                }
            }

            Text {
                anchors.centerIn: parent
                text: Icons.power
                color: root.fg
                font.family: Theme.iconFont
                font.pixelSize: Math.round(15 * root.s)
            }

            MouseArea {
                id: powerHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.powerMenuOpen = !root.powerMenuOpen
            }
        }

        Rectangle {
            id: powerMenu

            anchors.right: powerButton.right
            anchors.bottom: powerButton.top
            anchors.bottomMargin: Math.round(10 * root.s)
            width: Math.round(170 * root.s)
            height: powerMenuColumn.implicitHeight + Math.round(12 * root.s)
            radius: Math.round(12 * root.s)
            color: Qt.alpha(Theme.base, 0.94)
            border.width: 1
            border.color: root.alpha(root.fg, 0.12)
            visible: root.powerMenuOpen

            Column {
                id: powerMenuColumn
                anchors.fill: parent
                anchors.margins: Math.round(6 * root.s)
                spacing: Math.round(2 * root.s)

                Rectangle {
                    width: parent.width
                    height: Math.round(36 * root.s)
                    radius: Math.round(8 * root.s)
                    color: suspendHover.containsMouse ? root.alpha(root.fg, 0.10) : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(12 * root.s)
                        anchors.verticalCenter: parent.verticalCenter
                        text: Icons.moon
                        color: root.fg
                        opacity: 0.8
                        font.family: Theme.iconFont
                        font.pixelSize: Math.round(12 * root.s)
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(36 * root.s)
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Suspend"
                        color: root.fg
                        font.family: Theme.font
                        font.pixelSize: Math.round(12 * root.s)
                    }

                    MouseArea {
                        id: suspendHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.powerMenuOpen = false;
                            Actions.suspend();
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: Math.round(36 * root.s)
                    radius: Math.round(8 * root.s)
                    color: restartHover.containsMouse ? root.alpha(root.fg, 0.10) : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(12 * root.s)
                        anchors.verticalCenter: parent.verticalCenter
                        text: Icons.refresh
                        color: root.fg
                        opacity: 0.8
                        font.family: Theme.iconFont
                        font.pixelSize: Math.round(12 * root.s)
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(36 * root.s)
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Restart"
                        color: root.fg
                        font.family: Theme.font
                        font.pixelSize: Math.round(12 * root.s)
                    }

                    MouseArea {
                        id: restartHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.powerMenuOpen = false;
                            Actions.reboot();
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: Math.round(36 * root.s)
                    radius: Math.round(8 * root.s)
                    color: shutdownHover.containsMouse ? root.alpha(root.fg, 0.10) : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(12 * root.s)
                        anchors.verticalCenter: parent.verticalCenter
                        text: Icons.power
                        color: Theme.red
                        font.family: Theme.iconFont
                        font.pixelSize: Math.round(12 * root.s)
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(36 * root.s)
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Shut down"
                        color: Theme.red
                        font.family: Theme.font
                        font.pixelSize: Math.round(12 * root.s)
                    }

                    MouseArea {
                        id: shutdownHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.powerMenuOpen = false;
                            Actions.shutdown();
                        }
                    }
                }
            }
        }
    }

    // Fade the composition in when the lock surface appears.
    NumberAnimation {
        id: enterAnim
        target: root
        property: "ui"
        from: 0
        to: 1
        duration: Theme.anim + 220
        easing.type: Easing.OutCubic
    }
}
