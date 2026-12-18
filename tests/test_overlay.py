import importlib.util
import pathlib
import tempfile
import unittest

SPEC = importlib.util.spec_from_file_location(
    "prepare_overlay", pathlib.Path(__file__).resolve().parents[1] / "scripts/prepare-overlay.py"
)
overlay = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(overlay)


class OverlayTests(unittest.TestCase):
    def test_preserves_base_and_adds_test_menu(self):
        source = """set timeout=5
menuentry "Try or Install Kubuntu" {
    linux /casper/vmlinuz quiet splash ---
    initrd /casper/initrd
}
menuentry "Boot from next volume" {
    exit 1
}
"""
        result = overlay.patch_grub(source)
        self.assertIn("set timeout=25", result)
        self.assertIn("Try or Install Ferrivex OS", result)
        self.assertEqual(result.count("layerfs-path=filesystem.ferrivex.squashfs"), 2)
        self.assertEqual(result.count("ferrivex.smoke=1"), 1)
        self.assertIn('menuentry "Boot from next volume"', result)

    def test_unknown_layout_fails_closed(self):
        with self.assertRaises(ValueError):
            overlay.patch_grub("linux /casper/vmlinuz layerfs-path=somewhere.squashfs")

    def test_manifest_replaces_changed_entries(self):
        with tempfile.TemporaryDirectory() as temp:
            grub = pathlib.Path(temp) / "grub.cfg"
            grub.write_bytes(b"abc")
            source = "0" * 32 + "  ./boot/grub/grub.cfg\n" + "1" * 32 + "  ./unchanged\n"
            result = overlay.update_manifest(source, {"boot/grub/grub.cfg": grub})
            self.assertIn("900150983cd24fb0d6963f7d28e17f72  ./boot/grub/grub.cfg", result)
            self.assertIn("1" * 32 + "  ./unchanged", result)
            self.assertEqual(result.count("./boot/grub/grub.cfg"), 1)
