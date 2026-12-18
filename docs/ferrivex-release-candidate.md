# Ferrivex release candidate

The owner selected an independent Ferrivex identity with Ubuntu packages and security updates underneath. The original Kubuntu-branded ISO remains prototype evidence. Do not publish it as Ferrivex OS.

## Build the branded candidate

Use an isolated x86-64 environment with the existing ISO build tools, signed Ubuntu keyring and enough storage for the input, output and VM test disks. To build locally without publishing or modifying GitHub:

```sh
./scripts/fetch-ubuntu-profile.sh .build/new-profile-cache .build/new-profile
FERRIVEX_IDENTITY_PROFILE="$PWD/.build/new-profile" \
FERRIVEX_DIST_DIR="$PWD/.build/branded-output" ./scripts/build-iso.sh
```

The branded variant uses the pinned, authenticated Kubuntu ISO as a build substrate, retaining Ubuntu's signed kernel and upstream Calamares engine. Ferrivex owns the boot-menu label, live welcome and desktop presentation, Calamares branding, Btrfs default, and installed identity. The offline installer job adds a Ferrivex profile backed by pinned Ubuntu packages for Flatpak and zRAM, and it does not add third-party repositories. The installed system identifies as Ferrivex while retaining `ID_LIKE=ubuntu debian` and the real Ubuntu base codename. The package diverts Ubuntu's compatibility symlink rather than modifying its vendor file. The original Kubuntu Plymouth splash is disabled for the branded live build; the signed boot binaries are not altered.

## Release gates

- Verify a reproducible cloud build, image SHA-256, BIOS, UEFI, and Secure Boot in enrolled-key virtual firmware. Do not claim physical hardware coverage.
- From the branded ISO, reach the Ferrivex live desktop, open the Ferrivex Calamares UI, select Btrfs on an empty disposable disk, install, remove the ISO, and boot the installed disk. Verify its system name, wallpaper, Btrfs root, Flatpak, zRAM swap and APT update routing.
- Refresh the candidate to the current supported Ubuntu kernel and test again. Merely finding a newer package in the archive does not update the ISO.
- Confirm complete corresponding-source obligations, notices and redistribution terms before any upload. Review the final files and get explicit publication approval.

`scripts/prepare-release.sh` stages local split assets only when documented QA results match the exact ISO SHA-256. GitHub release uploads are limited to under 2 GiB per asset; a single ISO this size needs a separate approved host. Nothing is uploaded by the staging script.

## Redistribution review

See [Canonical's IP rights policy, sections 2–4](https://canonical.com/legal/intellectual-property-policy).
It addresses approval for modified Ubuntu used with its marks and states a remove-and-replace and
rebuild route, while expressly preserving rights granted by the component licences.
Changing the visible name does not by itself resolve public ISO redistribution. Review the
applicable rights and source/notice obligations for the actual packages, firmware and boot binaries
before redistribution, and seek qualified advice or Canonical clarification if the path is uncertain.
Until that review is approved, keep binary images private. The original Ferrivex source/code can be
reviewed separately from binary redistribution.

`scripts/package-inventory.py` exports binary package, architecture and corresponding source
package/version from the ISO's dpkg state for that review. Include additional staged profile
packages in the final inventory. This is an inventory, not a complete notice or source mirror.
