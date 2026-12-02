pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// CPU / memory from /proc, disk from df.
Singleton {
    id: root

    property real cpu: 0          // 0..1
    property real memUsed: 0      // bytes
    property real memTotal: 0
    property real diskUsed: 0
    property real diskTotal: 0
    property int cpuTempC: 0
    property int gpuTempC: 0
    property int gpuLoad: -1
    property int fanRpm: -1
    property real powerWatts: 0
    readonly property real mem: memTotal > 0 ? memUsed / memTotal : 0
    readonly property real disk: diskTotal > 0 ? diskUsed / diskTotal : 0

    property real prevIdle: 0
    property real prevTotal: 0

    readonly property bool wanted: Config.bar.showStats || Panels.active === "control" ||
        Panels.active === "gamebar" || Panels.settingsOpen ||
        (Config.desktop.enabled && Config.desktop.showStats) ||
        (Actions.gameMode && Config.bar.showGameMode)

    function gb(bytes) {
        return (bytes / 1073741824).toFixed(1) + " GB";
    }

    function parseCpu(txt) {
        const m = txt.match(/^cpu\s+(.*)$/m);
        if (!m)
            return;
        const f = m[1].trim().split(/\s+/).map(Number);
        const idle = f[3] + (f[4] || 0);
        const total = f.reduce((a, b) => a + b, 0);
        if (prevTotal > 0 && total > prevTotal)
            cpu = Math.max(0, Math.min(1, 1 - (idle - prevIdle) / (total - prevTotal)));
        prevIdle = idle;
        prevTotal = total;
    }

    function parseMem(txt) {
        const t = txt.match(/MemTotal:\s+(\d+)/);
        const a = txt.match(/MemAvailable:\s+(\d+)/);
        if (!t || !a)
            return;
        memTotal = parseInt(t[1]) * 1024;
        memUsed = (parseInt(t[1]) - parseInt(a[1])) * 1024;
    }

    Timer {
        interval: 2000
        running: root.wanted
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            if (!telemetryProc.running)
                telemetryProc.running = true;
        }
    }

    Timer {
        interval: 30000
        running: root.wanted
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!dfProc.running) dfProc.running = true
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: root.parseCpu(text())
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: root.parseMem(text())
    }

    Process {
        id: dfProc
        command: ["df", "-P", "-B1", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length < 2)
                    return;
                const f = lines[1].trim().split(/\s+/);
                root.diskTotal = parseFloat(f[1]);
                root.diskUsed = parseFloat(f[2]);
            }
        }
    }

    // Read thermals, fan speed, GPU usage and battery power draw from sysfs
    // without requiring lm_sensors or external daemons.
    Process {
        id: telemetryProc
        command: [
            "sh", "-c",
            'cpu_t=0; gpu_t=0; gpu_l=-1; fan=-1; watts=0; ' +
            'for d in /sys/class/hwmon/hwmon*; do ' +
            '  [ -r "$d/name" ] || continue; n=$(cat "$d/name" 2>/dev/null); ' +
            '  case "$n" in ' +
            '    coretemp|k10temp|zenpower|cpu_thermal) ' +
            '      for f in "$d"/temp*_input; do ' +
            '        [ -r "$f" ] || continue; v=$(cat "$f" 2>/dev/null); ' +
            '        [ "${v:-0}" -gt 0 ] && { cpu_t=$((v / 1000)); break; }; ' +
            '      done ;; ' +
            '    amdgpu|radeon|nouveau) ' +
            '      [ -r "$d/temp1_input" ] && v=$(cat "$d/temp1_input" 2>/dev/null) && [ "${v:-0}" -gt 0 ] && gpu_t=$((v / 1000)); ;; ' +
            '    thinkpad) ' +
            '      for lbl in "$d"/temp*_label; do ' +
            '        [ -r "$lbl" ] || continue; inp="${lbl%_label}_input"; [ -r "$inp" ] || continue; ' +
            '        l=$(cat "$lbl" 2>/dev/null); v=$(cat "$inp" 2>/dev/null); ' +
            '        [ "${v:-0}" -gt 0 ] || continue; ' +
            '        [ "$l" = "CPU" ] && [ "$cpu_t" -eq 0 ] && cpu_t=$((v / 1000)); ' +
            '        [ "$l" = "GPU" ] && [ "$gpu_t" -eq 0 ] && gpu_t=$((v / 1000)); ' +
            '      done ;; ' +
            '  esac; ' +
            '  if [ "$fan" -lt 0 ]; then ' +
            '    for f in "$d"/fan*_input; do ' +
            '      [ -r "$f" ] || continue; v=$(cat "$f" 2>/dev/null); ' +
            '      [ "${v:-0}" -ge 0 ] 2>/dev/null && { fan=$v; break; }; ' +
            '    done; ' +
            '  fi; ' +
            'done; ' +
            'if [ "$cpu_t" -eq 0 ]; then ' +
            '  for z in /sys/class/thermal/thermal_zone*; do ' +
            '    [ -r "$z/temp" ] || continue; t=$(cat "$z/type" 2>/dev/null); ' +
            '    case "$t" in x86_pkg_temp|cpu*|acpitz) v=$(cat "$z/temp" 2>/dev/null); [ "${v:-0}" -gt 0 ] && { cpu_t=$((v / 1000)); break; };; esac; ' +
            '  done; ' +
            'fi; ' +
            'for g in /sys/class/drm/card*/device/gpu_busy_percent; do ' +
            '  [ -r "$g" ] && { gpu_l=$(cat "$g" 2>/dev/null || echo -1); break; }; ' +
            'done; ' +
            'for p in /sys/class/power_supply/BAT*/power_now; do ' +
            '  [ -r "$p" ] && { v=$(cat "$p" 2>/dev/null); [ "${v:-0}" -gt 0 ] && { watts="$v"; break; }; }; ' +
            'done; ' +
            'printf "%s|%s|%s|%s|%s\\n" "$cpu_t" "$gpu_t" "$gpu_l" "$fan" "$watts"'
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("|");
                if (parts.length < 5)
                    return;
                root.cpuTempC = parseInt(parts[0]) || 0;
                root.gpuTempC = parseInt(parts[1]) || 0;
                const gl = parseInt(parts[2]);
                root.gpuLoad = isNaN(gl) ? -1 : gl;
                const fn = parseInt(parts[3]);
                root.fanRpm = isNaN(fn) ? -1 : fn;
                const uw = parseFloat(parts[4]) || 0;
                root.powerWatts = uw > 0 ? Math.round(uw / 100000) / 10 : 0;
            }
        }
    }
}
