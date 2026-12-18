import importlib.util
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("inventory", ROOT / "scripts/package-inventory.py")
tool = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(tool)


class PackageInventoryTests(unittest.TestCase):
    def test_reports_original_source_and_ignores_uninstalled_records(self):
        data = '''Package: example-data
Status: install ok installed
Architecture: all
Version: 1.2-1+b1
Source: example (1.2-1)
Description: An example
 Package: This continuation is not a field.

Package: absent
Status: deinstall ok config-files
'''
        self.assertEqual(list(tool.inventory(data)), [
            ("example-data", "1.2-1+b1", "all", "example", "1.2-1"),
        ])
