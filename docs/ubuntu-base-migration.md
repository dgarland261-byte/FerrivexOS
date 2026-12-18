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

### Assembly fix awaiting a full build

[Actions run 50255594341](https://github.com/dgarland261-byte/FerrivexOS/actions/runs/50255594341) passed the Ubuntu Base fetch and package preparation step, failed during root filesystem assembly and skipped packing and booting the probe. Ubuntu 26.10's `install` rejects `--remove-destination`. The fixed assembly step stages the Ferrivex identity file under `/etc` with mode `0644`, then renames it over `/etc/os-release` without writing through Ubuntu's symlink to `/usr/lib/os-release`.

On 18 December 2026, an isolated Ubuntu 26.10 AMD64 container running uutils coreutils `0.12.0` reproduced the old option error. The updated step installed the expected Ferrivex file on both the first run and a retry. The Ubuntu target's contents and metadata matched the original, and a missing input preserved the symlink and cleaned up the temporary file. This tested the identity step only. Full assembly under fakeroot and booting the resulting Ubuntu image still require validation.

The Ubuntu 26.10 release, updates and security `InRelease` signatures verified against Ubuntu's archive signing key (`F6ECB3762474EDA9D21B7022871920D1991BC93C`). The Cloud environment blocked a fresh HTTPS fetch from `cdimage.ubuntu.com` and disallowed the user/network namespace operation required by the assembler. On the next approved runner, recheck free space and rootless isolation, authenticate the pinned Base tarball, rerun assembly, and retain the build logs, checksums and ordinary UEFI guest evidence.

### Static checks

After the assembly fix reached draft PR #3, the static-check job failed. A local run reproduced ShellCheck `SC1091` for three scripts whose configuration paths are relative to the scripts. CI now searches each script's directory as well as the working directory. Bash syntax checks, ShellCheck and the Python tests passed locally with the updated command. The build and boot probe require a separate approved run.

### Downloadable VM test image

[Actions run 50273605002](https://github.com/dgarland261-byte/FerrivexOS/actions/runs/50273605002) assembled the Ubuntu 26.10 live filesystem, checked the ISO SHA-256 and booted the unsigned image to the live guest marker under ordinary UEFI. That run retained the evidence only.

For an approved run that retains the ISO, push to `ferrivex/ubuntu-base-probe` with the exact commit message `Build and retain the approved Ubuntu 26.10 test ISO`. After the UEFI test passes, the workflow saves `FerrivexOS-Ubuntu-26.10-boot-probe-amd64.iso` as a GitHub Actions artifact for three days. Download its `.iso.sha256` from the `ubuntu-base-boot-evidence` artifact and verify the image with `sha256sum --check --strict FerrivexOS-Ubuntu-26.10-boot-probe-amd64.iso.sha256` before testing in a disposable VM. The existing evidence-only trigger also remains available.

This ISO is intended for UEFI live testing. The Ubuntu Calamares configuration, installed reboot and Secure Boot require separate validation before an installable alpha release.
