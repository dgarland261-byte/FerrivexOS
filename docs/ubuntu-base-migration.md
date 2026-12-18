# Migration to Ubuntu Base 26.10

The target is official [Ubuntu Base 26.10 AMD64](https://cdimage.ubuntu.com/ubuntu-base/releases/stonking/release/) with Ferrivex identity, KDE Plasma Wayland and native Qt apps. Use only signed Ubuntu archive inputs, not a Kubuntu ISO, a Kubuntu desktop metapackage, or the stock Ubuntu GNOME desktop.

## Implemented

- Pinned and verified the Ubuntu Base release manifest, CD-image signing fingerprint and AMD64 archive SHA-256.
- Added a rootless fetcher and a package plan for Plasma, Calamares, Ubuntu's kernel and boot packages, PipeWire, Mesa, Flatpak and zRAM. The planner uses local workspace metadata/state and an APT simulation; it does not install or run packages.
- Isolated APT resolved 927 install or upgrade entries from the signed Ubuntu 26.10, updates and security repositories: Plasma/KWin 6.7.5, Calamares 3.3.14 and signed Ubuntu generic kernel package 7.3.0-15.15. No Kubuntu flavour dependencies or GNOME shell appeared in the plan. No packages were installed.
- The old Kubuntu image builder now requires an explicit legacy switch. Existing verification records and any running legacy tests describe only their original digests and do not count towards this migration.

## Required before an ISO can be released

1. Assemble the authenticated Ubuntu root filesystem and resolved packages in a disposable Linux build guest. Record package versions, origins and source obligations. Do not run privileged build steps on the host.
2. Assemble live media using Ubuntu's supported signed kernel and compatible initramfs, shim and GRUB. Keep live-only services and configuration out of the installed payload. Check the build and checksum independently.
3. Integrate a Ferrivex-owned Calamares configuration. Keep Btrfs as the proposed root default and test partitioning, bootloader installation and an installed reboot on an empty disposable virtual disk. Do not reuse unverified Kubuntu installer settings as defaults.
4. Re-run BIOS, UEFI, Secure Boot, desktop stability, installer, installed system, hardware and licensing checks against the new image. Prior graphical screenshots are not proof for this base.

The pinned archive is a small root filesystem, not a bootable Ferrivex image. No new ISO or hardware compatibility is implied by the package plan.

## Development UEFI media check

`scripts/pack-ubuntu-uefi-probe.sh` packages a prepared kernel, Casper initramfs and SquashFS into an **unsigned UEFI-only development ISO**. The synthetic layout fixture passed ISO checksum and El Torito checks, and a diskless OVMF guest reached the GRUB marker. This validates the media packing path, not booting the Ubuntu system. The fixture deliberately contains no real OS; do not distribute it. Production Secure Boot, Legacy BIOS, desktop and installation need separate validation.
