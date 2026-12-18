# Ferrivex OS

**Built for performance. Designed for the future.**

An independent, open-source Ubuntu-based Linux distribution targeting an efficient KDE Plasma desktop, gaming and native applications. Ferrivex has its own identity and uses Ubuntu Base directly. Development targets x86-64 and is validated in disposable VMs, not on a physical Windows computer.

## 0.1.0-alpha: Ubuntu 26.10 base

Ferrivex is moving to the official **Ubuntu Base 26.10 AMD64** root filesystem and signed Ubuntu package archives. Ferrivex retains its own identity and a native KDE Plasma Wayland desktop, without using a Kubuntu image or metapackage. The previous Kubuntu-based ISO is prototype evidence only. Read the [migration and verification status](docs/ubuntu-base-migration.md) and the [design standard](docs/design-standard.md).

In an isolated non-root Linux build workspace, with a trusted Ubuntu keyring:

```sh
mkdir -p .build
./scripts/fetch-ubuntu-base.sh .build/ubuntu-base-input
./scripts/plan-ubuntu-desktop.sh \
  .build/ubuntu-base-input/ubuntu-base-26.10-base-amd64.tar.gz \
  .build/ubuntu-package-plan
```

These commands authenticate the official input and simulate the package transaction. They do not create an ISO, change the host or install packages. The live image and installer need to be built and tested on this foundation before release.

## Licence and distribution

The repository retains its existing [GNU GPL version 3 licence](LICENSE) for original Ferrivex code. Third-party software keeps its own licences, credits, copyright notices and source obligations. Before publishing any ISO, check corresponding-source availability, proprietary firmware terms and [Ubuntu/Kubuntu trademark requirements](https://ubuntu.com/legal/intellectual-property-policy). A GitHub release is not prepared for delivery until these checks, hosting capacity and explicit owner approval are in place. The ISO is too large for one GitHub release asset; any future split or other host must have documented verification and the owner's approval.
