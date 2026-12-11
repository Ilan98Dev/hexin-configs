pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.config

// Battery + power profile (UPower / power-profiles-daemon).
Singleton {
    id: root

    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev !== null && dev.isPresent && dev.isLaptopBattery
    readonly property int percent: present ? Math.round(dev.percentage * 100) : 0
    readonly property bool charging: present && dev.state === UPowerDeviceState.Charging
    readonly property bool plugged: present && !UPower.onBattery
    readonly property bool low: present && !plugged && percent <= 20

    readonly property string icon: charging ? Icons.bolt : Icons.battery[Math.min(4, Math.floor(percent / 20))]
    readonly property color color: charging ? Theme.green : (low ? Theme.red : (percent <= 40 && !plugged ? Theme.yellow : Theme.text))

    readonly property string eta: {
        if (!present)
            return "";
        const s = charging ? dev.timeToFull : dev.timeToEmpty;
        if (!s || s <= 0)
            return plugged ? "Plugged in" : "";
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        return (h > 0 ? h + "h " : "") + m + "m " + (charging ? "to full" : "left");
    }

    readonly property string healthLabel: {
        if (!present)
            return "";
        if (dev.healthPercentage > 0)
            return Math.round(dev.healthPercentage) + "% health";
        return "";
    }

    // ───────────── low-battery alerts ─────────────
    // One warning and one critical notice per discharge cycle. Both flags
    // reset when the charger is connected, so a later discharge alerts again.
    property bool _warned: false
    property bool _critical: false
    // UPower exposes the display device before it has read the percentage and
    // AC state, so a fresh login briefly looks like an unplugged 0% battery.
    // Wait for the first stable readings before arming the alerts.
    property bool _armed: false

    Timer {
        id: alertArm
        interval: 4000
        running: true
        onTriggered: {
            root._armed = true;
            root.checkBattery();
        }
    }

    // ---- power profiles ----
    // Power profiles are not tied to a battery: desktops with
    // power-profiles-daemon expose them too. `present` alone hid the tile
    // there, so accept a performance profile as proof the service exists.
    readonly property bool hasProfiles: present || PowerProfiles.hasPerformanceProfile
    readonly property int profile: PowerProfiles.profile
    readonly property bool performance: profile === PowerProfile.Performance
    readonly property string profileName: profile === PowerProfile.PowerSaver ? "Power saver" : (profile === PowerProfile.Performance ? "Performance" : "Balanced")
    readonly property string profileIcon: profile === PowerProfile.PowerSaver ? Icons.leaf : (profile === PowerProfile.Performance ? Icons.rocket : Icons.balance)

    function cycleProfile() {
        if (profile === PowerProfile.PowerSaver)
            PowerProfiles.profile = PowerProfile.Balanced;
        else if (profile === PowerProfile.Balanced)
            PowerProfiles.profile = PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver;
        else
            PowerProfiles.profile = PowerProfile.PowerSaver;
    }

    readonly property string profileKey: profile === PowerProfile.PowerSaver ? "saver" : (profile === PowerProfile.Performance ? "performance" : "balanced")

    function setProfile(key) {
        if (!hasProfiles)
            return;
        PowerProfiles.profile = key === "saver" ? PowerProfile.PowerSaver : (key === "performance" ? PowerProfile.Performance : PowerProfile.Balanced);
    }

    // ───────────── battery alerts ─────────────
    function clamp(value, lo, hi) {
        return Math.max(lo, Math.min(hi, Math.round(value)));
    }

    function checkBattery() {
        if (!root._armed || !Config.power.batteryAlerts || !present || plugged)
            return;
        // A live battery cannot meaningfully sit at 0% while the shell is
        // running; treat it as an unpopulated reading, not a critical alert.
        if (percent <= 0)
            return;
        const warn = clamp(Config.power.batteryWarning, 5, 50);
        const crit = Math.min(warn - 1, clamp(Config.power.batteryCritical, 1, 49));
        if (percent <= crit && !root._critical) {
            root._critical = true;
            root._warned = true;
            Notifs.notify("Battery critical", "Battery at " + percent + "%. Connect the charger now.", "battery-caution");
        } else if (percent <= warn && !root._warned) {
            root._warned = true;
            Notifs.notify("Battery low", "Battery at " + percent + "%. Connect the charger.", "battery-low");
        }
    }

    function testBatteryAlert() {
        const level = clamp(Config.power.batteryWarning, 5, 50);
        Notifs.notify("Battery low (test)", "This is what the " + level + "% warning looks like.", "battery-low");
    }

    onPercentChanged: root.checkBattery()
    onPresentChanged: if (present) root.checkBattery()
    onPluggedChanged: {
        if (plugged) {
            root._warned = false;
            root._critical = false;
        } else {
            root.checkBattery();
        }
    }

    // ───────────── idle timers (hypridle) ─────────────
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")
    readonly property string idlePath: configHome + "/hypr/hypridle.conf"

    function idleContent() {
        const p = Config.power;
        const lines = [
            "# =====================================================================",
            "#  hypridle.conf — generated by Hexin Settings ▸ Power",
            "#",
            "#  Rewritten whenever an idle control moves while",
            '#  "Manage idle timers" is on. Turn that off to edit by hand.',
            "# =====================================================================",
            "",
            "general {",
            "    lock_cmd         = qs ipc -c hexin call shell lock",
            "    before_sleep_cmd = qs ipc -c hexin call shell lock",
            "    after_sleep_cmd  = hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'",
            "}",
            ""
        ];

        function listener(timeout, onTimeout, onResume) {
            lines.push("listener {");
            lines.push("    timeout    = " + Math.round(timeout));
            lines.push("    on-timeout = " + onTimeout);
            if (onResume)
                lines.push("    on-resume  = " + onResume);
            lines.push("}");
            lines.push("");
        }

        if (p.idleDim && p.dimAfter > 0)
            listener(p.dimAfter, "brightnessctl -s set 10%", "brightnessctl -r");
        if (p.idleLock && p.lockAfter > 0)
            listener(p.lockAfter, "qs ipc -c hexin call shell lock", null);
        if (p.idleScreenOff && p.screenOffAfter > 0)
            listener(p.screenOffAfter, "hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'", "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'");
        if (p.idleSuspend && p.suspendAfter > 0)
            listener(p.suspendAfter, "systemctl suspend", null);

        return lines.join("\n") + "\n";
    }

    function applyIdle() {
        if (!Config.power.manageIdle)
            return;
        // Dragging a slider fires many changes; debounce so the file is
        // written once when the drag settles.
        idleWrite.restart();
    }

    function writeIdle() {
        Quickshell.execDetached(["sh", "-c",
            'mkdir -p "$(dirname "$2")" && printf %s "$1" > "$2.hexin-tmp" && mv "$2.hexin-tmp" "$2"',
            "sh", idleContent(), idlePath]);
        idleRestart.restart();
    }

    Timer {
        id: idleWrite
        interval: 400
        onTriggered: root.writeIdle()
    }

    Timer {
        id: idleRestart
        interval: 350
        onTriggered: {
            if (!Hypr.active)
                return;
            Quickshell.execDetached(["sh", "-c",
                "pkill -x hypridle 2>/dev/null; setsid hypridle >/dev/null 2>&1 &"]);
        }
    }
}
