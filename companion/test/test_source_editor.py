"""Developer-owned synthetic code and UI resource fixtures."""
import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

sys.path.insert(0,str(Path(__file__).parents[1]))
from source_editor import open_document, edit_document, list_files, validate_png


class ManualEditorTest(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory()
        self.base=Path(self.temp.name)
        self.root=self.base/"project"
        self.rel="smali/example/Widget.smali"
        self.file=self.root/"decoded"/self.rel
        self.file.parent.mkdir(parents=True)
        self.old=".class public Lexample/Widget;\n.super Ljava/lang/Object;\n.method public static count()I\n    .locals 1\n    const/4 v0, 0x1\n    return v0\n.end method\n"
        self.file.write_text(self.old)
        (self.root/"original.apk").write_bytes(b"developer fixture")
        (self.root/"project.json").write_text(json.dumps({"version":1,
            "originalSha256":hashlib.sha256(b"developer fixture").hexdigest()}))
    def tearDown(self): self.temp.cleanup()
    def test_manual_diff_variant_and_stale_hash(self):
        document=open_document(self.root,self.rel)
        replacement=self.old.replace("0x1","0x2").encode()
        preview=edit_document(self.root,self.rel,document["sha256"],replacement)
        self.assertTrue(preview["dryRun"])
        self.assertIn("+    const/4 v0, 0x2",preview["diff"])
        result=edit_document(self.root,self.rel,document["sha256"],replacement,self.base/"variant")
        self.assertTrue(result["originalPreserved"])
        self.assertEqual(self.file.read_text(),self.old)
        self.assertEqual((self.base/"variant/decoded"/self.rel).read_bytes(),replacement)
        self.file.write_text(self.old+"# change")
        with self.assertRaisesRegex(ValueError,"changed"):
            edit_document(self.root,self.rel,document["sha256"],replacement)
        self.assertEqual(list_files(self.root,"Widget")["count"],1)
    def test_resource_xml_path_allowlist_and_class_identity(self):
        relative="res/layout/main.xml"
        path=self.root/"decoded"/relative
        path.parent.mkdir(parents=True)
        path.write_text("<LinearLayout/>")
        doc=open_document(self.root,relative)
        self.assertTrue(edit_document(self.root,relative,doc["sha256"],b'<LinearLayout><TextView/></LinearLayout>')["dryRun"])
        for replacement in (b"<TextView/>",b'<!DOCTYPE a [<!ENTITY ext SYSTEM "file:///local">]><LinearLayout/>'):
            with self.assertRaises((ValueError,ET.ParseError)):
                edit_document(self.root,relative,doc["sha256"],replacement)
        for bad in ("../original.apk","AndroidManifest.xml","res/xml/network_security_config.xml"):
            with self.assertRaises(ValueError):
                open_document(self.root,bad)
        doc=open_document(self.root,self.rel)
        with self.assertRaisesRegex(ValueError,"descriptor"):
            edit_document(self.root,self.rel,doc["sha256"],self.old.replace("Widget","Other").encode())
        with self.assertRaises(ValueError):
            validate_png(b"not png")
