# Alpha validation

Use isolated x86-64 QEMU guests only, with no disks attached for live tests. Secure Boot is a distinct check from standard UEFI. A passing serial marker is evidence of live guest startup, expected package presence and simulated APT consistency; it is not evidence of a working graphical session, network mirror access or an installation.

Manual release gates: verify the normal live menu reaches the desktop, check Wayland and audio, launch Calamares, and test an installation to a disposable virtual disk (including Btrfs if selected). Confirm package sources, Flatpak and zRAM status, and verify Secure Boot is enabled inside any Secure Boot test guest. Do not assume unchanged signed EFI executables prove end-to-end compatibility.

The default workflow publishes only short-lived build evidence after authorised execution; ISO upload is opt-in and is not a release. GitHub release assets are individually capped at 2 GiB, so never assume an unsplit image can be hosted there.

## First cloud candidate (18 December 2026)

- Build and output integrity: passed. Official Kubuntu signature and pinned ISO hash passed; the candidate is 5,141,757,952 bytes. The output SHA-256 is `5aa2e68e00d57606f9fa9ee7a3b39ca084aa11ae20e3a7961d3dbb26e9e682f1`.
- Ubuntu `stonking`, `stonking-updates` and `stonking-security` signed repository metadata verified outside the guest. The offline VM fetched package indexes from its virtual CD, not from the Internet.
- The boot catalog declares bootable BIOS and UEFI entries. The original compressed install payload, kernel, initrd, EFI files and embedded EFI boot image all match their upstream bytes.
- Standard UEFI: booted into the live guest. The guest reported `FERRIVEX_SMOKE_OK` after checking the overlay, AMD64, baseline packages and simulated APT consistency. The original host parser missed systemd's console prefix and doubled carriage return; the marker was independently verified in the retained log and the parser has a regression test.
- Legacy BIOS and Secure Boot trial: both entered Linux live startup but did not reach the success marker in the first, shorter runs. The Secure Boot state was not independently verified in the guest.
- Full Plasma desktop, Calamares launch and installation, in-guest online package updates, installed Btrfs, Flatpak and zRAM remain unverified. The guest had no network or writable target disk attached. No physical hardware was tested.
- Seven automated unit checks, ShellCheck, script syntax, workflow YAML and a basic tracked-source credential scan passed. The workflow itself has not run on GitHub. Bit-identical rebuilds are not established.

## Branded candidates and cloud recovery (18 December 2026)

- First branded ISO SHA-256: `5629c1c46abcb57dd905383c4ddb3050ae4b0e70fb41e51f4b27ee94266c19af`. The initial cloud tests verified plain UEFI, enrolled OVMF Secure Boot (enabled in the guest) and legacy BIOS using the serial live smoke marker. The normal GUI test reached a black screen with a pointer but did not present a usable desktop.
- Graphical retest ISO SHA-256: `9e7a0635b7cee1b04c13942c1f062d2697c40d2129cd19e8b8ea97c11dc11015`. This separate build used the upstream Plasma D-Bus launcher and Ferrivex live hostname. The signed boot payloads and ISO checksum passed inspection. A normal, diskless VirtIO/UEFI guest reached the live boot console. The cloud workspace reset before the graphical test completed. Do not transfer the first ISO's runtime passes to this digest.
- The cloud images and volatile logs are no longer available. Restored the public draft branch and private branding checkpoint, then reapplied the graphical launcher, hostname, serial selection and read-only installed smoke script. Twelve source tests passed after restoration. An ISO rebuild and complete graphical and installed-system tests remain necessary. No ISO was published and no laptop was modified.

## GitHub graphical evidence (18 December 2026)

- GitHub Actions run 50233868684, commit 55cc3fa7e11529f7d0a942993d8c211c04d417ae, built ISO SHA-256 `da9c8a2ca17f763ef1920b12567d52ff5959e698e339f7e7b702e8e9430f8b0c`. ISO checksum and all seven unchanged upstream payload checks passed. Only evidence was uploaded.
- The diskless, offline UEFI VirtIO guest showed Plasma with its panel, wallpaper and KDE Welcome Center branded for Ferrivex at 480 seconds. At 600, 720, 900 and 1080 seconds it showed the Ferrivex welcome dialog over a black background, with no panel visible. Desktop startup was observed, but sustained interactive use, Calamares and installation remain unverified. The test offered no input to dismiss the dialog. Root cause was not established.
