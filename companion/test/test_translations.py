import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
sys.path.insert(0,str(Path(__file__).parents[1]))
import translations


class TranslationTest(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.root=Path(self.tmp.name)
        self.project=self.root/"project"
        self.values=self.project/"decoded/res/values"
        self.values.mkdir(parents=True)
        (self.project/"original.apk").write_bytes(b"fixture")
        (self.project/"project.json").write_text(json.dumps({"version":1,"originalSha256":hashlib.sha256(b"fixture").hexdigest()}))
        self.strings=self.values/"strings.xml"
        self.strings.write_text('<resources><string name="hello">Hello %1$s, %2$d</string><string name="plain">Home</string><string name="skip" translatable="false">Internal</string><string name="rich"><b>Complex</b></string></resources>')
    def tearDown(self):self.tmp.cleanup()
    def test_roundtrip_and_placeholder_reorder(self):
        doc=translations.template(self.project,"values-id")
        self.assertEqual(doc["skipped"],2)
        doc["strings"][0]["translation"]="%2$d pesan, halo %1$s"
        doc["strings"][1]["translation"]="Beranda"
        report=translations.apply(self.project,doc)
        self.assertTrue(report["dryRun"])
        target=self.root/"localized"
        translations.apply(self.project,doc,target)
        tree=ET.parse(target/"decoded/res/values-id/strings.xml")
        self.assertEqual(tree.getroot()[0].text,"%2$d pesan, halo %1$s")
        self.assertFalse((self.project/"decoded/res/values-id").exists())
    def test_missing_placeholder_and_stale_source(self):
        doc=translations.template(self.project,"values-id")
        doc["strings"][0]["translation"]="Halo"
        with self.assertRaisesRegex(ValueError,"placeholders"):translations.apply(self.project,doc)
        doc["strings"][0]["translation"]="Halo %1$s %2$d"
        self.strings.write_text(self.strings.read_text().replace("Hello","Hi"))
        with self.assertRaisesRegex(ValueError,"changed"):translations.apply(self.project,doc)
    def test_existing_locale_not_overwritten(self):
        doc=translations.template(self.project,"values-id")
        doc["strings"][1]["translation"]="Beranda"
        self.values.parent.joinpath("values-id").mkdir()
        with self.assertRaisesRegex(ValueError,"already exists"):translations.apply(self.project,doc)
