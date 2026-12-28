import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest
import zipfile

sys.path.insert(0,str(Path(__file__).parents[1]))
from portable_project import export_project,import_project

class PortableProjectTest(unittest.TestCase):
    def test_roundtrip_and_tampering(self):
        with tempfile.TemporaryDirectory() as directory:
            base=Path(directory);project=base/"source";decoded=project/"decoded";decoded.mkdir(parents=True)
            (decoded/"AndroidManifest.xml").write_text("<manifest/>")
            (project/"original.apk").write_bytes(b"fixture")
            (project/"project.json").write_text(json.dumps({"version":1,"originalSha256":hashlib.sha256(b"fixture").hexdigest()}))
            (project/"private.jks").write_bytes(b"never archived")
            archive=base/"project.zip"
            export_project(project,archive)
            with zipfile.ZipFile(archive) as z:
                self.assertNotIn("private.jks",z.namelist())
            result=import_project(archive,base/"copy")
            self.assertTrue(result["hashesVerified"])
            self.assertEqual((base/"copy/decoded/AndroidManifest.xml").read_text(),"<manifest/>")
            bad=base/"bad.zip"
            with zipfile.ZipFile(archive) as before,zipfile.ZipFile(bad,"w") as after:
                for name in before.namelist():
                    data=before.read(name)
                    if name=="decoded/AndroidManifest.xml":data=b"<altered />"
                    after.writestr(name,data)
            with self.assertRaises(ValueError):import_project(bad,base/"rejected")
            self.assertFalse((base/"rejected").exists())
            with zipfile.ZipFile(bad,"w") as z:z.writestr("../outside",b"bad")
            with self.assertRaises(ValueError):import_project(bad,base/"rejected")
            self.assertFalse((base/"outside").exists())
