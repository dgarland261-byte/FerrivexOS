#!/bin/sh
# Read-only smoke test for an installed Ferrivex image in a disposable VM.
set -eu
export LC_ALL=C
fail() { printf 'Installed smoke check failed: %s\n' "$*" >&2; exit 1; }
grep -Fxq 'ID=ferrivex' /etc/os-release || fail "OS identity is not Ferrivex"
grep -Fxq 'VERSION="0.1.0-alpha"' /etc/os-release || fail "unexpected Ferrivex version"
[ "$(dpkg --print-architecture)" = amd64 ] || fail "expected amd64 guest"
[ "$(findmnt -n -o FSTYPE /)" = btrfs ] || fail "installed root is not Btrfs"
for package in ferrivex-base-config flatpak systemd-zram-generator; do
    [ "$(dpkg-query -W -f='${db:Status-Status}' "$package")" = installed ] ||
        fail "package is not installed: $package"
done
flatpak --version
swapon --noheadings --raw --output NAME,PRIO |
    awk '$1 ~ /^\/dev\/zram[0-9]+$/ && $2 >= 100 { found=1 } END { exit !found }' ||
    fail "no active zRAM swap at priority 100 or higher"
apt-get --simulate check || fail "APT found inconsistent packages"
printf 'FERRIVEX_INSTALLED_SMOKE_OK kernel=%s\n' "$(uname -r)"
