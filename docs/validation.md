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
