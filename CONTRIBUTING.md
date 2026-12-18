# Contributing

Start in isolated Linux and inspect existing files and licences before editing. Follow the [permanent design standard](docs/design-standard.md) for all graphical work. Prefer C++/Qt 6 and KDE Frameworks for native interfaces; Rust can be used for non-UI tools or system components. Keep build scripts small and use upstream package managers rather than replacing them.

Run shell and Python checks, then test images using disposable VMs and virtual disks only. Include exact versions, SHA-256, boot modes, evidence and failures. Do not label tests as passed based on screenshots of the boot menu. Preserve original notices and do not include secrets or personal information.

Keep the changelog under Unreleased and follow semantic versioning. Do not push, open a pull request, change GitHub settings, dispatch a workflow, distribute artifacts or release on the owner's behalf without approval.
