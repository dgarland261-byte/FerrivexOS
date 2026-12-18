#!/usr/bin/env python3
"""Patch only the verified upstream boot configuration and its media check."""
import hashlib
import re
import sys
from pathlib import Path


def patch_grub(source, identity=False):
    pattern = r"(?m)^(\s*linux(?:efi)?\s+/casper/vmlinuz(?:\S*)?)([^\n]*)$"

    def add_layer(match):
        args = match[2]
        if "layerfs-path=" in args:
            raise ValueError("Unexpected upstream multi-layer layout; review ISO before building")
        host = " hostname=ferrivex" if identity else ""
        return match[1] + " layerfs-path=filesystem.ferrivex.squashfs" + host + args

    updated, count = re.subn(pattern, add_layer, source)
    if not count:
        raise ValueError("No upstream Casper kernel entries found")
    updated = re.sub(r"(?m)^(\s*menuentry\s+['\"])(Try or Install Kubuntu|Kubuntu)(?=['\"])", r"\1Try or Install Ferrivex OS", updated)
    updated = re.sub(r"(?m)^\s*set timeout=[^\n]*\n", "", updated)
    if identity:
        updated = re.sub(r"(?m)^grub_platform[ \t]*\n", "", updated)
        updated = updated.replace("Kubuntu (safe graphics)", "Ferrivex OS (safe graphics)")
        updated = re.sub(r'(?ms)^menuentry "OEM install \(for manufacturers\)" \{\n.*?^\}\n', "", updated)
        # Hide the upstream initramfs splash; it is intentionally not rewritten.
        updated = re.sub(r"(?m)^(\s*linux(?:efi)?[^\n]*)\bsplash\b", r"\1plymouth.enable=0", updated)

    # The upstream first menu remains the default, including its original options.
    first = re.search(r"(?ms)^menuentry\s+[^\n]+\{\s*\n(.*?)^\}", updated)
    if not first or "/casper/vmlinuz" not in first[1] or "/casper/initrd" not in first[1]:
        raise ValueError("Unexpected first GRUB menu; review before adding a VM test entry")
    smoke = re.sub(
        r"(?m)^(\s*linux(?:efi)?\s+/casper/vmlinuz\S*)([^\n]*)$",
        r"\1 ferrivex.smoke=1 console=tty0 console=ttyS0,115200n8\2",
        first[1],
        count=1,
    )
    if "ferrivex.smoke=1" not in smoke:
        raise ValueError("Failed to add test-only kernel arguments")
    return (
        "set timeout=25\n" + updated[:first.end()] +
        "\nmenuentry 'Ferrivex OS (VM smoke test)' {\n" + smoke + "}\n" +
        updated[first.end():]
    )


def update_manifest(manifest, paths):
    if not manifest or not all(re.fullmatch(r"[0-9a-f]{32} [ *]\./.+", line)
                               for line in manifest.splitlines() if line.strip()):
        raise ValueError("Unexpected upstream media checksum format")
    for member, filename in paths.items():
        pattern = r"(?m)^[0-9a-f]{32} [ *]" + re.escape(f"./{member}") + r"$"
        manifest = re.sub(pattern, "", manifest)
        with filename.open("rb") as stream:
            digest = hashlib.file_digest(stream, "md5").hexdigest()  # upstream media format only
        manifest = manifest.rstrip() + f"\n{digest}  ./{member}\n"
    return "\n".join(line for line in manifest.splitlines() if line.strip()) + "\n"


def main():
    data = Path(sys.argv[1])
    grub = data / "grub.cfg"
    md5s = data / "md5sum.txt"
    profile = Path(sys.argv[2]) if len(sys.argv) == 3 else None
    grub.write_text(patch_grub(grub.read_text(), identity=profile is not None))
    paths = {
        "boot/grub/grub.cfg": grub,
        "casper/filesystem.ferrivex.squashfs": data / "filesystem.ferrivex.squashfs",
        "FERRIVEX.txt": data / "FERRIVEX.txt",
    }
    if profile is not None:
        paths.update({f"FERRIVEX/profile/{p.name}": p for p in sorted(profile.iterdir())})
    md5s.write_text(update_manifest(md5s.read_text(), paths))


if __name__ == "__main__":
    main()
