import importlib.util
import pathlib
import unittest

HOME = pathlib.Path(__file__).resolve().parents[1]


def load(name, filename):
    spec = importlib.util.spec_from_file_location(name, HOME / "scripts" / filename)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


identity = load("identity", "prepare-identity.py")
overlay = load("overlay", "prepare-overlay.py")


class IdentityTests(unittest.TestCase):
    def setUp(self):
        self.settings = "instances:\n- id: logs\n\n  - unpackfs\n  - bootloader\nbranding: kubuntu\n"
        self.partition = 'defaultFileSystemType: "ext4"\navailableFileSystemTypes: ["ext4","btrfs","xfs"]\ninitialSwapChoice: file\n'

    def test_installer_preserves_engine_and_sets_branded_defaults(self):
        settings, partition = identity.configure(self.settings, self.partition)
        self.assertIn("branding: ferrivex", settings)
        self.assertIn("  - unpackfs\n  - shellprocess@ferrivex_profile\n  - bootloader", settings)
        self.assertIn('defaultFileSystemType: "btrfs"', partition)
        self.assertIn("initialSwapChoice: none", partition)

    def test_refuses_unreviewed_upstream_partitioner_changes(self):
        with self.assertRaises(ValueError):
            identity.configure(self.settings, self.partition.replace('"btrfs",', ""))

    def test_branded_grub_hides_vendor_oem_and_splash(self):
        source = '''set timeout=30
menuentry "Try or Install Kubuntu" {
    linux /casper/vmlinuz --- quiet splash
    initrd /casper/initrd
}
menuentry "Kubuntu (safe graphics)" {
    linux /casper/vmlinuz nomodeset --- quiet splash
    initrd /casper/initrd
}
menuentry "OEM install (for manufacturers)" {
    linux /casper/vmlinuz --- quiet splash oem-config/enable=true
    initrd /casper/initrd
}
grub_platform
'''
        result = overlay.patch_grub(source, identity=True)
        self.assertIn("Try or Install Ferrivex OS", result)
        self.assertIn("Ferrivex OS (safe graphics)", result)
        self.assertIn("plymouth.enable=0", result)
        self.assertNotIn("Kubuntu", result)
        self.assertNotIn("OEM install", result)
        self.assertNotIn("grub_platform", result)
