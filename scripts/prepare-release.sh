#!/usr/bin/env bash
# Create locally staged release assets only. Never uploads or tags a release.
set -euo pipefail
[[ $# == 3 ]] || { echo "Usage: $0 <verified candidate ISO> <QA JSON> <new output directory>" >&2; exit 2; }
iso=$(realpath -- "$1")
evidence=$(realpath -- "$2")
out=$3
[[ -f "$iso" && -f "$evidence" && ! -e "$out" ]] || exit 1
name=${iso##*/}
[[ "$name" == FerrivexOS-0.1.0-alpha-amd64.iso ]] || exit 1
read -r digest _ < <(sha256sum -- "$iso")
python3 - "$evidence" "$digest" <<'PY'
import json
import sys
from pathlib import Path

review=json.loads(Path(sys.argv[1]).read_text())
required=("uefi","bios","secure_boot_vm","live_desktop","installed_btrfs",
          "installed_ferrivex_identity","flatpak","zram","latest_ubuntu_kernel",
          "cloud_rebuild","redistribution_review")
if review.get("sha256") != sys.argv[2]:
    raise SystemExit("QA evidence does not match this exact image.")
missing=[name for name in required if review.get("checks", {}).get(name) is not True]
if missing:
    raise SystemExit("Unmet release gates: " + ", ".join(missing))
PY
mkdir -- "$out"
split -b 1900M -d -a 2 -- "$iso" "$out/$name.part-"
(
    cd "$out"
    printf '%s  %s\n' "$digest" "$name" > ISO-SHA256SUMS
    sha256sum -- ./"$name".part-* > PART-SHA256SUMS
    sha256sum --check --strict PART-SHA256SUMS
    read -r joined _ < <(cat -- ./"$name".part-* | sha256sum)
    [[ "$joined" == "$digest" ]]
)
cp -- "$evidence" "$out/verified-checks.json"
echo 'Local release staging complete. No files were uploaded.'
