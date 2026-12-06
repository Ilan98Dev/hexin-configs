pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// System timezone through systemd-timedated (timedatectl).
//
// Reading is unprivileged. Setting goes through the timedate1 D-Bus service,
// which polkit lets the active local session change without a password on a
// stock Arch install; if it is refused, lastError carries the reason.
Singleton {
    id: root

    property string zone: ""
    property bool ntp: false
    property bool synced: false
    property var zones: []
    property bool zonesLoaded: false
    property string lastError: ""

    readonly property string locale: Quickshell.env("LANG") || ""

    function refresh() {
        if (!readProc.running)
            readProc.running = true;
    }

    function loadZones() {
        if (zonesLoaded || zonesProc.running)
            return;
        zonesProc.running = true;
    }

    function setZone(z) {
        z = String(z || "").trim();
        if (z === "" || z === zone)
            return;
        run(["timedatectl", "set-timezone", z]);
    }

    function setNtp(on) {
        if (on === ntp)
            return;
        run(["timedatectl", "set-ntp", on ? "true" : "false"]);
    }

    function run(args) {
        if (actionProc.running)
            return;
        lastError = "";
        actionProc.command = args;
        actionProc.running = true;
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: readProc
        command: ["timedatectl", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    if (i < 0)
                        continue;
                    const key = line.slice(0, i);
                    const value = line.slice(i + 1).trim();
                    if (key === "Timezone")
                        root.zone = value;
                    else if (key === "NTP")
                        root.ntp = value === "yes";
                    else if (key === "NTPSynchronized")
                        root.synced = value === "yes";
                }
            }
        }
    }

    Process {
        id: zonesProc
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.zones = text.split("\n").map(x => x.trim()).filter(x => x !== "");
                root.zonesLoaded = true;
            }
        }
    }

    Process {
        id: actionProc
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const t = this.text.trim();
                if (t !== "")
                    root.lastError = t;
            }
        }
        onExited: (code, status) => {
            root.refresh();
            // A successful change is reflected by the next read; a failed one
            // leaves lastError set for the page to show.
            if (code === 0)
                root.lastError = "";
        }
    }
}
