#!/bin/sh
# Invoked inside Calamares's target chroot, only after installer confirmation.
set -eu
[ "$(id -u)" -eq 0 ]
[ -r /cdrom/FERRIVEX/profile/SHA256SUMS ]
cd /cdrom/FERRIVEX/profile
sha256sum --strict -c SHA256SUMS
dpkg --unpack ./*.deb
dpkg --configure xdg-dbus-proxy libmalcontent-common libmalcontent-0-0 libcomposefs1 libostree-1-1 flatpak systemd-zram-generator ferrivex-base-config
apt-get -s check
grep -Fx 'ID=ferrivex' /etc/os-release
