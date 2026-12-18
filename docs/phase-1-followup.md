# Phase 1 verification follow-up

The existing candidate and the public draft PR remain unchanged. The candidate is `FerrivexOS-0.1.0-alpha-amd64.iso`, SHA-256 `5aa2e68e00d57606f9fa9ee7a3b39ca084aa11ae20e3a7961d3dbb26e9e682f1`. All runs used an x86-64 cloud QEMU guest, never physical storage or firmware.

## Verified against the existing ISO

- **Legacy BIOS:** the live diagnostic completed and reported `FERRIVEX_SMOKE_OK`, including the baseline package checks and simulated APT consistency.
- **UEFI Secure Boot firmware:** an OVMF VM started the ISO, reached Linux, and reported the live diagnostic marker. The live firmware variable store had `SecureBootEnable=1` and populated PK, KEK and signature database records. This is a VM firmware test, not physical-hardware validation. The initial guest EFI-variable read could not confirm its own state because it tried to seek on efivarfs; the local source now uses a sequential read, tested with enabled/disabled byte fixtures. That source change is not in the existing ISO.
- **Calamares configuration:** the retained installer lists Btrfs as a choice, uses ext4 by default, and explicitly installs the original Kubuntu lower filesystem. Its presence and configuration are not proof of a successful installation.
- **Kernel check:** the pinned ISO includes Ubuntu's 7.3.0-9. The verified Ubuntu updates/security indexes offered 7.3.0-15 (package 7.3.0-15.15) on 18 December. The upgrade resolved in simulation, but the candidate still boots 7.3.0-9.

## Local installed-system profile

`./scripts/build-install-profile.sh` builds the GPLv3 Ferrivex configuration DEB without administrator rights. It includes an About launcher, keeps the upstream distribution identification unchanged, depends on Flatpak and Ubuntu's zRAM generator, and adds no Flatpak remote. zRAM swap is capped at half RAM or 4 GiB, whichever is smaller. The profile is a separate prototype, not bundled into the alpha ISO.

The package rebuilt identically locally. An APT transaction simulated against the candidate's package database resolved Flatpak `1.18.4-1`, systemd-zram-generator `1.2.1-2` and five dependencies, with no removals or unrelated upgrades. The Ubuntu packages came from signed archive indexes.

### Additional disposable-guest tests

The retry used the original, hash-verified prototype and the earlier standalone profile `0.1.0~alpha1`. It identified its dedicated writable virtual drive by serial, formatted that drive as Btrfs, mounted it, wrote and read a probe file, and unmounted it. The serial output reported `FX_BTRFS_GUEST_OK` after the guarded steps. The harness parser missed a preceding terminal control sequence; the retained log confirms the marker itself.

The first offline APT install failed with an internal pathname error before package changes. The retry authenticated the staged files, installed the eight packages via dpkg, and passed simulated APT consistency. Flatpak `1.18.4` ran with no configured remote. Ubuntu's zRAM generator activated `/dev/zram0` as 1.4 GiB swap with priority 100, and the guest reported `FX_PROFILE_GUEST_OK`.

These checks do not prove an installed operating system. The separate graphical VM reached the Kubuntu welcome screen using VirtIO graphics. Try mode then displayed a black screen with a pointer. No Calamares install to its virtual disk was attempted, and the virtual disk had no writes. The branded candidate and its newer install profile need their own tests.
