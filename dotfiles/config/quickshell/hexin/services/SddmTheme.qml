pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Settings > Lockscreen.
//
// The in-session lock screen follows Config.wallpaper + Theme automatically.
// SDDM starts before the user session, so its greeter cannot read ~/.config.
// This singleton bridges the two: it resolves the effective desktop look,
// stores the user's SDDM overrides in settings.json, and asks the
// hexin-sddm-theme helper (through pkexec) to write the installed system
// theme.
Singleton {
    id: root

    readonly property string themeDir: Quickshell.env("HEXIN_SDDM_THEME_DIR") || "/usr/share/sddm/themes/hexin"
    readonly property string themeConf: themeDir + "/theme.conf"

    // Filled by `probe`. The packaged helper wins; the ~/.local/bin copy is
    // what `hexin materialize` installs for a source checkout.
    property string helperPath: ""
    property bool running: false
    property string statusText: ""
    property bool statusError: false
    property string lastError: ""

    // ── effective look ─────────────────────────────────────────────
    // An empty override follows the desktop. This is what makes the QS lock
    // screen and the preview agree with the rest of the shell without the
    // user picking the same colours twice.
    readonly property string desktopWallpaper: {
        let p = Theme.wallpaperPath();
        if (!p.length)
            p = String(Config.defaultWallpaper || "").replace(/^file:\/\//, "");
        return p;
    }
    readonly property string desktopAccent: hex(Theme.accent)
    readonly property string desktopBase: hex(Theme.base)
    readonly property string desktopText: hex(Theme.text)
    readonly property string desktopSecondary: hex(Theme.blue)

    readonly property string wallpaper: Config.sddm.wallpaper.length > 0 ? Config.sddm.wallpaper : desktopWallpaper
    readonly property string accent: Config.sddm.accent.length > 0 ? Config.sddm.accent : desktopAccent
    readonly property string base: Config.sddm.base.length > 0 ? Config.sddm.base : desktopBase
    readonly property string text: Config.sddm.text.length > 0 ? Config.sddm.text : desktopText
    readonly property string secondary: Config.sddm.secondary.length > 0 ? Config.sddm.secondary : desktopSecondary
    readonly property real dim: (Config.sddm.dim >= 0 && Config.sddm.dim <= 0.7) ? Config.sddm.dim : 0.1

    readonly property string previewSource: {
        if (wallpaper.length > 0)
            return wallpaper.startsWith("file://") ? wallpaper : "file://" + wallpaper;
        return String(Config.defaultWallpaper || "");
    }

    // ── installed theme ────────────────────────────────────────────
    property string themeText: ""
    property string mainText: ""

    readonly property bool installed: themeFile.loaded
    readonly property bool themeCurrent: mainText.indexOf("config.accent") >= 0
    readonly property var applied: parseIni(themeText)
    readonly property bool available: helperPath.length > 0 && installed && themeCurrent

    function hex(c) {
        try {
            const r = Math.round(c.r * 255);
            const g = Math.round(c.g * 255);
            const b = Math.round(c.b * 255);
            return "#" + ((1 << 24) | (r << 16) | (g << 8) | b).toString(16).slice(1);
        } catch (e) {
            return "#000000";
        }
    }

    function parseIni(raw) {
        const out = {};
        const lines = String(raw || "").split(/\r?\n/);
        for (let i = 0; i < lines.length; i++) {
            const m = lines[i].match(/^\s*([A-Za-z0-9_]+)\s*=\s*(.*?)\s*$/);
            if (m)
                out[m[1]] = m[2];
        }
        return out;
    }

    function apply() {
        if (root.running)
            return;
        if (!root.helperPath.length) {
            root.statusText = "The hexin-sddm-theme helper is not installed. Update the hexin package or run `hexin materialize`.";
            root.statusError = true;
            return;
        }
        if (!root.installed) {
            root.statusText = "The Hexin SDDM theme is not installed in " + root.themeDir + ".";
            root.statusError = true;
            return;
        }
        if (!root.themeCurrent) {
            root.statusText = "The installed SDDM theme is out of date. Copy the current sddm/hexin files into " + root.themeDir + ".";
            root.statusError = true;
            return;
        }

        const args = ["pkexec", root.helperPath, "--theme-dir", root.themeDir];
        if (root.wallpaper.length > 0)
            args.push("--wallpaper", root.wallpaper);
        args.push("--accent", root.accent, "--base", root.base, "--text", root.text, "--secondary", root.secondary, "--dim", root.dim.toFixed(2));

        apProc.command = args;
        root.lastError = "";
        root.statusText = "Waiting for authentication\u2026";
        root.statusError = false;
        root.running = true;
        apProc.running = true;
    }

    // Clear the overrides so the login screen follows the desktop palette and
    // wallpaper. The next Apply pushes those values to the system theme.
    function followDesktop() {
        Config.sddm.wallpaper = "";
        Config.sddm.accent = "";
        Config.sddm.base = "";
        Config.sddm.text = "";
        Config.sddm.secondary = "";
        Config.sddm.dim = 0.10;
        root.statusText = "";
        root.statusError = false;
    }

    Process {
        id: probe
        running: true
        command: ["sh", "-c",
            'for p in /usr/share/hexin/bin/hexin-sddm-theme "$HOME/.local/bin/hexin-sddm-theme"; do ' +
            '[ -x "$p" ] && { printf %s "$p"; exit 0; }; done; exit 1']
        stdout: StdioCollector {
            onStreamFinished: root.helperPath = text.trim()
        }
    }

    FileView {
        id: themeFile
        path: root.themeConf
        watchChanges: true
        printErrors: false
        onLoaded: root.themeText = text()
        onTextChanged: root.themeText = text()
    }

    FileView {
        id: mainFile
        path: root.themeDir + "/Main.qml"
        watchChanges: true
        printErrors: false
        onLoaded: root.mainText = text()
        onTextChanged: root.mainText = text()
        onLoadFailed: root.mainText = ""
    }

    Process {
        id: apProc
        running: false
        stderr: StdioCollector {
            id: apErr
            waitForEnd: true
        }
        stdout: StdioCollector {
            id: apOut
            waitForEnd: true
        }
        onExited: (code, status) => {
            root.running = false;
            if (code === 0) {
                root.statusText = "Applied. It appears on the next SDDM login.";
                root.statusError = false;
                return;
            }
            if (code === 126) {
                root.statusText = "Authentication was dismissed; nothing changed.";
                root.statusError = true;
                return;
            }
            const err = String(apErr.text || "").trim();
            const out = String(apOut.text || "").trim();
            root.statusText = err.length > 0 ? err : (out.length > 0 ? out : "Could not update the SDDM theme (exit " + code + ").");
            root.statusError = true;
        }
    }
}
