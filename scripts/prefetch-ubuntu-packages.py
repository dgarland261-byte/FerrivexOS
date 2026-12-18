#!/usr/bin/env python3
"""Prefetch APT-selected .debs, checking SHA512 from already authenticated APT lists."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import file_digest
from pathlib import Path, PurePosixPath
import re
import shlex
import subprocess
import sys
from urllib.parse import urlsplit, unquote

root = Path(sys.argv[1]).resolve(strict=True)
cache = root / "cache/archives"
catalog = {}
for index in (root / "lists").glob("*_Packages"):
    host = index.name.split("_", 1)[0]
    fields = {}
    with index.open(encoding="utf-8", errors="strict") as stream:
        for line in stream:
            if line == "\n":
                if {"Filename", "SHA512", "Size"} <= fields.keys():
                    catalog[(host, fields["Filename"])] = (fields["SHA512"], int(fields["Size"]))
                fields.clear()
                continue
            m = re.match(r"^(Filename|SHA512|Size): (.+)\n$", line)
            if m:
                fields[m[1]] = m[2]

def valid(path, digest, size):
    if not path.is_file() or path.is_symlink() or path.stat().st_size != size:
        return False
    with path.open("rb") as stream:
        return file_digest(stream, "sha512").hexdigest() == digest

def resolve(line):
    url, name, size, *_ = shlex.split(line)
    parts = urlsplit(url)
    assert parts.scheme == "https" and parts.netloc in ("archive.ubuntu.com", "security.ubuntu.com")
    assert parts.path.startswith("/ubuntu/pool/") and not parts.query and not parts.fragment
    assert PurePosixPath(name).name == name and name.endswith(".deb")
    digest, expected_size = catalog[(parts.netloc, unquote(parts.path.removeprefix("/ubuntu/")))]
    assert expected_size == int(size) and re.fullmatch("[a-f0-9]{128}", digest)
    return url, name, digest, expected_size

def get(record):
    url, name, digest, expected_size = record
    out = cache / name
    if valid(out, digest, expected_size):
        return
    if out.exists():
        raise RuntimeError(f"Existing cache file failed verification: {name}")
    temporary = cache / "partial" / (name + ".ferrivex")
    subprocess.run(["curl", "--fail", "--silent", "--show-error", "--retry", "2", "--location",
                    "--proto", "=https", "--proto-redir", "=https", "--connect-timeout", "20",
                    "--max-time", "180", "--output", str(temporary), url], check=True)
    if not valid(temporary, digest, expected_size):
        raise RuntimeError(f"Package failed SHA-512 verification: {name}")
    try:
        out.hardlink_to(temporary)
    except FileExistsError:
        if not valid(out, digest, expected_size):
            raise

lines = [line for line in (root / "print-uris.txt").read_text().splitlines() if line.startswith("'")]
assert len(lines) > 0
records = [resolve(line) for line in lines]
if sys.argv[2:] == ["--validate-plan-only"]:
    print(f"All {len(records)} guest APT archives match authenticated index names, sizes and SHA-512 records.")
elif len(sys.argv) == 2:
    with ThreadPoolExecutor(max_workers=12) as pool:
        for completed, _ in enumerate(pool.map(get, records), start=1):
            if completed % 50 == 0 or completed == len(records):
                print(f"Verified {completed}/{len(records)} package downloads", flush=True)
else:
    raise SystemExit("Usage: prefetch-ubuntu-packages.py PLAN_DIRECTORY [--validate-plan-only]")
