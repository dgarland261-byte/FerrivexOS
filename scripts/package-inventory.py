#!/usr/bin/env python3
"""Export the installed Debian package/source mapping for licence review."""
import argparse
import csv
import re
import sys
from pathlib import Path


def inventory(status):
    for stanza in re.split(r"\n[ \t]*\n", status):
        fields = {}
        for line in stanza.splitlines():
            if not line or line[0].isspace():
                continue
            key, sep, value = line.partition(":")
            if sep:
                fields[key] = value.lstrip()
        if fields.get("Status") != "install ok installed":
            continue
        name, version, arch = (fields[key] for key in ("Package", "Version", "Architecture"))
        source = fields.get("Source", name)
        match = re.fullmatch(r"([a-z0-9][a-z0-9+.-]*)(?:\s*\(([^)]+)\))?", source)
        if not match:
            raise ValueError(f"Malformed source package reference for {name}")
        yield name, version, arch, match.group(1), match.group(2) or version


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("status", type=Path, help="dpkg status extracted from a candidate image")
    args = parser.parse_args()
    writer = csv.writer(sys.stdout, delimiter="\t", lineterminator="\n")
    writer.writerow(["package", "version", "arch", "source_package", "source_version"])
    writer.writerows(sorted(inventory(args.status.read_text())))


if __name__ == "__main__":
    main()
