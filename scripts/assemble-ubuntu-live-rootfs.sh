#!/usr/bin/env bash
# Offline, disposable Ubuntu Base assembly. No host APT or device access.
set -euo pipefail
[[ $# == 4 ]] || { echo "Usage: $0 BASE_TARBALL VERIFIED_APT_PLAN TOOL_DEBS NEW_BUILD_DIRECTORY" >&2; exit 2; }
(( EUID != 0 )) || exit 2
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../config/ubuntu-base.env
source "$repo/config/ubuntu-base.env"
base=$(realpath -- "$1"); plan=$(realpath -- "$2"); debs=$(realpath -- "$3")
printf '%s  %s\n' "$UBUNTU_BASE_SHA256" "$base" | sha256sum --strict -c
keyring=$(realpath -- "${UBUNTU_KEYRING:?Set the trusted Ubuntu archive keyring}")
mkdir -- "$4"; build=$(realpath -- "$4")
mkdir "$build/root" "$build/tools" "$build/payload"
root="$build/root"
for name in fakeroot libfakeroot squashfs-tools; do
  matches=("$debs"/"${name}_"*.deb)
  [[ ${#matches[@]} == 1 && -f "${matches[0]}" ]]
  dpkg-deb -x "${matches[0]}" "$build/tools"
done
# Bootstrap the known signed base, then replay archive metadata under fakeroot.
tar -xzf "$base" --no-same-owner --same-permissions -C "$root"
install -d "$root/mnt/fx" "$root/tmp" "$root/proc" "$root/dev"
# Clear network and parent IPC/PID namespace so package scripts cannot signal host services.
unshare -Ur -n -- bwrap --die-with-parent --unshare-pid --unshare-ipc --new-session \
  --bind "$root" / --proc /proc --dev /dev --tmpfs /tmp \
  --ro-bind "$build/tools" /mnt/fx/tools \
  --ro-bind "$base" /mnt/fx/ubuntu-base.tar.gz \
  --ro-bind "$plan/lists" /mnt/fx/lists --tmpfs /mnt/fx/lists/auxfiles \
  --ro-bind "$plan/cache/archives" /mnt/fx/archives --tmpfs /mnt/fx/archives/partial \
  --ro-bind "$keyring" /mnt/fx/ubuntu-archive-keyring.gpg \
  --ro-bind "$repo/config/ubuntu-base-packages.txt" /mnt/fx/packages.txt \
  --ro-bind "$repo/scripts/ubuntu-guest-apt.sh" /mnt/fx/guest-apt.sh \
  --ro-bind "$repo/scripts/configure-ubuntu-live-guest.sh" /mnt/fx/configure.sh \
  --ro-bind "$repo/scripts/ferrivex-smoke.service" /mnt/fx/ferrivex-smoke.service \
  --ro-bind "$repo/scripts/live-smoke.sh" /mnt/fx/live-smoke.sh \
  --ro-bind "$repo/branding/ferrivex-os-release" /mnt/fx/ferrivex-os-release \
  --bind "$build/payload" /mnt/fx/out --chdir / --clearenv \
  --setenv PATH /usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  --setenv HOME /root --setenv FAKEROOTDONTTRYCHOWN 1 --setenv LC_ALL C \
  /mnt/fx/tools/usr/bin/fakeroot-sysv \
  -l /mnt/fx/tools/usr/lib/x86_64-linux-gnu/libfakeroot/libfakeroot-sysv.so \
  -f /mnt/fx/tools/usr/bin/faked-sysv -- /bin/bash /mnt/fx/configure.sh
(cd "$build/payload" && sha256sum vmlinuz initrd filesystem.squashfs > SHA256SUMS)
