import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

// Distro maintenance: what this machine is, what needs updating, what broke,
// what can be rolled back, and where the logs are.
//
// The page only reads; every action either runs the packaged `hexin` command in
// the configured terminal or asks pkexec for a snapshot. Nothing here changes
// the system silently.
SettingsPage {
    id: page

    title: "System"
    subtitle: "Machine details, package updates, services, snapshots and logs."

    readonly property var machineRows: [
        {
            label: "System",
            value: System.osPretty || System.osName || "Detecting…"
        },
        {
            label: "Kernel",
            value: System.kernel || "Detecting…"
        },
        {
            label: "Host",
            value: System.hostname || "—"
        },
        {
            label: "Uptime",
            value: System.uptime || "—"
        },
        {
            label: "Processor",
            value: System.cpu || "Detecting…"
        },
        {
            label: "Graphics",
            value: System.gpu || "Detecting…"
        },
        {
            label: "Memory",
            value: SysStats.memTotal > 0 ? SysStats.gb(SysStats.memTotal) + " · " + Math.round(SysStats.mem * 100) + "% used" : "—"
        },
        {
            label: "Root disk",
            value: SysStats.diskTotal > 0 ? SysStats.gb(SysStats.diskTotal) + " · " + Math.round(SysStats.disk * 100) + "% used" : "—"
        },
        {
            label: "Session",
            value: System.session
        },
        {
            label: "Hexin",
            value: System.shellVersion || "—"
        }
    ]

    Component.onCompleted: System.refresh()

    // Failed/warned doctor findings, capped so the card stays readable.
    readonly property var issues: {
        const all = System.doctorFindings || [];
        const out = [];
        for (let i = 0; i < all.length && out.length < 8; i++) {
            const f = all[i];
            if (f && f.level !== "ok")
                out.push(f);
        }
        return out;
    }

    SectionLabel {
        text: "Machine"
    }

    Card {
        Layout.fillWidth: true
        spacing: 7

        Repeater {
            model: page.machineRows

            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 16

                Txt {
                    text: modelData.label
                    color: Theme.subtext
                    Layout.preferredWidth: 92
                }
                Txt {
                    text: modelData.value
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }
    }

    SectionLabel {
        text: "Updates"
    }

    SettingRow {
        title: !System.updatesKnown
            ? "Update status not checked yet"
            : (System.updateCount > 0 ? System.updateLabel + " available" : "Everything is up to date")
        description: {
            if (System.checkingUpdates)
                return "Checking the repositories…";
            if (!System.updatesKnown)
                return "The first check follows the schedule below.";
            const parts = [];
            if (System.repoUpdates > 0)
                parts.push(System.repoUpdates + " repo");
            if (System.aurUpdates > 0)
                parts.push(System.aurUpdates + " AUR");
            if (System.flatpakUpdates > 0)
                parts.push(System.flatpakUpdates + " Flatpak");
            const counts = parts.length > 0
                ? parts.join(" · ")
                : (System.updateCount > 0 ? System.updateLabel + " from the last check" : "No pending packages");
            return counts + (System.updatesCheckedAt !== "" ? " · checked " + System.updatesCheckedAt : "");
        }

        RowLayout {
            spacing: 8

            ActionButton {
                label: "Check"
                glyph: Icons.refresh
                enabled: !System.checkingUpdates
                onClicked: System.checkUpdates()
            }
            ActionButton {
                label: "Update now"
                glyph: Icons.download
                primary: true
                enabled: System.updateCount > 0
                onClicked: System.runUpdate()
            }
        }
    }

    SettingRow {
        title: "Update notifications"
        description: "Show a notification and a bar badge when packages are waiting. The check uses `hexin update --check` (repo, AUR and Flatpak)."

        Toggle {
            checked: Config.system.updateNotifications
            onToggled: v => Config.system.updateNotifications = v
        }
    }

    SettingRow {
        title: "Check schedule"
        description: {
            switch (Config.system.updateSchedule) {
            case "daily":
                return "Checks once a day and tells you when packages are waiting.";
            case "weekly":
                return "Checks every Sunday and tells you when packages are waiting.";
            case "monthly":
                return "Checks on the 1st of every month and tells you when packages are waiting.";
            default:
                return "Checks every " + Config.system.updateIntervalHours + " hours and tells you when packages are waiting.";
            }
        }

        Select {
            Layout.preferredWidth: 168
            options: [
                { label: "Every few hours", value: "hours" },
                { label: "Daily", value: "daily" },
                { label: "Weekly (Sunday)", value: "weekly" },
                { label: "Monthly (1st)", value: "monthly" }
            ]
            current: Config.system.updateSchedule
            onSelected: v => Config.system.updateSchedule = v
        }

        ValueSlider {
            visible: Config.system.updateSchedule === "hours"
            from: 1
            to: 24
            step: 1
            suffix: " h"
            value: Config.system.updateIntervalHours
            onMoved: v => Config.system.updateIntervalHours = Math.round(v)
        }
    }

    SettingRow {
        title: "Update badge in the bar"
        description: "Show the pending count in the bar. Hidden while everything is up to date."

        Toggle {
            checked: Config.system.showUpdateBadge
            onToggled: v => Config.system.showUpdateBadge = v
        }
    }

    SectionLabel {
        text: "Health"
    }

    SettingRow {
        title: "Hexin installation"
        description: {
            if (!System.doctorKnown)
                return "Run the doctor to check paths, helper scripts and required tools.";
            if (System.doctorFailures > 0)
                return System.doctorFailures + " failure(s) and " + System.doctorWarnings + " warning(s). Run the doctor to see them.";
            return System.doctorWarnings > 0 ? System.doctorWarnings + " warning(s), no failures." : "No failures or warnings.";
        }

        ActionButton {
            label: "Doctor"
            glyph: Icons.warning
            onClicked: System.runDoctor()
        }
    }

    Card {
        visible: page.issues.length > 0
        Layout.fillWidth: true
        spacing: 4

        Repeater {
            model: page.issues

            Txt {
                required property var modelData
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSmall + 1
                color: modelData.level === "fail" ? Theme.red : Theme.yellow
                text: (modelData.level === "fail" ? "✕ " : "! ") + modelData.message
            }
        }
    }

    Card {
        Layout.fillWidth: true
        spacing: 6

        RowLayout {
            Layout.fillWidth: true

            Txt {
                text: "Failed systemd units"
                font.bold: true
                Layout.fillWidth: true
            }
            ActionButton {
                label: "Refresh"
                glyph: Icons.refresh
                onClicked: System.refresh()
            }
        }

        Txt {
            visible: System.failedUnits.length === 0
            text: "No failed units."
            color: Theme.green
        }

        Repeater {
            model: System.failedUnits

            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 1

                Txt {
                    text: (modelData.scope === "user" ? "user · " : "system · ") + modelData.unit
                    font.family: "monospace"
                    font.pixelSize: Theme.fontSmall + 1
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Txt {
                    visible: modelData.description !== ""
                    text: modelData.description
                    color: Theme.subtext
                    font.pixelSize: Theme.fontSmall
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }
    }

    SectionLabel {
        text: "Snapshots"
    }

    Card {
        Layout.fillWidth: true
        spacing: 6

        Txt {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: System.btrfs ? "Read-only Btrfs snapshots of the root subvolume. Creating one asks for your password through pkexec." : "The root filesystem is not Btrfs, so Hexin snapshots are unavailable. The installer's Btrfs layout provides them."
            color: System.btrfs ? Theme.subtext : Theme.yellow
        }

        Txt {
            visible: System.btrfs && System.snapshots.length === 0
            text: "No snapshots yet."
            color: Theme.subtext
        }

        Repeater {
            model: System.snapshots

            Txt {
                required property string modelData
                text: "· " + modelData
                font.family: "monospace"
                font.pixelSize: Theme.fontSmall + 1
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ActionButton {
                label: System.snapshotPending ? "Creating…" : "Create snapshot"
                glyph: Icons.snapshot
                enabled: System.btrfs && !System.snapshotPending
                onClicked: System.createSnapshot()
            }
            ActionButton {
                label: "Refresh"
                glyph: Icons.refresh
                onClicked: System.refresh()
            }
        }
    }

    SectionLabel {
        text: "Config backups"
    }

    SettingRow {
        title: System.backups.length > 0 ? System.backups.length + " config backup(s)" : "No config backups yet"
        description: System.backups.length > 0 ? "Newest: " + System.backups[0].name + ". Backups cover ~/.config and the helper scripts." : "`hexin backup` snapshots ~/.config before you experiment."

        ActionButton {
            label: "Back up now"
            glyph: Icons.backup
            onClicked: System.backupNow()
        }
    }

    SettingRow {
        title: "Restore a backup"
        description: "Opens `hexin restore` in the terminal. It takes a safety backup of the current config before overwriting anything."

        ActionButton {
            label: "Restore"
            glyph: Icons.refresh
            danger: true
            enabled: System.backups.length > 0
            onClicked: System.restoreBackup()
        }
    }

    SectionLabel {
        text: "Logs and diagnostics"
    }

    SettingRow {
        title: "Session journal"
        description: "Errors from this boot. Opening the full journal uses the configured terminal."

        RowLayout {
            spacing: 8

            ActionButton {
                label: System.loadingJournal ? "Loading…" : "Show errors"
                glyph: Icons.journal
                enabled: !System.loadingJournal
                onClicked: System.loadJournal()
            }
            ActionButton {
                label: "Open journal"
                glyph: Icons.terminal
                onClicked: System.openJournal()
            }
        }
    }

    Card {
        visible: System.journalErrors.length > 0
        Layout.fillWidth: true
        spacing: 4

        Txt {
            Layout.fillWidth: true
            wrapMode: Text.WrapAnywhere
            font.family: "monospace"
            font.pixelSize: Theme.fontSmall
            color: Theme.subtext
            text: System.journalErrors.join("\n")
        }
    }

    SettingRow {
        title: "Copy diagnostics"
        description: "Collect the OS, kernel, hardware, Hexin version, failed units, updates and recent errors into the clipboard."

        ActionButton {
            label: "Copy"
            glyph: Icons.clipboard
            onClicked: System.copyDiagnostics()
        }
    }
}
