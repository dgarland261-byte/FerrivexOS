#!/usr/bin/env bash
# Copy the independently authenticated Ubuntu package cache, then add our own profile.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
[[ $# == 2 ]] || { echo "Usage: $0 <verified Ubuntu package dir> <new profile dir>" >&2; exit 2; }
source=$(cd -- "$1" && pwd)
output=$2
[[ ! -e "$output" ]] || { echo "Refusing to overwrite profile directory." >&2; exit 1; }
files=(
 flatpak_1.18.4-1_amd64.deb
 libcomposefs1_1.0.8-3build1_amd64.deb
 libmalcontent-0-0_0.14.0-0ubuntu3_amd64.deb
 libmalcontent-common_0.14.0-0ubuntu3_all.deb
 libostree-1-1_2026.1-1_amd64.deb
 systemd-zram-generator_1.2.1-2_amd64.deb
 xdg-dbus-proxy_0.1.9-1_amd64.deb
)
# This manifest is fixed from the signed Ubuntu archive acquisition.
(cd "$source" && sha256sum --strict -c "$repo/config/ubuntu-profile.sha256")
mkdir -p -- "$output"
for name in "${files[@]}"; do install -m 0644 -- "$source/$name" "$output/$name"; done
"$repo/scripts/build-install-profile.sh" "$output"
install -m0755 "$repo/scripts/install-identity-profile.sh" "$output/install.sh"
(cd "$output" && sha256sum -- ./*.deb ./install.sh > SHA256SUMS && sha256sum --strict -c SHA256SUMS)
