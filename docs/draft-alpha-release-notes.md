# Ferrivex OS 0.1.0-alpha release notes (draft, not published)

**Built for performance. Designed for the future.**

Ferrivex OS is an independent distribution preview built on Ubuntu 26.10 packages.
It uses KDE Plasma on Wayland and the Calamares installer engine. This release
is intended for VM testing first, not daily use or important disks.

## Intended for this candidate

- Ferrivex boot menu, live welcome, artwork, installer and installed identity.
- Btrfs selected by default for a new installation. Calamares still asks before
  writing any partitions.
- Ubuntu APT sources, Flatpak without a preselected third-party remote, and a
  bounded zRAM swap configuration.

## Before publishing

Replace this checklist with exact test results, image SHA-256, kernel version,
and links only after all gates in the release preparation script pass. The
Kubuntu-branded prototype is not a downloadable Ferrivex release. Do not
describe Secure Boot, installer, desktop, or package functionality as verified
unless tested on the image being shared. Preserve upstream source and licence
obligations. Obtain publication approval for the reviewed files and destination.
