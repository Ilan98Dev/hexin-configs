#!/usr/bin/env bash
# Run install.sh against a throwaway HOME with every system command stubbed.
# Usage: tests/install-smoke.sh
set -uo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d /tmp/opencode/hexin-smoke.XXXXXX)"
STUB="$WORK/bin"
FAKE="$WORK/home"
LOG="$WORK/commands.log"
PASS=0
FAIL=0

ok()   { PASS=$((PASS + 1)); printf '  ok   %s\n' "$*"; }
bad()  { FAIL=$((FAIL + 1)); printf '  FAIL %s\n' "$*"; }
check(){ if eval "$2"; then ok "$1"; else bad "$1"; fi; }

mkdir -p "$STUB" "$FAKE"

for name in sudo pacman systemctl hyprctl qs modprobe pkill usermod yay; do
  case "$name" in
    sudo) body='#!/bin/sh\nexec "$@"' ;;
    *)    body='#!/bin/sh\necho "'"$name"' $*" >> "$SMOKE_LOG"\nexit 0' ;;
  esac
  printf '%b\n' "$body" >"$STUB/$name"
  chmod +x "$STUB/$name"
done

run_install() {
  env -i HOME="$FAKE" PATH="$STUB:/usr/bin:/bin" SMOKE_LOG="$LOG" TERM=dumb \
    ${1:+HYPRLAND_INSTANCE_SIGNATURE=fake} bash "$REPO/install.sh" >"$WORK/out.log" 2>&1
  echo $? >"$WORK/rc"
}

echo "== fresh install"
run_install
check "installer exits 0" '[ "$(cat "$WORK/rc")" = 0 ]'
check "quickshell tree copied" '[ -f "$FAKE/.config/quickshell/hexin/shell.qml" ]'
check "quickshell tree matches repo" 'diff -r "$REPO/dotfiles/config/quickshell/hexin" "$FAKE/.config/quickshell/hexin" >/dev/null'
check "hyprland.lua installed" '[ -f "$FAKE/.config/hypr/hyprland.lua" ]'
check "hypr lua tree matches repo" 'diff -r "$REPO/dotfiles/config/hypr/hexin" "$FAKE/.config/hypr/hexin" >/dev/null'
check "settings.json installed" '[ -f "$FAKE/.config/hexin/settings.json" ]'
check "shipped preset is Hexin" 'grep -q "\"preset\": \"Hexin\"" "$FAKE/.config/hexin/settings.json"'
check "shipped welcomeSeen is false" 'grep -q "\"welcomeSeen\": false" "$FAKE/.config/hexin/settings.json"'
check "matugen templates installed" '[ -d "$FAKE/.config/matugen" ]'
check "helper scripts executable" '[ -x "$FAKE/.local/bin/hexin-theme-sync" ] && [ -x "$FAKE/.local/bin/hexin-matugen-apply" ] && [ -x "$FAKE/.local/bin/hexin-snapshot" ] && [ -x "$FAKE/.local/bin/hexin-diagnostics" ]'
check "kitty include written" 'grep -q "include hexin-theme.conf" "$FAKE/.config/kitty/kitty.conf"'
check "xdg-utils requested" 'grep -q "xdg-utils" "$LOG"'
check "ydotool requested" 'grep -q "ydotool" "$LOG"'
check "vesktop not installed" '! grep -q "vesktop" "$LOG"'
check "full update used by default" 'grep -q "pacman -Syu" "$LOG"'
check "ydotoold user service enabled" 'grep -q "systemctl --user enable --now ydotool.service" "$LOG"'
check "zen-browser-bin requested" 'grep -q "yay -S --needed --noconfirm.*zen-browser-bin" "$LOG"'
check "spotlight shipped" '[ -f "$FAKE/.config/quickshell/hexin/modules/panels/Spotlight.qml" ]'
check "system page shipped" '[ -f "$FAKE/.config/quickshell/hexin/modules/settings/SystemPage.qml" ]'
check "power page shipped" '[ -f "$FAKE/.config/quickshell/hexin/modules/settings/PowerPage.qml" ]'
check "desktop widgets shipped" '[ -f "$FAKE/.config/quickshell/hexin/modules/desktop/DesktopWidgets.qml" ]'
check "system service shipped" '[ -f "$FAKE/.config/quickshell/hexin/services/System.qml" ]'
check "shipped settings include system + power + desktop" 'grep -q "\"updateIntervalHours\"" "$FAKE/.config/hexin/settings.json" && grep -q "\"batteryWarning\"" "$FAKE/.config/hexin/settings.json" && grep -q "\"showStats\"" "$FAKE/.config/hexin/settings.json"'
check "bar ships the update pill" 'grep -q "\"showUpdates\"" "$FAKE/.config/hexin/settings.json" && grep -q "id: \"updates\"" "$FAKE/.config/quickshell/hexin/config/BarItems.qml"'
check "bar ships styles and game mode pill" 'grep -q "\"style\": \"solid\"" "$FAKE/.config/hexin/settings.json" && grep -q "\"showGameMode\"" "$FAKE/.config/hexin/settings.json" && grep -q "id: \"gameMode\"" "$FAKE/.config/quickshell/hexin/config/BarItems.qml"'
check "gamebar telemetry overlay shipped" '[ -f "$FAKE/.config/quickshell/hexin/modules/panels/GameBar.qml" ] && grep -q "cpuTempC" "$FAKE/.config/quickshell/hexin/services/SysStats.qml" && grep -q "gamebar" "$FAKE/.config/quickshell/hexin/modules/panels/PanelHost.qml"'
check "launcher visual styles shipped" 'grep -q "\"launcherStyle\": \"list\"" "$FAKE/.config/hexin/settings.json" && grep -q "GridView" "$FAKE/.config/quickshell/hexin/modules/panels/Launcher.qml" && grep -q "Launcher style" "$FAKE/.config/quickshell/hexin/modules/settings/AppsPage.qml"'
check "monitors lua supports SETTINGS.monitors" 'grep -q "SETTINGS.monitors" "$FAKE/.config/hypr/hexin/20-monitors.lua" && grep -q "\"manageMonitors\"" "$FAKE/.config/hexin/settings.json"'
check "display mode picker shipped" '[ -f "$FAKE/.config/quickshell/hexin/components/Select.qml" ] && grep -q "Select {" "$FAKE/.config/quickshell/hexin/modules/settings/DisplaysPage.qml" && grep -q "availableModes" "$FAKE/.config/quickshell/hexin/services/Hypr.qml"'
check "display rotation and mirror controls shipped" 'grep -q "setMonitorTransform" "$FAKE/.config/quickshell/hexin/services/Hypr.qml" && grep -q "setMonitorMirror" "$FAKE/.config/quickshell/hexin/services/Hypr.qml" && grep -q "applyDisplayLayout(\"mirror\")" "$FAKE/.config/quickshell/hexin/modules/settings/DisplaysPage.qml"'
check "desktop widgets use fractional scale" 'grep -q "readonly property real scale" "$FAKE/.config/quickshell/hexin/modules/desktop/DesktopWidgets.qml"'
check "ryoku-style wallpaper picker shipped" 'grep -q "pickerLayout" "$FAKE/.config/hexin/settings.json" && grep -q "pickerSort" "$FAKE/.config/hexin/settings.json" && grep -q "handleNavKey" "$FAKE/.config/quickshell/hexin/modules/panels/WallpaperPicker.qml"'
check "settings json is valid json" 'python3 -m json.tool "$FAKE/.config/hexin/settings.json" >/dev/null'
check "settings power configured" 'grep -q "\"power\":" "$FAKE/.config/hexin/settings.json" && grep -q "\"gameBoost\"" "$FAKE/.config/hexin/settings.json"'
check "settings desktop configured" 'grep -q "\"desktop\":" "$FAKE/.config/hexin/settings.json"'
check "settings system configured" 'grep -q "\"system\":" "$FAKE/.config/hexin/settings.json"'
check "zero hyprunity references in deliverables" '! grep -riq "hyprunity" "$FAKE/.config/quickshell/hexin" "$FAKE/.config/hypr" "$FAKE/.config/hexin" "$FAKE/.local/bin"'

echo "== reinstall over user files"
mkdir -p "$FAKE/.config/quickshell/hexin/modules/panels"
echo "// user edit" >"$FAKE/.config/quickshell/hexin/modules/panels/Spotlight.qml"
echo "old conf" >"$FAKE/.config/hypr/hyprland.conf"
BEFORE=$(ls -d "$FAKE"/.local/state/hexin/install-backup-* 2>/dev/null | wc -l)
run_install
check "reinstall exits 0" '[ "$(cat "$WORK/rc")" = 0 ]'
check "a new backup folder appeared" '[ "$(ls -d "$FAKE"/.local/state/hexin/install-backup-* 2>/dev/null | wc -l)" -gt "$BEFORE" ]'
check "edited Spotlight was backed up" 'grep -rq "// user edit" "$FAKE"/.local/state/hexin/install-backup-*/'
check "hyprland.conf moved aside" '[ ! -f "$FAKE/.config/hypr/hyprland.conf" ]'
check "hyprland.conf is in the backup" 'grep -rq "old conf" "$FAKE"/.local/state/hexin/install-backup-*/'
check "Spotlight restored from repo" 'diff -q "$REPO/dotfiles/config/quickshell/hexin/modules/panels/Spotlight.qml" "$FAKE/.config/quickshell/hexin/modules/panels/Spotlight.qml" >/dev/null'

echo "== inside a Hyprland session"
: >"$LOG"
run_install inside
check "session install exits 0" '[ "$(cat "$WORK/rc")" = 0 ]'
check "hyprctl reload called" 'grep -q "hyprctl reload" "$LOG"'
check "shell reload requested" 'grep -q "qs ipc -c hexin call shell reload" "$LOG"'
check "agent daemon restarted" 'grep -q "pkill -f \^python3 .*hexinagentd" "$LOG"'

echo "== interactive: decline update, backups and AUR"
: >"$LOG"
BEFORE=$(ls -d "$FAKE"/.local/state/hexin/install-backup-* 2>/dev/null | wc -l)
printf 'n\nn\nn\n' | script -qec "env -i HOME='$FAKE' PATH='$STUB:/usr/bin:/bin' SMOKE_LOG='$LOG' TERM=dumb bash '$REPO/install.sh'" /dev/null >"$WORK/tty.log" 2>&1
echo $? >"$WORK/rc"
check "interactive install exits 0" '[ "$(cat "$WORK/rc")" = 0 ]'
check "declined update runs pacman -S" 'grep -q "pacman -S --needed" "$LOG" && ! grep -q "pacman -Syu" "$LOG"'
check "declined backups create no folder" '[ "$(ls -d "$FAKE"/.local/state/hexin/install-backup-* 2>/dev/null | wc -l)" -eq "$BEFORE" ]'
check "declined AUR skips the AUR helper" '! grep -q "yay -S" "$LOG"'
check "official packages still installed" 'grep -q "pacman -S --needed.*hyprland" "$LOG"'
check "config still installed without backups" '[ -f "$FAKE/.config/quickshell/hexin/shell.qml" ]'

echo
echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ] || { echo "log: $WORK"; exit 1; }
rm -rf "$WORK"
