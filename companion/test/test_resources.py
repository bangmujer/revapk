"""Synthetic, authorized resource editing tests."""
import hashlib
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location("revapk_resources", Path(__file__).parents[1]/"resources.py")
resources = importlib.util.module_from_spec(spec)
spec.loader.exec_module(resources)


class ResourceTest(unittest.TestCase):
    def test_variant_and_original(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / "project"
            folder = root / "decoded/res/values"
            folder.mkdir(parents=True)
            strings = folder / "strings.xml"
            strings.write_text('<resources><string name="app_name">Sample</string></resources>')
            (root / "original.apk").write_bytes(b"synthetic")
            (root / "project.json").write_text(json.dumps({"version": 1,
                "originalSha256": hashlib.sha256(b"synthetic").hexdigest()}))
            profile={"version": 1, "edits": [{"type":"string", "name":"app_name","value":"New & Nice"}]}
            self.assertTrue(resources.create_variant(root, profile)["dryRun"])
            output = Path(temp) / "variant"
            self.assertTrue(resources.create_variant(root, profile, output)["originalPreserved"])
            self.assertIn("Sample", strings.read_text())
            self.assertIn("New &amp; Nice", (output/"decoded/res/values/strings.xml").read_text())
            with self.assertRaises(ValueError):
                resources.create_variant(root, profile, output)
            profile["edits"][0]["values"] = "../bad"
            with self.assertRaises(ValueError):
                resources.create_variant(root, profile)


if __name__ == "__main__":
    unittest.main()
