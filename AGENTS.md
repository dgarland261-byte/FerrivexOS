# Ferrivex OS development

Work only in this repository and the approved isolated build environment. Inspect existing files before replacing them. Leave Windows, Windows Hello, passwords, PINs, physical disks, host bootloaders, firmware and security controls alone. Do not access unrelated files, install host packages or execute privileged or destructive commands without explicit approval.

Target Kubuntu 26.10 AMD64 for 0.1.0-alpha. Retain Ubuntu's supported kernel and boot chain, Plasma Wayland, Calamares, PipeWire and APT. Treat Flatpak, default Btrfs, zRAM, Secure Boot and performance changes as separately tested integrations. Respect upstream licences and never commit personal information, secrets or keys.

Obtain explicit approval before any remote mutation or release. Report actual results separately: ISO integrity, BIOS, UEFI, Secure Boot, desktop, installer and package management. Never treat an untested feature as working. Begin with README.md, SECURITY.md and CONTRIBUTING.md.

For all visual or application-interface work, follow [the permanent Ferrivex design standard](docs/design-standard.md). Prefer native Qt 6/KDE interfaces; do not add browser-based custom application UIs. Make design and performance validation part of release review.
