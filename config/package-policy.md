# Alpha package policy

The live image uses the package versions on the authenticated Kubuntu ISO, not unpinned APT upgrades at build time. `base-packages.txt` is a fail-closed assertion against the guest dpkg database, not a new package installer. Normal Ubuntu APT sources are unchanged: stonking, stonking-updates and stonking-security. Never disable repository signatures.

Flatpak and zRAM are not on the source manifest. Integrate them through Ubuntu APT packages in a reviewed follow-up with exact versions, dependency and licence checks, and test before enabling a service. Do not silently enable third-party Flatpak remotes or replace a user's swap. Btrfs tooling is upstream; the unchanged Calamares build does not force Btrfs as the install default.
