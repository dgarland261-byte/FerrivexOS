#!/usr/bin/env bash
# Only invoked inside assemble-ubuntu-live-rootfs.sh's disposable root.
set -euo pipefail
[[ -r /mnt/fx/ubuntu-base.tar.gz && -d /mnt/fx/out && -r /mnt/fx/packages.txt ]]
[[ $(readlink /proc/self/ns/net) != "net:[4026531840]" ]]
tar --numeric-owner --same-owner --same-permissions --exclude=dev --exclude=proc --exclude=sys --exclude=tmp -xzf /mnt/fx/ubuntu-base.tar.gz -C /
printf '#!/bin/sh\nexit 101\n' >/usr/sbin/policy-rc.d
chmod 0755 /usr/sbin/policy-rc.d
printf 'ferrivex\n' > /etc/hostname
printf '127.0.0.1 localhost\n127.0.1.1 ferrivex\n' > /etc/hosts
bash /mnt/fx/guest-apt.sh install
mapfile -t packages < <(grep -Ev '^[[:space:]]*(#|$)' /mnt/fx/packages.txt)
[[ -z "$(dpkg --audit)" ]]
install -Dm0755 /mnt/fx/live-smoke.sh /usr/lib/ferrivex/live-smoke.sh
install -Dm0644 /mnt/fx/ferrivex-smoke.service /usr/lib/systemd/system/ferrivex-smoke.service
install -d /usr/lib/systemd/system/multi-user.target.wants /usr/share/ferrivex
ln -s ../ferrivex-smoke.service /usr/lib/systemd/system/multi-user.target.wants/ferrivex-smoke.service
# Replace Ubuntu's /etc/os-release symlink without writing through it.
(
  os_release_tmp=$(mktemp /etc/.ferrivex-os-release.XXXXXX)
  trap 'rm -f -- "$os_release_tmp"' EXIT
  install -m0644 -- /mnt/fx/ferrivex-os-release "$os_release_tmp"
  mv -fT -- "$os_release_tmp" /etc/os-release
  trap - EXIT
)
printf '%s\n' 0.1.0-alpha >/usr/share/ferrivex/version
printf '%s\n' "${packages[@]}" >/usr/share/ferrivex/base-packages.txt
# Session name must match the installed Plasma Wayland desktop file.
test -f /usr/share/wayland-sessions/plasma.desktop
install -d /etc/sddm.conf.d
cat >/etc/sddm.conf.d/95-ferrivex-live.conf <<'CONF'
[Autologin]
User=ubuntu
Session=plasma.desktop
CONF
# The original Ubuntu Base has a mixed root/shadow ownership policy.
# Do not publish an image if fakeroot metadata has silently vanished.
[[ $(stat -c '%a %u %g' /etc/shadow) == '640 0 42' ]]
mapfile -t kernels < <(find /boot -maxdepth 1 -type f -name 'vmlinuz-*' | sort -V)
[[ ${#kernels[@]} == 1 ]]
version=${kernels[0]#/boot/vmlinuz-}
test -s "/boot/initrd.img-$version"
lsinitramfs "/boot/initrd.img-$version" > /mnt/fx/out/initrd-files.txt
grep -Fxq 'scripts/casper' /mnt/fx/out/initrd-files.txt
cp "${kernels[0]}" /mnt/fx/out/vmlinuz
cp "/boot/initrd.img-$version" /mnt/fx/out/initrd
dpkg-query -S "${kernels[0]}" > /mnt/fx/out/kernel-package.txt
printf '#!/bin/sh\nexit 0\n' > /usr/sbin/policy-rc.d
/mnt/fx/tools/usr/bin/mksquashfs / /mnt/fx/out/filesystem.squashfs \
  -noappend -comp gzip -processors 2 -wildcards -e 'mnt/fx' 'tmp/*' 'proc/*' 'dev/*' 'sys/*' \
  'var/cache/apt/archives/*' 'var/lib/apt/lists/*'
