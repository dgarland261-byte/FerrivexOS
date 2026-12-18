# Roadmap

## 0.1.0-alpha

- Authenticate the Kubuntu 26.10 AMD64 input, preserve its boot chain and Calamares, and add auditable live branding.
- Produce a checksum, build evidence and a trusted-input recipe. Compare independent builds before claiming bit-for-bit reproducibility.
- Test normal UEFI, legacy BIOS, the live KDE desktop, Calamares and package management in separate disposable VM checks. Test Secure Boot only with appropriately enrolled keys and explicitly verify its active state.
- Verify Btrfs on a disposable virtual install. Evaluate Flatpak and zRAM using Ubuntu packages and measure trade-offs before enabling defaults. Publish no ISO until licence, capacity and test gates pass.

## Later

Rebase on Ubuntu's six-month cadence while the base is supported. Benchmark before tuning; avoid extra services and unsupported kernels. Build Ferrivex Update first, with a native Qt 6/KDE interface following the [permanent design standard](docs/design-standard.md). Rust can support system components; use existing update systems and scoped privilege mechanisms for APT, Flatpak, drivers and firmware. Add history, restarts, channels and snapshot rollback only with tested upgrade and recovery paths. Explore Monitor, Files, Settings, Store, Gaming, Drivers, Recovery and Installer separately; retain working upstream substitutes until ready.
