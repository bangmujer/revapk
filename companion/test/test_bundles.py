import io
import os
from pathlib import Path
import sys
import tempfile
import unittest
import zipfile

sys.path.insert(0,str(Path(__file__).parents[1]))
import bundles


class BundleTest(unittest.TestCase):
    def test_convert_uses_own_key_validates_and_never_overwrites(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "app.aab"
            with zipfile.ZipFile(source, "w") as z:
                z.writestr("BundleConfig.pb", b"fixture")
                z.writestr("base/manifest/AndroidManifest.xml", b"fixture")
            apk = io.BytesIO()
            with zipfile.ZipFile(apk, "w") as z:
                z.writestr("AndroidManifest.xml", b"fixture")
            key = root / "own.jks"
            key.write_bytes(b"synthetic")
            target = root / "output.apk"
            calls = []
            def runner(args):
                calls.append(args)
                self.assertNotIn("test-secret", " ".join(args))
                if args[1] == "build-apks":
                    password = Path(next(a.split("file:",1)[1] for a in args if a.startswith("--ks-pass=")))
                    self.assertEqual(password.read_text(), "test-secret\n")
                    self.assertEqual(password.stat().st_mode & 0o777, 0o600)
                    output = next(a.split("=",1)[1] for a in args if a.startswith("--output="))
                    with zipfile.ZipFile(output,"w") as z:
                        z.writestr("universal.apk", apk.getvalue())
            options = dict(bundletool=sys.executable, apksigner=sys.executable,
                           env={"REVAPK_KS_PASS":"test-secret"}, runner=runner)
            result=bundles.convert(source,target,key,"fixture",**options)
            self.assertTrue(result["verified"])
            self.assertEqual(target.read_bytes(),apk.getvalue())
            self.assertEqual([c[1] for c in calls],["build-apks","verify"])
            self.assertFalse(any(root.glob(".revapk-bundle-*")))
            with self.assertRaises(ValueError):
                bundles.convert(source,target,key,"fixture",**options)

    def test_reject_traversal_and_split_only(self):
        with tempfile.TemporaryDirectory() as directory:
            root=Path(directory)
            archive=root/"test.apks"
            with zipfile.ZipFile(archive,"w") as z:
                z.writestr("../outside", b"fixture")
            with self.assertRaises(ValueError):
                bundles.inspect_bundle(archive)
            with zipfile.ZipFile(archive,"w") as z:
                z.writestr("splits/base-master.apk", b"fixture")
            self.assertFalse(bundles.inspect_bundle(archive)["universalAvailable"])
            with self.assertRaises(ValueError):
                bundles.extract_universal(archive,root/"new.apk")


if __name__=="__main__":
    unittest.main()
