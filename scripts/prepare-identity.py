#!/usr/bin/env python3
"""Patch only the published Kubuntu Calamares config fields we understand."""
import re
import sys
from pathlib import Path


def update_once(source, pattern, replacement):
    result, count = re.subn(pattern, replacement, source, flags=re.MULTILINE)
    if count != 1:
        raise ValueError(f"Upstream installer configuration drift: {pattern}")
    return result


def configure(settings, partition):
    settings = update_once(settings, r"^branding:\s+kubuntu[ \t]*$", "branding: ferrivex")
    settings = update_once(settings, r"^instances:[ \t]*$", """instances:
- id: ferrivex_profile
  module: shellprocess
  config: shellprocess_ferrivex_profile.conf""")
    settings = update_once(settings, r"^  - unpackfs[ \t]*$", "  - unpackfs\n  - shellprocess@ferrivex_profile")
    if not re.search(r"(?m)^availableFileSystemTypes:\s*\[[^\n]*\"btrfs\"", partition):
        raise ValueError("Calamares does not advertise Btrfs; refusing to set it as a default")
    partition = update_once(partition, r'^defaultFileSystemType:\s*"ext4"[ \t]*$', 'defaultFileSystemType: "btrfs"')
    partition = update_once(partition, r"^initialSwapChoice:\s+file[ \t]*$", "initialSwapChoice: none")
    return settings, partition


if __name__ == "__main__":
    settings_in, partition_in, output = map(Path, sys.argv[1:])
    settings, partition = configure(settings_in.read_text(), partition_in.read_text())
    output.joinpath("modules").mkdir(parents=True, exist_ok=True)
    (output / "settings.conf").write_text(settings)
    (output / "modules/partition.conf").write_text(partition)
