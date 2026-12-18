#!/usr/bin/env python3
"""Compare preserved Kubuntu payload bytes without copying multi-GB members."""
import hashlib
import re
import subprocess
import sys
from pathlib import Path

BLOCK = 2048
PATHS = (
    "/casper/filesystem.squashfs",
    "/casper/vmlinuz",
    "/casper/initrd",
    "/EFI/boot/bootx64.efi",
    "/EFI/boot/grubx64.efi",
    "/EFI/boot/mmx64.efi",
)


def report(iso):
    command = ["xorriso", "-indev", str(iso), "-report_el_torito", "plain"]
    for path in PATHS:
        command.extend(["-find", path, "-type", "f", "-exec", "report_lba", "--"])
    text = subprocess.check_output(command, text=True)
    items = {}
    for path in PATHS:
        rows = re.findall(
            rf"(?m)^File data lba:\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*'{re.escape(path)}'$",
            text,
        )
        if not rows:
            raise ValueError(f"Cannot locate {path} on {iso.name}")
        size = int(rows[0][3])
        extents = []
        for expected, (index, lba, blocks, reported_size) in enumerate(rows):
            if int(index) != expected or int(reported_size) != size:
                raise ValueError(f"Malformed ISO extents for {path}")
            count = min(size - sum(n for _, n in extents), int(blocks) * BLOCK)
            if count < 0:
                raise ValueError(f"Invalid ISO extent size for {path}")
            extents.append((int(lba) * BLOCK, count))
        if sum(n for _, n in extents) != size:
            raise ValueError(f"Incomplete ISO extents for {path}")
        items[path] = extents
    efi = re.search(r"(?m)^El Torito boot img\s*:\s*\d+\s+UEFI\s+y\s+\S+\s+\S+\s+\S+\s+(\d+)\s+(\d+)\s*$", text)
    if not efi:
        raise ValueError("UEFI El Torito boot image is not present")
    items["UEFI El Torito boot image"] = [(int(efi[2]) * BLOCK, int(efi[1]) * 512)]
    return items


def hash_extents(stream, extents):
    digest = hashlib.sha256()
    for offset, remaining in extents:
        stream.seek(offset)
        while remaining:
            data = stream.read(min(remaining, 8 * 1024 * 1024))
            if not data:
                raise ValueError("Truncated ISO extent")
            digest.update(data)
            remaining -= len(data)
    return digest.hexdigest()


def main():
    left, right = map(Path, sys.argv[1:])
    input_layout, output_layout = report(left), report(right)
    with left.open("rb") as before, right.open("rb") as after:
        for name, extents in input_layout.items():
            original = hash_extents(before, extents)
            rebuilt = hash_extents(after, output_layout[name])
            if original != rebuilt:
                raise ValueError(f"Unexpected changed payload: {name}")
            print(f"{original}  unchanged: {name}", flush=True)


if __name__ == "__main__":
    main()
