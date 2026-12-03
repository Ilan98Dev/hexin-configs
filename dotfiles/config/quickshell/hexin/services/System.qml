pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Distro-level system state for Settings ▸ System and the update badge.
//
// Nothing here writes to the system. The page can start the packaged helpers
// (`hexin update`, `hexin doctor`, `hexin backup`, `hexin-snapshot`) in a
// terminal or through pkexec, but this singleton only reads.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (root.home + "/.config")
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (root.home + "/.local/state")

    // ───────────── machine ─────────────
    property string osName: "Arch Linux"
    property string osPretty: ""
    property string hostname: ""
    property string kernel: ""
    property string uptime: ""
    property string cpu: ""
    property string gpu: ""
    property string shellVersion: ""
    property bool btrfs: false

    readonly property string session: {
        const desktop = Quickshell.env("XDG_CURRENT_DESKTOP") || "Hyprland";
        const type = Quickshell.env("XDG_SESSION_TYPE") || "wayland";
        return desktop + "  ·  " + type;
    }

    // ───────────── updates + health ─────────────
    property bool checkingUpdates: false
    // Seed from the persisted result so a restart between daily/weekly/monthly
    // checks does not pretend the machine is up to date.
    property bool updatesKnown: (Config.system.lastUpdateCheck || 0) > 0
    property int updateCount: Config.system.lastUpdateCount || 0
    property int repoUpdates: 0
    property int aurUpdates: 0
    property int flatpakUpdates: 0
    property string updatesCheckedAt: (Config.system.lastUpdateCheck || 0) > 0
        ? Qt.formatDateTime(new Date(Config.system.lastUpdateCheck), "MMM d, HH:mm")
        : ""
    property string updatesError: ""

    property bool doctorKnown: false
    property bool doctorHealthy: true
    property int doctorWarnings: 0
    property int doctorFailures: 0
    property var doctorFindings: []

    property var failedUnits: []
    property var snapshots: []
    property var journalErrors: []
    property var backups: []
    property bool loadingJournal: false
    property bool snapshotPending: false
    property string lastExportPath: ""
    property string configTransferStatus: ""

    // Last count/period we announced, so a repeated check in the same period
    // stays quiet while daily/weekly/monthly checks still speak up once.
    property int _notifiedCount: -1
    property string _notifiedPeriod: ""

    readonly property string updateLabel: root.updateCount === 1 ? "1 update" : root.updateCount + " updates"
    readonly property string healthLabel: {
        if (!root.doctorKnown)
            return "Not checked";
        if (root.doctorFailures > 0)
            return root.doctorFailures + (root.doctorFailures === 1 ? " failure" : " failures");
        if (root.doctorWarnings > 0)
            return root.doctorWarnings + (root.doctorWarnings === 1 ? " warning" : " warnings");
        return "Healthy";
    }

    function refresh() {
        kernelProc.running = true;
        gpuProc.running = true;
        versionProc.running = true;
        fstypeProc.running = true;
        doctorProc.running = true;
        unitsProc.running = true;
        backupsProc.running = true;
        snapshotsProc.running = true;
        uptimeFile.reload();
        osFile.reload();
        hostFile.reload();
        cpuFile.reload();
    }

    // Schedule semantics:
    //   hours   – once every updateIntervalHours, counted from the last check
    //   daily   – once per calendar day
    //   weekly  – once every Sunday
    //   monthly – once on the 1st of every month
    function updateCheckDue() {
        const last = Config.system.lastUpdateCheck || 0;
        const now = Date.now();
        const d = new Date();
        const mode = Config.system.updateSchedule || "hours";

        if (mode === "daily")
            return last <= 0 || new Date(last).toDateString() !== d.toDateString();

        if (mode === "weekly") {
            if (d.getDay() !== 0)
                return false;
            return last <= 0 || new Date(last).toDateString() !== d.toDateString();
        }

        if (mode === "monthly") {
            if (d.getDate() !== 1)
                return false;
            return last <= 0 || new Date(last).toDateString() !== d.toDateString();
        }

        return last <= 0 || now - last >= Math.max(1, Config.system.updateIntervalHours) * 60 * 60 * 1000;
    }

    // Stable key for the current notification period. The same pending count
    // checked twice in one period stays quiet; a new day/Sunday/month (or a
    // new hours bucket) speaks up again.
    function updatePeriodKey() {
        const d = new Date();
        const mode = Config.system.updateSchedule || "hours";
        if (mode === "daily")
            return "daily-" + Qt.formatDate(d, "yyyy-MM-dd");
        if (mode === "weekly") {
            const sunday = new Date(d.getFullYear(), d.getMonth(), d.getDate() - d.getDay());
            return "weekly-" + Qt.formatDate(sunday, "yyyy-MM-dd");
        }
        if (mode === "monthly")
            return "monthly-" + Qt.formatDate(d, "yyyy-MM");
        const hours = Math.max(1, Config.system.updateIntervalHours);
        return "hours-" + Math.floor(Date.now() / (hours * 60 * 60 * 1000));
    }

    function checkUpdates() {
        if (checkingUpdates)
            return;
        checkingUpdates = true;
        updatesError = "";
        updateProc.running = true;
    }

    function loadJournal() {
        if (journalProc.running)
            return;
        loadingJournal = true;
        journalProc.running = true;
    }

    // ───────────── actions ─────────────
    function runUpdate() {
        Actions.runInTerminal("hexin update");
    }

    function runDoctor() {
        Actions.runInTerminal("hexin doctor");
    }

    function openJournal() {
        Actions.runInTerminal("journalctl -b -p 4 -xe --no-pager");
    }

    function backupNow() {
        if (backupProc.running)
            return;
        backupProc.running = true;
    }

    function restoreBackup() {
        Actions.runInTerminal("hexin restore");
    }

    function createSnapshot() {
        if (snapshotPending)
            return;
        snapshotPending = true;
        snapshotCreateProc.running = true;
    }

    function copyDiagnostics() {
        if (diagProc.running)
            return;
        diagProc.running = true;
    }

    function exportSettings(destPath) {
        if (exportProc.running)
            return;
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HHmmss");
        const dst = (destPath && String(destPath).trim() !== "") ? String(destPath).trim() : ("~/hexin-settings-" + stamp + ".json");
        exportProc.command = [
            "sh", "-c",
            'src="$1"; dst="$2"; case "$dst" in "~/"*) dst="$HOME/${dst#~/}";; "~") dst="$HOME";; esac; ' +
            '[ -f "$src" ] || { echo "Settings file not found: $src" >&2; exit 1; }; ' +
            'mkdir -p "$(dirname "$dst")" && cp "$src" "$dst.hexin-tmp" && mv "$dst.hexin-tmp" "$dst" && printf "%s\\n" "$dst"',
            "sh", Config.path, dst
        ];
        exportProc.running = true;
    }

    function importSettings(srcPath) {
        if (importProc.running)
            return;
        const src = String(srcPath || "").trim();
        if (src === "") {
            configTransferStatus = "Enter a file path to import.";
            return;
        }
        importProc.command = [
            "sh", "-c",
            'src="$1"; dst="$2"; case "$src" in "~/"*) src="$HOME/${src#~/}";; "~") src="$HOME";; esac; ' +
            '[ -f "$src" ] || { echo "File not found: $src" >&2; exit 1; }; ' +
            'python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert isinstance(d, dict)" "$src" || ' +
            '{ echo "Not a valid Hexin JSON settings object" >&2; exit 1; }; ' +
            'mkdir -p "$(dirname "$dst")"; ' +
            '[ -f "$dst" ] && cp -f "$dst" "$dst.pre-import"; ' +
            'cp "$src" "$dst.hexin-tmp" && mv "$dst.hexin-tmp" "$dst" && printf "%s\\n" "$src"',
            "sh", src, Config.path
        ];
        importProc.running = true;
    }

    // ───────────── parsing ─────────────
    function parseOsRelease(text) {
        const map = ({});
        for (const line of String(text).split("\n")) {
            const i = line.indexOf("=");
            if (i < 0)
                continue;
            map[line.slice(0, i).trim()] = line.slice(i + 1).trim().replace(/^"|"$/g, "");
        }
        root.osName = map.NAME || map.ID || "Linux";
        root.osPretty = map.PRETTY_NAME || root.osName;
    }

    function parseUptime(text) {
        const seconds = parseFloat(String(text).trim().split(/\s+/)[0]);
        if (!isFinite(seconds) || seconds < 0) {
            root.uptime = "";
            return;
        }
        const d = Math.floor(seconds / 86400);
        const h = Math.floor((seconds % 86400) / 3600);
        const m = Math.floor((seconds % 3600) / 60);
        root.uptime = (d > 0 ? d + "d " : "") + (h > 0 ? h + "h " : "") + m + "m";
    }

    function parseCpu(text) {
        const m = String(text).match(/^model name\s*:\s*(.+)$/m);
        root.cpu = m ? m[1].trim() : "";
    }

    function parseUpdates(text) {
        root.checkingUpdates = false;
        const src = String(text);
        const repo = /Repo updates:\s+(\d+)/.exec(src);
        const aur = /AUR updates:\s+(\d+)/.exec(src);
        const flat = /Flatpak updates:\s+(\d+)/.exec(src);
        const total = /Total available:\s+(\d+)/.exec(src);

        if (repo || aur || flat || total) {
            root.repoUpdates = repo ? parseInt(repo[1]) : 0;
            root.aurUpdates = aur ? parseInt(aur[1]) : 0;
            root.flatpakUpdates = flat ? parseInt(flat[1]) : 0;
            root.updateCount = total ? parseInt(total[1]) : (root.repoUpdates + root.aurUpdates + root.flatpakUpdates);
        } else {
            // `pacman -Qu` / `checkupdates` fallback: one package per line.
            const lines = src.split("\n").filter(line => {
                const t = line.trim();
                return t.length > 0 && !t.startsWith("warning:") && !t.startsWith("error:");
            });
            root.repoUpdates = lines.length;
            root.aurUpdates = 0;
            root.flatpakUpdates = 0;
            root.updateCount = lines.length;
        }

        root.updatesKnown = true;
        root.updatesCheckedAt = Qt.formatDateTime(new Date(), "MMM d, HH:mm");
        root.maybeNotify();
    }

    function maybeNotify() {
        if (!Config.system.updateNotifications)
            return;
        if (root.updateCount <= 0) {
            root._notifiedCount = 0;
            return;
        }
        const period = root.updatePeriodKey();
        if (root.updateCount === root._notifiedCount && period === root._notifiedPeriod)
            return;
        root._notifiedCount = root.updateCount;
        root._notifiedPeriod = period;
        Notifs.notify("Updates available",
            root.updateCount + (root.updateCount === 1 ? " package is" : " packages are") +
            " waiting. Open Settings → System to review them.", "software-update-available");
    }

    function parseDoctor(text) {
        try {
            const data = JSON.parse(text || "{}");
            if (typeof data.healthy !== "boolean")
                return;
            root.doctorKnown = true;
            root.doctorHealthy = data.healthy;
            root.doctorWarnings = parseInt(data.warnings) || 0;
            root.doctorFailures = parseInt(data.failures) || 0;
            root.doctorFindings = Array.isArray(data.findings) ? data.findings : [];
        } catch (e) {
            // Older CLI without --json; leave the card in "Not checked".
        }
    }

    function parseUnits(text) {
        const out = [];
        for (const raw of String(text).split("\n")) {
            const line = raw.trim();
            if (line === "")
                continue;
            const cut = line.indexOf("|");
            if (cut < 0)
                continue;
            const scope = line.slice(0, cut);
            const parts = line.slice(cut + 1).trim().split(/\s+/);
            if (parts.length === 0 || parts[0] === "")
                continue;
            out.push({
                scope: scope,
                unit: parts[0],
                description: parts.slice(4).join(" ")
            });
        }
        root.failedUnits = out;
    }

    function parseBackups(text) {
        const out = [];
        for (const raw of String(text).split("\n")) {
            const line = raw.trim();
            if (!line.startsWith("/") || line.indexOf("backup-") < 0)
                continue;
            const parts = line.split("/");
            out.push({
                name: parts[parts.length - 1],
                path: line
            });
        }
        root.backups = out;
    }

    function parseSnapshots(text) {
        const out = [];
        for (const raw of String(text).split("\n")) {
            const line = raw.trim();
            if (line !== "")
                out.push(line);
        }
        root.snapshots = out.slice(0, 20);
    }

    function parseJournal(text) {
        root.loadingJournal = false;
        root.journalErrors = String(text).split("\n").filter(l => l.trim() !== "").slice(-14);
    }

    // ───────────── machine files ─────────────
    FileView {
        id: osFile
        path: "/etc/os-release"
        onLoaded: root.parseOsRelease(text())
    }

    FileView {
        id: hostFile
        path: "/etc/hostname"
        onLoaded: root.hostname = text().trim()
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: root.parseUptime(text())
    }

    FileView {
        id: cpuFile
        path: "/proc/cpuinfo"
        onLoaded: root.parseCpu(text())
    }

    Process {
        id: kernelProc
        command: ["uname", "-r"]
        stdout: StdioCollector {
            onStreamFinished: root.kernel = text.trim()
        }
    }

    Process {
        id: gpuProc
        command: ["sh", "-c",
            'if command -v lspci >/dev/null 2>&1; then ' +
            "lspci -nn 2>/dev/null | grep -Ei 'vga|3d|display' | sed 's/.*: //' | head -1; " +
            'else for f in /sys/class/drm/card*/device/uevent; do [ -f "$f" ] && sed -n "s/^DRIVER=//p" "$f" | head -1 && break; done; fi']
        stdout: StdioCollector {
            onStreamFinished: root.gpu = text.trim()
        }
    }

    Process {
        id: versionProc
        command: ["sh", "-c", "command -v hexin >/dev/null 2>&1 && hexin --version 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                root.shellVersion = t === "" ? "source checkout" : t.replace(/^hexin\s+/i, "Hexin ");
            }
        }
    }

    Process {
        id: fstypeProc
        command: ["findmnt", "-no", "FSTYPE", "/"]
        stdout: StdioCollector {
            onStreamFinished: root.btrfs = text.trim() === "btrfs"
        }
    }

    // ───────────── updates ─────────────
    Timer {
        // One cheap tick decides whether the configured rhythm is due. The
        // real check (`hexin update --check`, read-only) only runs then.
        interval: 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (root.updateCheckDue())
                root.checkUpdates();
        }
    }

    Process {
        id: updateProc
        command: ["sh", "-c",
            "if command -v hexin >/dev/null 2>&1; then hexin update --check 2>/dev/null; " +
            "elif command -v checkupdates >/dev/null 2>&1; then checkupdates 2>/dev/null; " +
            "else pacman -Qu 2>/dev/null; fi"]
        stdout: StdioCollector {
            onStreamFinished: root.parseUpdates(text)
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                if (t !== "")
                    root.updatesError = t.split("\n")[0];
            }
        }
        onExited: (code, status) => {
            root.checkingUpdates = false;
            // Remember a completed check so the schedule does not repeat it,
            // and keep the badge count across restarts.
            if (code === 0) {
                Config.system.lastUpdateCheck = Date.now();
                Config.system.lastUpdateCount = root.updateCount;
            }
        }
    }

    Process {
        id: doctorProc
        command: ["sh", "-c", "command -v hexin >/dev/null 2>&1 && hexin doctor --json 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.parseDoctor(text)
        }
    }

    Process {
        id: unitsProc
        command: ["sh", "-c",
            "systemctl --failed --plain --no-legend --no-pager 2>/dev/null | sed 's/^/system|/'; " +
            "systemctl --user --failed --plain --no-legend --no-pager 2>/dev/null | sed 's/^/user|/'"]
        stdout: StdioCollector {
            onStreamFinished: root.parseUnits(text)
        }
    }

    Process {
        id: backupsProc
        command: ["sh", "-c", "command -v hexin >/dev/null 2>&1 && hexin restore --list 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.parseBackups(text)
        }
    }

    Process {
        id: backupProc
        command: ["sh", "-c", "command -v hexin >/dev/null 2>&1 && hexin backup 2>&1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                if (t !== "")
                    Notifs.notify("Config backup", t.split("\n").pop(), "document-save");
                backupsProc.running = true;
            }
        }
    }

    Process {
        id: snapshotsProc
        command: ["sh", "-c",
            'h=$(command -v hexin-snapshot 2>/dev/null || echo "$HOME/.local/bin/hexin-snapshot"); ' +
            'out=""; [ -x "$h" ] && out=$("$h" --list 2>/dev/null | head -20); ' +
            'if [ -n "$out" ]; then printf "%s\\n" "$out"; ' +
            'elif command -v snapper >/dev/null 2>&1 && snapper -c root list >/dev/null 2>&1; then ' +
            'snapper -c root list 2>/dev/null | head -20; ' +
            'else for d in /.snapshots "$HOME/.snapshots"; do [ -d "$d" ] && ls -1 "$d" 2>/dev/null; done | head -20; fi']
        stdout: StdioCollector {
            onStreamFinished: root.parseSnapshots(text)
        }
    }

    Process {
        id: snapshotCreateProc
        command: ["sh", "-c",
            'p=$(command -v hexin-snapshot 2>/dev/null || echo "$HOME/.local/bin/hexin-snapshot"); ' +
            '[ -x "$p" ] || p=/usr/share/hexin/bin/hexin-snapshot; pkexec "$p" 2>&1']
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                if (t !== "")
                    Notifs.notify("Snapshot", t.split("\n").pop(), "document-save");
            }
        }
        onExited: (code, status) => {
            root.snapshotPending = false;
            if (code !== 0)
                Notifs.notify("Snapshot failed", "The snapshot helper was cancelled or could not run.", "dialog-warning");
            snapshotsProc.running = true;        }
    }

    Process {
        id: journalProc
        command: ["journalctl", "-b", "-p", "3", "-n", "30", "--no-pager", "-o", "short-iso"]
        stdout: StdioCollector {
            onStreamFinished: root.parseJournal(text)
        }
        onExited: (code, status) => root.loadingJournal = false
    }

    Process {
        id: diagProc
        command: ["sh", "-c",
            'p="$1"; [ -x "$p" ] || p=/usr/share/hexin/bin/hexin-diagnostics; ' +
            '[ -x "$p" ] || { echo "hexin-diagnostics is not installed" >&2; exit 127; }; ' +
            '"$p" | wl-copy',
            "sh", root.home + "/.local/bin/hexin-diagnostics"]
        onExited: (code, status) => {
            if (code === 0)
                Notifs.notify("Diagnostics", "Machine report copied to the clipboard", "edit-copy");
            else
                Notifs.notify("Diagnostics failed", "hexin-diagnostics or wl-copy is missing.", "dialog-warning");
        }
    }

    Process {
        id: exportProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const p = text.trim();
                if (p !== "") {
                    root.lastExportPath = p;
                    root.configTransferStatus = "Exported to " + p;
                }
            }
        }
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const err = text.trim();
                if (err !== "")
                    root.configTransferStatus = err;
            }
        }
        onExited: (code, status) => {
            if (code === 0)
                Notifs.notify("Settings exported", root.lastExportPath || "Saved settings bundle", "document-save");
            else
                Notifs.notify("Export failed", root.configTransferStatus || "Could not write settings file.", "dialog-warning");
        }
    }

    Process {
        id: importProc
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const err = text.trim();
                if (err !== "")
                    root.configTransferStatus = err;
            }
        }
        onExited: (code, status) => {
            if (code === 0) {
                root.configTransferStatus = "Imported settings — reloading shell…";
                Notifs.notify("Settings imported", "Backup saved to settings.json.pre-import. Reloading shell.", "document-open");
                importReloadTimer.restart();
            } else {
                Notifs.notify("Import failed", root.configTransferStatus || "Could not import settings file.", "dialog-warning");
            }
        }
    }

    Timer {
        id: importReloadTimer
        interval: 350
        onTriggered: Quickshell.reload(false)
    }
}
