#!/usr/bin/env bash
# Produce a non-privileged DEB for a separately verified installed-system profile.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
(( EUID != 0 )) || { echo "Build as a regular user." >&2; exit 1; }
output=${1:-"$repo/dist"}
mkdir -p -- "$output"
output=$(cd -- "$output" && pwd)
name=ferrivex-base-config_0.1.0~alpha2_all.deb
[[ ! -e "$output/$name" ]] || { echo "Refusing to overwrite the package." >&2; exit 1; }
mkdir -p -- "$repo/.build/profile-work"
work=$(mktemp -d "$repo/.build/profile-work/profile.XXXXXXXX")
chmod 0755 -- "$work"
cp -R "$repo/packaging/ferrivex-base-config/." "$work/"
install -D -m 0644 "$repo/LICENSE" "$work/usr/share/doc/ferrivex-base-config/copyright"
install -D -m 0644 "$repo/branding/ferrivex.svg" "$work/usr/share/icons/hicolor/scalable/apps/ferrivex.svg"
install -D -m 0644 "$repo/branding/ferrivex-os-release" "$work/etc/os-release"
install -D -m 0644 "$repo/branding/wallpaper.svg" "$work/usr/share/wallpapers/Ferrivex.svg"
export SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-1792022400}
dpkg-deb --root-owner-group --build "$work" "$output/$name"
(cd "$output" && sha256sum -- "$name")
