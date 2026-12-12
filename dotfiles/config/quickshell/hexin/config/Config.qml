pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Persistent, live-reloading settings for hexin.
//
// Stored OUTSIDE the Quickshell config directory on purpose: Quickshell reloads
// the whole shell whenever a file inside its config dir changes, which would
// make every settings tweak restart the shell mid-edit.
//
//   ~/.config/hexin/settings.json
//
// Everything in the Settings app writes straight into this file (debounced),
// and the file is watched so external edits apply live too.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/hexin"
    readonly property string path: dir + "/settings.json"

    // Wallpaper bundled with the config, used by the "default" style. Lives
    // next to this file so it is always there, whatever the user does with
    // their own pictures.
    readonly property url defaultWallpaper: Qt.resolvedUrl("../assets/wallpaper.jpg")

    property bool resetting: false
    property bool isLoaded: false

    property alias appearance: adapter.appearance
    property alias bar: adapter.bar
    property alias notifications: adapter.notifications
    property alias controlPanel: adapter.controlPanel
    property alias wallpaper: adapter.wallpaper
    property alias sddm: adapter.sddm
    property alias desktop: adapter.desktop
    property alias hyprland: adapter.hyprland
    property alias apps: adapter.apps
    property alias general: adapter.general
    property alias system: adapter.system
    property alias recording: adapter.recording
    property alias session: adapter.session
    property alias power: adapter.power
    property alias hexinAgent: adapter.hexinAgent

    function resetAll() {
        resetting = true;
        Quickshell.execDetached(["rm", "-f", path]);
        reloadTimer.start();
    }

    // Older configs called the built-in wallpaper "art". It has been replaced
    // by the bundled picture, so fold the old value forward when the file
    // loads (the adapter write below is debounced like any other edit).
    function migrate() {
        // The house palette used to be called UnityOS; keep old settings files
        // working after the rename.
        if (appearance.preset === "UnityOS")
            appearance.preset = "Hexin";
        if (wallpaper.type === "art")
            wallpaper.type = "default";
        // The launcher used to ship with the Arch glyph. That glyph now means
        // "override the image logo", so only fold the old default forward —
        // a glyph the user chose themselves is kept.
        if (bar.launcherIcon === "\uf009")
            bar.launcherIcon = "";
        root.isLoaded = true;
    }

    Timer {
        id: createTimer
        interval: 400
        onTriggered: if (!root.resetting) fileView.writeAdapter()
    }
    Timer {
        id: saveTimer
        interval: 250
        onTriggered: if (!root.resetting) fileView.writeAdapter()
    }
    Timer {
        id: reloadTimer
        interval: 500
        onTriggered: Quickshell.reload(false)
    }

    FileView {
        id: fileView
        path: root.path
        blockLoading: true
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: root.migrate()
        onAdapterUpdated: saveTimer.restart()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound && !root.resetting) {
                Quickshell.execDetached(["mkdir", "-p", root.dir]);
                createTimer.start();
            }
        }

        adapter: JsonAdapter {
            id: adapter

            property JsonObject appearance: JsonObject {
                // "Hexin" is the house palette; other presets ship too.
                property string preset: "Hexin"
                property string accent: ""          // "" = use the preset's accent
                property real opacity: 0.92
                property int radius: 14
                property string font: "JetBrainsMono Nerd Font"
                property string iconFont: "JetBrainsMono Nerd Font"
                property int fontSize: 13
                property bool animations: true
                property int animDuration: 180
            }

            property JsonObject bar: JsonObject {
                property bool enabled: true
                property string style: "solid"       // solid | islands | minimal
                property string position: "top"      // top | bottom
                property bool floating: true
                property int height: 34
                property int margin: 4
                property bool showLauncher: true
                // Empty = use the Hexin star image. A glyph here replaces the
                // image in the bar launcher button.
                property string launcherIcon: ""
                property bool showWorkspaces: true
                property int workspaceCount: 5
                property string workspaceStyle: "dots" // dots | numbers
                property bool showWindowTitle: true
                property int windowTitleWidth: 260
                property bool showMedia: true
                property bool showTray: true
                property bool showStats: false
                property bool showStatus: true
                property bool showVolume: true
                property bool showNetwork: true
                property bool showBluetooth: false
                property bool showBattery: false
                property bool showNotifications: true
                // The bar's REC/stop pill. It only appears while recording;
                // this flag and the arrange strip control whether and where.
                property bool showRecording: true
                // Appears only while the System service reports pending
                // package updates, so a fully up-to-date bar stays quiet.
                property bool showUpdates: true
                // Appears only while Game Mode is active.
                property bool showGameMode: true
                property bool clock24h: true
                property bool clockSeconds: false
                property string dateFormat: "ddd d MMM"
                property string leftOrder: "launcher,workspaces,windowTitle"
                property string rightOrder: "media,tray,stats,updates,recording,gameMode,notifications,status"
                property string centerOrder: "clock"
            }

            property JsonObject notifications: JsonObject {
                property bool popups: true
                property bool dnd: false
                property bool criticalBypassDnd: true
                property string position: "top-right" // top-left | top-center | top-right | bottom-left | bottom-right
                property int timeout: 6               // seconds, 0 = sticky
                property int maxPopups: 4
                property int width: 360
            }

            property JsonObject controlPanel: JsonObject {
                property int width: 400
                property bool showSliders: true
                property bool showTiles: true
                property bool showMedia: true
                property bool showStats: true
                property bool showPower: true
                property int nightLightTemp: 4000
                // What the control panel's Record tile starts.
                property string recordingMode: "region" // region | fullscreen
            }

            property JsonObject wallpaper: JsonObject {
                property string type: "default"  // default | image | none
                property string image: ""        // absolute path when type === "image"
                property real dim: 0.25        // 0..0.8 scrim over image wallpapers
                // Folder the SUPER + W wallpaper picker lists. `~` is expanded.
                property string folder: "~/Pictures/Wallpapers"
                property string pickerLayout: "showcase" // showcase | grid
                property string pickerSort: "newest"     // newest | oldest | name
            }

            // Settings > Lockscreen. The in-session lock screen follows
            // wallpaper + Theme directly; these values only drive the SDDM
            // greeter, which starts before the user session and cannot read
            // ~/.config. Empty values mean "follow the desktop".
            property JsonObject sddm: JsonObject {
                property string wallpaper: ""
                property string accent: ""
                property string base: ""
                property string text: ""
                property string secondary: ""
                property real dim: 0.10
            }

            // Desktop widgets drawn on their own layer between the wallpaper
            // and normal windows. Each widget is independently draggable; the
            // surface takes pointer input for drags, while the bar and normal
            // windows stay on higher layers and receive clicks first.
            property JsonObject desktop: JsonObject {
                property bool enabled: true
                // { "screenName": { "clock": {x,y}, ... } } — filled when a widget is dragged.
                property string layout: "{}"
                property bool showClock: true
                property bool showDate: true
                property bool showStats: true
                property bool showMedia: true
                property bool showBattery: false
                property string clockStyle: "horizontal" // horizontal | vertical | cookie
                property bool clock24h: false
                property bool clockSeconds: false
                property real scale: 1.0
                property real clockScale: 1.0
                property real statsScale: 1.0
                property real mediaScale: 1.0
                property real batteryScale: 1.0
                property bool snapToGrid: true
                property int gridSize: 40
                property real opacity: 0.9
            }

            property JsonObject hyprland: JsonObject {
                property bool manage: true          // write hexin/settings.lua + apply with hyprctl eval
                property int gaps_in: 2
                property int gaps_out: 4
                property int border_size: 1
                property int rounding: 14
                property bool animations: true
                property bool accentBorders: true    // tint window borders with the accent
                property real activeOpacity: 0.95
                property real inactiveOpacity: 0.9
                property bool blur: true
                property int blurSize: 6
                property int blurPasses: 3
                property bool shadow: true
                property int shadowRange: 12
                property int shadowPower: 3
                property bool manageMonitors: false  // write monitors table into settings.lua
                property string monitorsJson: "[]"   // saved monitor rules when manageMonitors is on
                // Input settings written into settings.lua and read by 80-input.lua.
                property string kbLayout: "us"
                property string kbVariant: ""
                property string kbOptions: ""
                property int followMouse: 1
                property real sensitivity: 0
                property string accelProfile: "flat"
                property int repeatRate: 40
                property int repeatDelay: 300
                property bool naturalScroll: true
                property bool tapToClick: true
                property bool disableWhileTyping: true
                property string cursorTheme: "Bibata-Modern-Ice"
                property int cursorSize: 24
            }

            property JsonObject apps: JsonObject {
                // hexin ships its own launcher + clipboard history panels.
                // Leave empty to use the built-in panel; set a command to run
                // an external launcher (fuzzel, rofi, …).
                property string launcher: ""
                property string launcherStyle: "list" // list | compact | grid
                property string terminal: "kitty"
                // Used by Spotlight's web rows (search / open a URL).
                property string browser: "zen-browser"
                property string screenshot: "grim -g \"$(slurp)\" - | wl-copy"
                // Empty = use hexin's built-in Quickshell lock screen.
                property string lock: ""
                property string logout: "hyprctl dispatch 'hl.dsp.exit()'"
                property string suspend: "systemctl suspend"
                property string reboot: "systemctl reboot"
                property string shutdown: "systemctl poweroff"
            }

            property JsonObject general: JsonObject {
                property bool weekStartsMonday: true
                property bool osd: true
                property int osdTimeout: 1500
                // First-run tour. Set once the welcome screen is dismissed;
                // Settings > General can show it again.
                property bool welcomeSeen: false
            }

            // Settings > System. The update checker is the same one the
            // `hexin update --check` command uses (repo + AUR + Flatpak).
            property JsonObject system: JsonObject {
                property bool updateNotifications: true
                // hours | daily | weekly | monthly
                property string updateSchedule: "weekly"
                property int updateIntervalHours: 24
                // Unix timestamp and count of the last completed check, so a
                // shell restart keeps the badge honest between long schedules.
                property double lastUpdateCheck: 0
                property int lastUpdateCount: 0
                property bool showUpdateBadge: true
            }

            // Settings > Recording. The control-panel Record tile still uses
            // controlPanel.recordingMode; these are the capture quality knobs.
            property JsonObject recording: JsonObject {
                property int fps: 60
                property bool audio: true
                property string outputDir: "~/Videos"
            }

            // Settings > Session. `autostart` is a JSON array of shell
            // commands written into settings.lua and run at login by
            // 40-autostart.lua.
            property JsonObject session: JsonObject {
                property string autostart: "[]"
            }

            // Settings > Power. Idle timers are only written when
            // `manageIdle` is on, so a hand-written hypridle.conf is never
            // overwritten by accident.
            property JsonObject power: JsonObject {
                property bool gameBoost: true
                property bool batteryAlerts: true
                property int batteryWarning: 25
                property int batteryCritical: 10
                property bool manageIdle: true
                property bool idleDim: true
                property int dimAfter: 150
                property bool idleLock: true
                property int lockAfter: 300
                property bool idleScreenOff: true
                property int screenOffAfter: 330
                property bool idleSuspend: true
                property int suspendAfter: 1800
            }

            // Settings > HexinAgent. These are policy switches, not provider
            // credentials: the API key and model live in the agent's own state
            // file. The daemon receives them with every request and removes or
            // refuses the matching tools.
            property JsonObject hexinAgent: JsonObject {
                property bool enabled: true          // universal off switch
                property bool projects: true         // create_project + project cwd
                property bool commands: true         // run_command
                property bool files: true            // write_file + edit_file
                property bool packages: true         // pacman/yay/paru installs
                property bool web: true              // fetch_url + web_search
                property bool screenshots: true      // screenshot
                property bool mouse: true            // ydotool pointer, click, scroll
                property bool systemErrors: true     // crash/service alerts with "Fix with AI"
            }
        }
    }
}
