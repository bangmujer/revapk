"""Tests use synthetic decoded source and owned-fixture metadata only."""
import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).parents[1]))
import project_tools as tools


class ProjectToolsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.project = self.base / "project"
        self.decoded = self.project / "decoded"
        self.decoded.mkdir(parents=True)
        (self.project / "original.apk").write_bytes(b"fixture")
        (self.project / "project.json").write_text(json.dumps({
            "version": 1, "originalSha256": hashlib.sha256(b"fixture").hexdigest()}))
        self.yaml = self.decoded / "apktool.yml"
        self.yaml.write_text("version: 2\nsdkInfo:\n  minSdkVersion: '24'\n  targetSdkVersion: '34'\nversionInfo:\n  versionCode: '1'\n")
        self.xml = self.decoded / "AndroidManifest.xml"
        self.xml.write_text('<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="example.test"><uses-sdk android:minSdkVersion="24" android:targetSdkVersion="34"/><application android:label="Test"/></manifest>')

    def tearDown(self):
        self.tmp.cleanup()

    def test_sdk_preview_and_variant(self):
        report = tools.edit_sdk(self.project, {"minSdkVersion": 26, "targetSdkVersion": 36})
        self.assertTrue(report["dryRun"])
        self.assertEqual(report["before"]["targetSdkVersion"], 34)
        result = tools.edit_sdk(self.project, {"minSdkVersion": 26, "targetSdkVersion": 36}, self.base / "variant")
        self.assertTrue(result["originalPreserved"])
        self.assertIn("targetSdkVersion: '34'", self.yaml.read_text())
        variant = self.base / "variant"
        self.assertIn("targetSdkVersion: '36'", (variant / "decoded/apktool.yml").read_text())
        self.assertIn('targetSdkVersion="36"', (variant / "decoded/AndroidManifest.xml").read_text())
        self.assertIn("versionInfo:\n  versionCode: '1'", (variant / "decoded/apktool.yml").read_text())
        self.assertEqual(tools.project_diff(self.project, variant)["changed"], ["AndroidManifest.xml", "apktool.yml"])

    def test_reject_unsafe_or_ambiguous_profile(self):
        for changes in ({"targetSdkVersion": 30}, {"minSdkVersion": 40},
                        {"maxSdkVersion": 30}, {"debuggable": True}, {"minSdkVersion": True}):
            with self.assertRaises(ValueError):
                tools.edit_sdk(self.project, changes)
        with self.assertRaises(ValueError):
            tools.edit_sdk(self.project, {"targetSdkVersion": 35}, self.project / "inside")
        self.yaml.write_text("sdkInfo:\n  minSdkVersion: '24'\n  targetSdkVersion: '35'\n")
        with self.assertRaisesRegex(ValueError, "Conflicting"):
            tools.edit_sdk(self.project, {"targetSdkVersion": 36})

    def test_apktool_manifest_without_uses_sdk(self):
        self.xml.write_text('<manifest package="example.test"><application/></manifest>')
        report = tools.edit_sdk(self.project, {"targetSdkVersion": 36})
        self.assertEqual(report["changedFiles"], ["decoded/apktool.yml"])

    def test_direct_invoke_graph_and_mapping(self):
        directory = self.decoded / "smali_classes2/com/example"
        directory.mkdir(parents=True)
        (directory / "Test.smali").write_text(""".class public La/b;
.super Ljava/lang/Object;
.method public static run()V
    .locals 1
    const/4 v0, 0x0
    if-eqz v0, :done
    invoke-static {}, La/b;->helper()V
    :done
    return-void
.end method
.method public static helper()V
    .locals 0
    invoke-static {}, Ljava/lang/System;->gc()V
    return-void
.end method
""")
        mapping = self.base / "mapping.txt"
        mapping.write_text("com.example.Test -> a.b:\n    void run() -> a\n")
        report = tools.structure(self.project, mapping)
        self.assertEqual(report["classes"][0]["originalName"], "com.example.Test")
        self.assertEqual(len(report["methods"]), 2)
        self.assertEqual(len(report["invokeSites"]), 2)
        self.assertTrue(report["invokeSites"][0]["declarationPresent"])
        self.assertFalse(report["invokeSites"][1]["declarationPresent"])
        self.assertEqual(report["methods"][0]["branches"][0]["targetLine"], 8)
        self.assertFalse(report["partial"])
        (directory / "Broken.smali").write_text(".class public La/c;\n.method public run()V")
        self.assertTrue(tools.structure(self.project)["partial"])


if __name__ == "__main__":
    unittest.main()
