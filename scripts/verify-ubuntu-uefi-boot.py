#!/usr/bin/env python3
"""Observe a developer ISO booting through the guest smoke marker, with no disk."""
import argparse
import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("image", type=Path)
parser.add_argument("evidence", type=Path)
parser.add_argument("--timeout", type=int, default=720)
args = parser.parse_args()
if not 0 < args.timeout <= 900:
    parser.error("timeout must be between 1 and 900 seconds")
iso = args.image.resolve(strict=True)
if not iso.is_file():
    parser.error("expected a regular ISO file")
output = args.evidence.resolve()
output.mkdir(parents=True, exist_ok=False)
spec = importlib.util.spec_from_file_location("smoke", Path(__file__).with_name("vm-smoke.py"))
smoke = importlib.util.module_from_spec(spec)
spec.loader.exec_module(smoke)
root = Path(os.environ["FERRIVEX_TOOL_ROOT"])
firmware, template = smoke.firmware(root, False)
serial = output / "guest-serial.log"
result = {"boot": False, "desktop": "unverified", "installer": "unverified",
          "secure_boot": False, "writable_install_disk": False}
try:
    with tempfile.TemporaryDirectory(prefix="ferrivex-uefi-") as tmp:
        varsfile = Path(tmp) / "OVMF_VARS.fd"
        shutil.copyfile(template, varsfile)
        q = smoke.qemu_file
        command = [
            "qemu-system-x86_64", "-machine", "q35,smm=on,accel=tcg", "-cpu", "max",
            "-m", "4096", "-smp", "2", "-nodefaults", "-no-user-config", "-display", "none",
            "-monitor", "none", "-serial", f"file:{serial}", "-nic", "none", "-no-reboot",
            "-boot", "order=d,strict=on", "-L", str(root / "usr/share/qemu"),
            "-device", f"VGA,romfile={q(root / 'usr/share/seabios/vgabios-stdvga.bin')}",
            "-drive", f"if=pflash,unit=0,readonly=on,format=raw,file={q(firmware)}",
            "-drive", f"if=pflash,unit=1,format=raw,file={q(varsfile)}",
            "-drive", f"media=cdrom,readonly=on,format=raw,file={q(iso)}",
        ]
        with (output / "qemu.log").open("wb") as log:
            vm = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT)
            try:
                deadline = time.monotonic() + args.timeout
                while vm.poll() is None and time.monotonic() < deadline:
                    if serial.is_file():
                        with serial.open("rb") as stream:
                            stream.seek(max(0, serial.stat().st_size - 2 * 1024 * 1024))
                            if smoke.SUCCESS.search(stream.read()):
                                result["boot"] = True
                                break
                    time.sleep(2)
            finally:
                if vm.poll() is None:
                    vm.terminate()
                    try:
                        vm.wait(timeout=8)
                    except subprocess.TimeoutExpired:
                        vm.kill()
                        vm.wait()
finally:
    (output / "result.json").write_text(json.dumps(result, indent=2) + "\n")
if not result["boot"]:
    raise SystemExit("Guest did not emit the live boot proof; inspect the serial log")
print("Ubuntu-based Ferrivex guest emitted its live boot marker.")
