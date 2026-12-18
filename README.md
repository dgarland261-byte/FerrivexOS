# Ferrivex OS

**Built for performance. Designed for the future.**

An independent, open-source Ubuntu-based Linux distribution targeting an efficient KDE Plasma desktop, gaming and native applications. Ferrivex has its own identity and uses Kubuntu as its initial build foundation. This repository builds a disposable-VM preview for x86-64, not a daily driver or an installer for the owner's Windows computer.

## 0.1.0-alpha

The source is [Kubuntu 26.10](https://kubuntu.org/news/kubuntu-26-10-release-notes/) (Stonking Stingray). Ferrivex adds its own live presentation, a GRUB entry for VM checks and a staged installation profile, while retaining Ubuntu's APT sources, signed boot binaries, bundled kernel, initrd and compressed installation payload. The profile and installer changes need full installation testing. See [package policy](config/package-policy.md) and [verification](docs/validation.md) for the boundaries of the current checks.

The [permanent design standard](docs/design-standard.md) governs the desktop and all custom apps. Graphical applications use native Qt/KDE interfaces, with accessibility and modest-hardware performance part of the review.

## Build in isolated Linux

Use an x86-64 Linux build environment with Bash, curl, gpgv, Python 3.11+, xorriso, squashfs-tools, the Ubuntu CD image signing key (see `config/upstream.env`), and at least 12 GiB free if downloading the ISO and writing the output to the same disk. Do not run as root. See [runner limits](https://docs.github.com/en/actions/reference/runners/github-hosted-runners); CI measures actual free space and writes tools only to its temporary directory. Actions end-to-end runs and any remote changes require the owner's approval.

Set `UBUNTU_KEYRING` to the absolute path of a trusted Ubuntu keyring when the default does not contain the CD image signing key. The script validates the signing fingerprint, signed checksum and pinned ISO digest independently.

```sh
./scripts/build-iso.sh
(cd dist && sha256sum -c FerrivexOS-0.1.0-alpha-amd64.iso.sha256)
```

The expected output is `dist/FerrivexOS-0.1.0-alpha-amd64.iso`; the companion SHA-256 checks integrity, not authorship. Read [validation](docs/validation.md) before sharing anything. Nothing should be installed on physical hardware at this milestone.

## Licence and distribution

The repository retains its existing [GNU GPL version 3 licence](LICENSE) for original Ferrivex code. Third-party software keeps its own licences, credits, copyright notices and source obligations. Before publishing any ISO, check corresponding-source availability, proprietary firmware terms and [Ubuntu/Kubuntu trademark requirements](https://ubuntu.com/legal/intellectual-property-policy). A GitHub release is not prepared for delivery until these checks, hosting capacity and explicit owner approval are in place. The ISO is too large for one GitHub release asset; any future split or other host must have documented verification and the owner's approval.
