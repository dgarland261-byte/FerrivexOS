#!/usr/bin/env bash
set -euo pipefail
[[ $# == 3 ]] || exit 2
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo"
input=$1
overlay=$2
work=$3
for tool in unsquashfs xorriso; do command -v "$tool" >/dev/null; done
extent=$(xorriso -indev "$input" -find /casper/filesystem.squashfs -exec report_lba -- 2>/dev/null)
# The pinned source has a contiguous multi-extent SquashFS.
offset=$(python3 -c '
import re,sys
rows=re.findall(r"File data lba:\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)", sys.stdin.read())
assert rows and all(int(row[0]) == i for i,row in enumerate(rows))
assert all(int(rows[i-1][1])+int(rows[i-1][2]) == int(rows[i][1]) for i in range(1,len(rows)))
print(int(rows[0][1])*2048)
' <<< "$extent")
unsquashfs -processors 1 -o "$offset" -cat "$input" etc/calamares/settings.conf > "$work/original-settings.conf"
unsquashfs -processors 1 -o "$offset" -cat "$input" etc/calamares/modules/partition.conf > "$work/original-partition.conf"
python3 scripts/prepare-identity.py "$work/original-settings.conf" "$work/original-partition.conf" "$overlay/etc/calamares"
for name in branding.desc show.qml welcome.svg; do
    install -D -m 0644 "branding/calamares/$name" "$overlay/etc/calamares/branding/ferrivex/$name"
done
install -D -m 0644 branding/ferrivex.svg "$overlay/etc/calamares/branding/ferrivex/ferrivex.svg"
install -D -m 0644 branding/ferrivex-os-release "$overlay/etc/os-release"
install -D -m 0644 branding/wallpaper.svg "$overlay/usr/share/wallpapers/Ferrivex.svg"
install -D -m 0755 packaging/ferrivex-base-config/usr/libexec/ferrivex-wallpaper "$overlay/usr/libexec/ferrivex-wallpaper"
install -D -m 0644 packaging/ferrivex-base-config/etc/xdg/autostart/ferrivex-wallpaper.desktop "$overlay/etc/xdg/autostart/ferrivex-wallpaper.desktop"
cat > "$overlay/etc/calamares/modules/shellprocess_ferrivex_profile.conf" <<'CONF'
---
dontChroot: false
timeout: 900
script:
  - "/bin/sh /cdrom/FERRIVEX/profile/install.sh"
CONF
# Casper selects this vendor desktop session entry. Redirect its program to
# Ferrivex's normal Plasma session instead of displaying the Kubuntu prompt.
mkdir -p "$overlay/usr/libexec" "$overlay/usr/share/applications" "$overlay/usr/share/wayland-sessions"
cat > "$overlay/usr/libexec/start-kubuntu-live-env" <<'LIVE'
#!/bin/sh
# Match the environment and D-Bus bootstrap of the upstream Plasma session.
export XDG_SESSION_CLASS=user
export XDG_SESSION_DESKTOP=KDE
export DESKTOP_SESSION=plasma
export QT_QPA_PLATFORMTHEME=kde
exec /usr/lib/x86_64-linux-gnu/libexec/plasma-dbus-run-session-if-needed /usr/bin/startplasma-wayland
LIVE
chmod 0755 "$overlay/usr/libexec/start-kubuntu-live-env"
cat > "$overlay/usr/share/wayland-sessions/kubuntu-live-environment.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Ferrivex OS Live Environment
Comment=Start the Ferrivex Plasma live desktop
Exec=/usr/libexec/start-kubuntu-live-env
TryExec=/usr/bin/startplasma-wayland
DesktopNames=KDE
DESKTOP
cat > "$overlay/usr/share/applications/kubuntu-calamares.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Install Ferrivex OS
Comment=Install Ferrivex OS using Calamares
Exec=sudo /usr/bin/calamares-launch-normal
Icon=ferrivex
Terminal=false
StartupNotify=true
Categories=Qt;System;
DESKTOP
cat > "$overlay/usr/share/applications/calamares-launch-oem.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=OEM installer
NoDisplay=true
Exec=/usr/bin/false
DESKTOP

cat > "$overlay/usr/libexec/ferrivex-live-welcome" <<'WELCOME'
#!/bin/sh
set -eu
[ "$(id -u)" -ne 0 ] || exit 0
state="${XDG_STATE_HOME:-"$HOME/.local/state"}/ferrivex"
[ ! -e "$state/live-welcome-shown" ] || exit 0
mkdir -p -- "$state"
touch -- "$state/live-welcome-shown"
exec /usr/bin/kdialog --title 'Welcome to Ferrivex OS' --msgbox \
    'Built for performance. Designed for the future. Try the live desktop without changing your disks, or open Install Ferrivex OS from the application menu.'
WELCOME
chmod 0755 "$overlay/usr/libexec/ferrivex-live-welcome"
cat > "$overlay/etc/xdg/autostart/ferrivex-live-welcome.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Welcome to Ferrivex OS
Exec=/usr/libexec/ferrivex-live-welcome
Icon=ferrivex
OnlyShowIn=KDE;
Terminal=false
DESKTOP
