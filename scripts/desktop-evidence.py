#!/usr/bin/env python3
"""Capture a diskless UEFI desktop interaction without asserting GUI success."""
import contextlib
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

iso = Path(sys.argv[1]).resolve(strict=True)
evidence = Path(sys.argv[2]).resolve()
evidence.mkdir(parents=True, exist_ok=False)
root = Path(os.environ["FERRIVEX_TOOL_ROOT"])
spec = importlib.util.spec_from_file_location("smoke", Path(__file__).with_name("vm-smoke.py"))
smoke = importlib.util.module_from_spec(spec)
spec.loader.exec_module(smoke)
code, template = smoke.firmware(root, False)
rom = root / "usr/share/seabios/vgabios-virtio.bin"
if not rom.is_file():
    raise SystemExit("Missing VirtIO VGA ROM")
report = {
    "desktop": "UNVERIFIED: screenshot review required",
    "installer": "UNVERIFIED: only opening the interface is attempted",
    "virtual_install_disk": False,
    "frames": [],
    "actions": [],
}
with tempfile.TemporaryDirectory(prefix="ferrivex-ui-") as temp:
    variables = Path(temp) / "OVMF_VARS.fd"
    shutil.copyfile(template, variables)
    q = smoke.qemu_file
    cmd = [
        "qemu-system-x86_64", "-machine", "q35,smm=on,accel=tcg",
        "-cpu", "max", "-m", "4096", "-smp", "2", "-nodefaults", "-no-user-config",
        "-display", "none", "-nic", "none", "-L", str(root / "usr/share/qemu"),
        "-device", f"virtio-vga,romfile={q(rom)}", "-device", "qemu-xhci",
        "-device", "usb-tablet", "-boot", "order=d",
        "-drive", f"if=pflash,format=raw,unit=0,readonly=on,file={q(code)}",
        "-drive", f"if=pflash,format=raw,unit=1,file={q(variables)}",
        "-drive", f"if=none,id=iso,media=cdrom,readonly=on,format=raw,file={q(iso)}",
        "-device", "ide-cd,drive=iso,bus=ide.2",
        "-monitor", "none", "-qmp", "stdio",
    ]
    with (evidence / "qemu.log").open("wb") as log:
        proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=log)
        try:
            with proc.stdout, proc.stdin, smoke.Qmp(proc.stdout, proc.stdin) as qmp:
                t0 = time.monotonic()
                def capture_at(seconds, label=""):
                    while time.monotonic() < t0 + seconds:
                        if proc.poll() is not None:
                            raise RuntimeError("QEMU exited before desktop evidence capture completed")
                        time.sleep(min(2, max(0, t0 + seconds - time.monotonic())))
                    name = f"{seconds:04}-seconds{label}.ppm"
                    qmp.request("screendump", filename=str(evidence / name))
                    report["frames"].append(name)
                    (evidence / "result.json").write_text(json.dumps(report, indent=2) + "\n")
                    print(f"Captured {name}; review actual guest screen.", flush=True)

                def keys(*codes):
                    qmp.request("send-key", keys=[
                        {"type": "qcode", "data": code} for code in codes
                    ], **{"hold-time": 80})

                for seconds in (35, 240, 480, 600):
                    capture_at(seconds)
                capture_at(620, "-before-dismiss")
                keys("ret")
                report["actions"].append("Sent Enter to dismiss the welcome dialog")
                capture_at(635, "-after-dismiss")
                capture_at(660, "-desktop-after-wait")
                keys("alt", "f2")
                capture_at(665, "-launcher")
                for char in "install ferrivex os":
                    keys("spc" if char == " " else char)
                    time.sleep(0.18)
                capture_at(675, "-installer-search")
                keys("ret")
                report["actions"].append("Searched for Install Ferrivex OS and sent Enter")
                # No additional input: there is no target disk or installation attempt.
                for seconds in (700, 750, 900, 1080):
                    capture_at(seconds, "-after-launch")
                with contextlib.suppress(RuntimeError, OSError):
                    qmp.request("quit")
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()
