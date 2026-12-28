import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
sys.path.insert(0,str(Path(__file__).parents[1]))
import variants


class VariantsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.project = self.base/"project"
        self.decoded = self.project/"decoded"
        self.decoded.mkdir(parents=True)
        (self.project/"original.apk").write_bytes(b"fixture")
        (self.project/"project.json").write_text(json.dumps({"version":1,"originalSha256":hashlib.sha256(b"fixture").hexdigest()}))
        self.manifest = self.decoded/"AndroidManifest.xml"
        self.manifest.write_text('<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.example.own"><application android:label="Original"><activity android:name=".Main" android:exported="true"/><service android:name="Worker" android:exported="false"/></application></manifest>')

    def tearDown(self):self.tmp.cleanup()

    def write(self, name, data):
        file=self.decoded/name
        file.parent.mkdir(parents=True,exist_ok=True)
        file.write_text(data)

    def test_preview_clone_and_label(self):
        self.assertEqual(variants.inspect(self.project)["package"],"com.example.own")
        source=self.manifest.read_bytes()
        changes={"package":"com.example.variant","label":"My Variant"}
        preview=variants.create(self.project,**changes)
        self.assertTrue(preview["dryRun"])
        self.assertEqual(self.manifest.read_bytes(),source)
        target=self.base/"variant"
        report=variants.create(self.project,target,**changes)
        self.assertTrue(report["originalPreserved"])
        xml=ET.parse(target/"decoded/AndroidManifest.xml").getroot()
        self.assertEqual(xml.get("package"),"com.example.variant")
        app=xml.find("application")
        self.assertEqual(app.get(variants.A+"label"),"My Variant")
        self.assertEqual(app.find("activity").get(variants.A+"name"),"com.example.own.Main")
        self.assertEqual(app.find("activity").get(variants.A+"exported"),"true")
        self.assertEqual(app.find("service").get(variants.A+"name"),"com.example.own.Worker")
        self.assertEqual(app.find("service").get(variants.A+"exported"),"false")
        self.assertEqual(self.manifest.read_bytes(),source)
        with self.assertRaises(ValueError):variants.create(self.project,target,**changes)

    def test_reject_package_coupling(self):
        self.manifest.write_text(self.manifest.read_text().replace("</application>",'<provider android:name=".P" android:authorities="com.example.own.files"/></application>'))
        with self.assertRaisesRegex(ValueError,"simple manifest"):
            variants.create(self.project,package="com.example.variant")
        # Label-only editing is unrelated to provider authority.
        self.assertEqual(variants.create(self.project,label="New")["labelAfter"],"New")
        with self.assertRaises(ValueError):variants.create(self.project,label="@string/name")

    def test_slim_preserves_fallbacks_and_original(self):
        self.write("res/values/strings.xml",'<resources><string name="title">Title</string></resources>')
        self.write("res/values-id/strings.xml",'<resources><string name="title">Judul</string></resources>')
        self.write("res/drawable/icon.xml","base")
        self.write("res/drawable-hdpi/icon.xml","density")
        for abi in ("arm64-v8a","x86_64"):
            self.write(f"lib/{abi}/libtest.so","fixture")
        target=self.base/"slim"
        report=variants.create(self.project,target,remove_locales=["values-id"],remove_densities=["drawable-hdpi"],keep_abis=["arm64-v8a"])
        self.assertEqual(report["removedFiles"],3)
        for path in ("res/values-id","res/drawable-hdpi","lib/x86_64"):
            self.assertTrue((self.decoded/path).exists())
            self.assertFalse((target/"decoded"/path).exists())
        self.assertTrue((target/"decoded/lib/arm64-v8a/libtest.so").exists())
        self.assertTrue((target/"decoded/res/values/strings.xml").exists())

    def test_reject_missing_fallback(self):
        self.write("res/values-id/strings.xml",'<resources><string name="title">Judul</string></resources>')
        self.write("res/drawable-hdpi/icon.xml","density")
        self.write("lib/arm64-v8a/libtest.so","fixture")
        self.write("lib/x86_64/libdifferent.so","fixture")
        for opts in ({"remove_locales":["values-id"]},{"remove_densities":["drawable-hdpi"]},
                     {"keep_abis":["arm64-v8a"]},{"remove_locales":["../values"]}):
            with self.assertRaises(ValueError):variants.create(self.project,**opts)

if __name__=="__main__":unittest.main()
