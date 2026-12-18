"""Unit tests for serial marker validation, screenshot parsing and pipe framing."""
import importlib.util
import json
import os
import tempfile
import threading
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "scripts/vm-smoke.py"
SPEC = importlib.util.spec_from_file_location("vm_smoke", SCRIPT)
VM = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(VM)


class SmokeTests(unittest.TestCase):
    def test_marker_requires_a_whole_guest_line(self):
        self.assertIsNotNone(VM.SUCCESS.search(b"boot\r\nFERRIVEX_SMOKE_OK\r\r\n"))
        self.assertIsNotNone(VM.SUCCESS.search(b"[  368.316251] live-smoke.sh[894]: FERRIVEX_SMOKE_OK\r\r\n"))
        self.assertIsNotNone(VM.SECURE.search(b"[   48.316251] live-smoke.sh[12]: FERRIVEX_SECURE_BOOT=1\r\n"))
        self.assertIsNone(VM.SECURE.search(b"[   48.316251] live-smoke.sh[12]: FERRIVEX_SECURE_BOOT=0\r\n"))
        self.assertIsNone(VM.SUCCESS.search(b"echo FERRIVEX_SMOKE_OK\n"))
        self.assertIsNone(VM.SUCCESS.search(b"FERRIVEX_SMOKE_OK_NOT_REALLY\n"))

    def test_menu_requires_the_ferrivex_entry_and_an_active_countdown(self):
        line = b"will be executed automatically in "
        menu = b"Ferrivex OS (VM smoke test)\x1b[01;03H"
        self.assertFalse(VM.grub_menu_open(line + b"24s"))
        self.assertFalse(VM.grub_menu_open(menu))
        self.assertTrue(VM.grub_menu_open(menu + line + b"24s"))
        self.assertFalse(VM.grub_menu_open(menu + line + b"24s" + line + b"0s"))

    def test_ppm_must_have_a_complete_frame(self):
        with tempfile.TemporaryDirectory() as directory:
            frame = Path(directory) / "frame.ppm"
            frame.write_bytes(b"P6\n8 1\n255\n" + b"\x00" * 24)
            self.assertFalse(VM.ppm_state(frame)[1])
            frame.write_bytes(b"P6\n8 1\n255\n" + b"\x00" * 21 + b"\xff" * 3)
            self.assertTrue(VM.ppm_state(frame)[1])
            frame.write_bytes(b"P6\n8 1\n255\n" + b"\xff")
            with self.assertRaises(RuntimeError):
                VM.ppm_state(frame)

    def test_qmp_ignores_async_event_and_keeps_the_matching_reply(self):
        input_r, input_w = os.pipe()
        output_r, output_w = os.pipe()

        def respond():
            with os.fdopen(input_r, "rb") as reader, os.fdopen(output_w, "wb", buffering=0) as writer:
                writer.write(b'{"QMP":{"version":{}}}\r\n')
                for _ in range(2):
                    request = json.loads(reader.readline())
                    writer.write(b'{"event":"RESET"}\r\n')
                    reply = {"return": request["execute"], "id": request["id"]}
                    writer.write(json.dumps(reply).encode() + b"\r\n")

        worker = threading.Thread(target=respond, daemon=True)
        worker.start()
        with os.fdopen(output_r, "rb") as reader, os.fdopen(input_w, "wb") as writer:
            with VM.Qmp(reader, writer) as qmp:
                self.assertEqual(qmp.request("query-status"), "query-status")
        worker.join(timeout=2)
        self.assertFalse(worker.is_alive())

    def test_escape_comma_for_qemu_drive_values(self):
        self.assertEqual(VM.qemu_file(Path("/tmp/a,b.iso")), "/tmp/a,,b.iso")


if __name__ == "__main__":
    unittest.main()
