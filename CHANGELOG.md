# Changelog

## Unreleased (target: 0.1.0-alpha)

- Fix Ubuntu 26.10 live filesystem assembly by replacing the `/etc/os-release` symlink with the Ferrivex identity file while preserving `/usr/lib/os-release`.
- Pin the official Kubuntu 26.10 desktop image and validate its signature and SHA-256.
- Add a rootless live-layer remaster, minimal live branding, and a VM-only diagnostic boot option.
- Add checks for packaging, VM boot and signed inputs, plus a manual cloud build workflow.
- Record individual test outcomes and exact image digest in the validation report. This entry is not a release or a claim that all checks passed.
