import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0,str(Path(__file__).parents[1]))
from batch_profiles import batch_variant


class BatchProfilesTest(unittest.TestCase):
    def test_batch_is_dry_run_or_all_new_variants(self):
        with tempfile.TemporaryDirectory() as directory:
            root=Path(directory)
            projects=[]
            for name in ("one","two"):
                project=root/name
                resources=project/"decoded/res/values"
                resources.mkdir(parents=True)
                (resources/"strings.xml").write_text('<resources><string name="label">Before</string></resources>')
                (project/"original.apk").write_bytes(b"fixture")
                (project/"project.json").write_text(json.dumps({"version":1,
                    "originalSha256":hashlib.sha256(b"fixture").hexdigest()}))
                projects.append(project)
            profile={"version":1,"edits":[{"type":"string","name":"label","value":"After"}]}
            self.assertTrue(batch_variant(projects,profile)["dryRun"])
            result=batch_variant(projects,profile,root/"results")
            self.assertEqual(len(result["variants"]),2)
            for path in result["variants"]:
                self.assertIn("After",(Path(path)/"decoded/res/values/strings.xml").read_text())
            self.assertIn("Before",(projects[0]/"decoded/res/values/strings.xml").read_text())
            (projects[1]/"decoded/res/values/strings.xml").write_text("<resources/>")
            with self.assertRaises(ValueError):
                batch_variant(projects,profile,root/"failed")
            self.assertFalse((root/"failed").exists())
