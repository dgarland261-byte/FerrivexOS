#!/usr/bin/env python3
"""Boot an ISO in an isolated QEMU VM and optionally require a guest serial marker."""

import argparse
import contextlib
import hashlib
import json
import os
import re
import shutil
import select
import subprocess
import sys
import tempfile
import time
from pathlib import Path

# systemd's journal+console may emit a kernel timestamp and process label.
PREFIX = rb"(?m)^(?:\[[ \t]*[0-9.]+\][ \t]+live-smoke\.sh\[[0-9]+\]:[ \t]+)?"
SUCCESS = re.compile(PREFIX + rb"FERRIVEX_SMOKE_OK[ \t]*\r*$")
SECURE = re.compile(PREFIX + rb"FERRIVEX_SECURE_BOOT=1[ \t]*\r*$")

COUNTDOWN = re.compile(rb"will be executed automatically in ([0-9]+)s")


def grub_menu_open(log):
    if b"Ferrivex OS (VM smoke test)" not in log:
        return False
    countdown = COUNTDOWN.findall(log)
    return bool(countdown and int(countdown[-1]) >= 3)


class Qmp:
    def __init__(self, reader, writer):
        self.reader = reader
        self.writer = writer
        self.buffer = b""
        self.counter = 0

    def receive(self):
        until = time.monotonic() + 20
        while b"\n" not in self.buffer:
            left = max(0.0, until - time.monotonic())
            if not select.select([self.reader], [], [], left)[0]:
                raise RuntimeError("Timed out waiting for QMP output")
            data = os.read(self.reader.fileno(), 65536)
            if not data:
                raise RuntimeError("QEMU closed the QMP pipe; see qemu.log")
            self.buffer += data
        line, self.buffer = self.buffer.split(b"\n", 1)
        return json.loads(line)

    def __enter__(self):
        if "QMP" not in self.receive():
            raise RuntimeError("Invalid QMP greeting")
        self.request("qmp_capabilities")
        return self

    def __exit__(self, *_args):
        return False

    def request(self, command, **arguments):
        self.counter += 1
        payload = {"execute": command, "arguments": arguments, "id": self.counter}
        self.writer.write(json.dumps(payload).encode() + b"\r\n")
        self.writer.flush()
        while True:
            response = self.receive()
            if response.get("id") != self.counter:
                continue
            if "error" in response:
                raise RuntimeError(f"{command}: {response['error']}")
            return response.get("return")

    def key(self, key):
        self.request("input-send-event", events=[
            {"type": "key", "data": {"down": True, "key": {"type": "qcode", "data": key}}},
            {"type": "key", "data": {"down": False, "key": {"type": "qcode", "data": key}}},
        ])


def firmware(root, secure_boot):
    relative = Path("usr/share/OVMF")
    locations = (root / relative, Path("/") / relative)
    if secure_boot:
        pairs = [("OVMF_CODE_4M.secboot.fd", "OVMF_VARS_4M.ms.fd"),
                 ("OVMF_CODE.secboot.fd", "OVMF_VARS.ms.fd")]
    else:
        pairs = [("OVMF_CODE_4M.fd", "OVMF_VARS_4M.fd"),
                 ("OVMF_CODE.fd", "OVMF_VARS.fd")]
    for directory in locations:
        for rom, var in pairs:
            code, variables = directory / rom, directory / var
            if code.is_file() and variables.is_file():
                return code, variables
    raise RuntimeError(f"No matching OVMF firmware and variable store (Secure Boot={secure_boot})")


def qemu_file(path):
    # In QEMU's key=value syntax commas in values must be doubled.
    return str(path).replace(",", ",,")


def ppm_state(path):
    data = path.read_bytes()
    match = re.match(rb"^P6\s+(\d+)\s+(\d+)\s+255[ \t]*\r?\n", data)
    if not match:
        raise RuntimeError(f"Unexpected screenshot format: {path.name}")
    width, height = map(int, match.groups())
    pixels = memoryview(data)[match.end():]
    if len(pixels) != width * height * 3:
        raise RuntimeError(f"Incomplete screenshot: {path.name}")
    sample = {bytes(pixels[i:i + 3]) for i in range(0, len(pixels), 21)}
    return hashlib.sha256(data).hexdigest(), len(sample) > 1


def run(args):
    iso = args.iso.resolve(strict=True)
    if not iso.is_file():
        raise RuntimeError("Not a regular ISO file")
    output = args.evidence.resolve()
    output.mkdir(parents=True, exist_ok=False)
    root = Path(os.environ.get("FERRIVEX_TOOL_ROOT", "/"))
    code, template = (None, None) if args.bios else firmware(root, args.secure_boot)
    executable = shutil.which("qemu-system-x86_64")
    if executable is None:
        raise RuntimeError("qemu-system-x86_64 is missing")
    serial = output / "guest-serial.log"
    result = {"mode": "serial-live" if args.menu_index is not None else "display-only",
              "firmware": "BIOS" if args.bios else "UEFI",
              "secure_boot_requested": args.secure_boot, "pass": False}
    qemu_data = root / "usr/share/qemu"

    try:
        with tempfile.TemporaryDirectory(prefix="fxq-", dir="/tmp") as temp:
            temp = Path(temp)
            var = temp / "OVMF_VARS.fd"
            command = [
                executable, "-machine", "q35,smm=on,accel=tcg", "-cpu", "max",
                "-m", "4096", "-smp", "2", "-nodefaults", "-no-user-config",
                "-display", "none", "-nic", "none", "-no-reboot",
                "-boot", "order=d,strict=on", "-rtc", "base=utc",
                "-drive", f"media=cdrom,readonly=on,format=raw,file={qemu_file(iso)}",
                "-serial", f"file:{serial}",
                "-monitor", "none", "-qmp", "stdio",
            ]
            if code is not None:
                shutil.copyfile(template, var)
                command += [
                    "-drive", f"if=pflash,format=raw,unit=0,readonly=on,file={qemu_file(code)}",
                    "-drive", f"if=pflash,format=raw,unit=1,file={qemu_file(var)}",
                ]
            else:
                seabios = root / "usr/share/seabios/bios-256k.bin"
                if seabios.is_file():
                    command += ["-bios", str(seabios)]
            vga = root / "usr/share/seabios/vgabios-stdvga.bin"
            command += ["-device", f"VGA,romfile={qemu_file(vga)}"] if vga.is_file() else ["-vga", "std"]
            if qemu_data.is_dir():
                command += ["-L", str(qemu_data)]
            if args.secure_boot:
                command += ["-global", "driver=cfi.pflash01,property=secure,value=on"]
            with (output / "qemu.log").open("wb") as log:
                proc = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=log)
                try:
                    with proc.stdin, proc.stdout, Qmp(proc.stdout, proc.stdin) as qmp:
                        verify(qmp, proc, serial, output, args, result)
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
    except Exception as error:
        result.update({"error": str(error)})
        raise
    finally:
        (output / "result.json").write_text(json.dumps(result, indent=2) + "\n")


def verify(qmp, proc, serial, output, args, result):
    start = time.monotonic()
    deadline = start + args.timeout
    selected = False
    frames = set()
    screenshot = output / "last.ppm"
    while time.monotonic() < deadline:
        if proc.poll() is not None:
            raise RuntimeError("VM exited before reaching the requested smoke-test milestone")
        qmp.request("screendump", filename=str(screenshot))
        digest, visible = ppm_state(screenshot)
        if visible:
            if not frames:
                shutil.copyfile(screenshot, output / "first-visible.ppm")
            frames.add(digest)
        elapsed = time.monotonic() - start
        log = b""
        if args.menu_index is not None and serial.is_file():
            with serial.open("rb") as stream:
                stream.seek(max(0, serial.stat().st_size - 2 * 1024 * 1024))
                log = stream.read()
        if (args.menu_index is not None and not selected and elapsed >= args.menu_delay
                and (not args.wait_for_menu_serial or grub_menu_open(log))):
            shutil.copyfile(screenshot, output / "before-select.ppm")
            for _ in range(args.menu_index):
                qmp.key("down")
                time.sleep(0.3)
            qmp.key("ret")
            selected = True
        result["distinct_non_solid_frames"] = len(frames)
        if args.menu_index is None and elapsed >= args.display_seconds and len(frames) >= 2:
            result.update({"pass": True, "verified": "VM reached changing non-blank display; guest readiness not asserted"})
            return
        if selected and SUCCESS.search(log) and (not args.secure_boot or SECURE.search(log)):
            result.update({"pass": True, "verified": "Guest reported successful live smoke checks"})
            return
        time.sleep(2)
    if args.wait_for_menu_serial and not selected:
        raise RuntimeError("Did not detect the Ferrivex GRUB menu during its countdown")
    raise RuntimeError("Timed out waiting for live guest marker" if args.menu_index is not None
                       else "No changing non-blank display observed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("iso", type=Path)
    parser.add_argument("evidence", type=Path, help="new output directory for VM logs and screenshots")
    parser.add_argument("--timeout", type=int, default=600)
    parser.add_argument("--display-seconds", type=int, default=65)
    parser.add_argument("--menu-index", type=int, help="zero-based GRUB index for explicit live smoke entry")
    parser.add_argument("--menu-delay", type=float, default=12)
    parser.add_argument("--wait-for-menu-serial", action="store_true",
                        help="wait for Ferrivex GRUB serial countdown before sending keys")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--secure-boot", action="store_true")
    mode.add_argument("--bios", action="store_true")
    args = parser.parse_args()
    if args.timeout <= 0 or args.display_seconds < 0 or args.menu_delay < 0 or (
        args.menu_index is not None and args.menu_index < 0
    ):
        parser.error("durations and menu index must not be negative; timeout must be positive")
    if args.wait_for_menu_serial and args.menu_index is None:
        parser.error("--wait-for-menu-serial requires --menu-index")
    if args.secure_boot and args.menu_index is None:
        parser.error("Secure Boot requires strict guest verification with --menu-index")
    if args.menu_index is None and args.display_seconds >= args.timeout:
        parser.error("--display-seconds must be shorter than --timeout")
    if args.menu_index is not None and args.menu_delay >= args.timeout:
        parser.error("--menu-delay must be shorter than --timeout")
    try:
        run(args)
    except (RuntimeError, OSError, ValueError) as error:
        print(f"VM smoke failed: {error}", file=sys.stderr)
        return 1
    print(f"VM smoke passed; see {args.evidence / 'result.json'} for scope")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
