pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Audio levels for the desktop music widget, streamed from cava in raw mode.
// The bundled config writes one semicolon-separated frame per line, so a
// SplitParser turns it into a small normalised 0..1 array for CavaBars.
Singleton {
    id: root

    // cava only needs to run while the desktop media widget can be seen.
    readonly property bool wanted: Config.desktop.enabled && Config.desktop.showMedia
    readonly property int barCount: 14
    readonly property int range: 100

    property var levels: []
    property bool available: false

    function readLine(line) {
        const parts = String(line).split(";");
        const next = [];
        for (let i = 0; i < root.barCount; i++) {
            const value = Number(parts[i]);
            next.push(isFinite(value) ? Math.max(0, Math.min(1, value / root.range)) : 0);
        }
        root.levels = next;
        root.available = true;
    }

    function start() {
        if (root.wanted && !proc.running)
            proc.running = true;
    }

    function stop() {
        retry.stop();
        proc.running = false;
        root.levels = [];
        root.available = false;
    }

    onWantedChanged: {
        if (wanted)
            start();
        else
            stop();
    }

    Component.onCompleted: if (wanted) Qt.callLater(start)

    Process {
        id: proc

        running: false
        command: ["cava", "-p", Quickshell.shellPath("assets/cava-desktop.conf")]

        stdout: SplitParser {
            onRead: data => root.readLine(data)
        }

        // cava exits when the audio server restarts, or if it was not ready at
        // login. Try again while the widget still wants levels.
        onExited: (code, status) => {
            root.available = false;
            if (root.wanted)
                retry.restart();
        }
    }

    Timer {
        id: retry
        interval: 4000
        repeat: false
        onTriggered: root.start()
    }
}
