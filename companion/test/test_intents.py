import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).parents[1]))
import intents


class IntentTest(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.root=Path(self.tmp.name)
        self.project=self.root/"project";(self.project/"decoded").mkdir(parents=True)
        (self.project/"original.apk").write_bytes(b"fixture")
        (self.project/"project.json").write_text(json.dumps({"version":1,"originalSha256":hashlib.sha256(b"fixture").hexdigest()}))
        (self.project/"decoded/AndroidManifest.xml").write_text('''<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.example.debug"><application><activity android:name=".Main" android:exported="true"><intent-filter android:autoVerify="true"><action android:name="android.intent.action.VIEW"/><category android:name="android.intent.category.BROWSABLE"/><data android:scheme="https" android:host="example.test" android:pathPrefix="/demo"/></intent-filter></activity></application></manifest>''')
        self.tool=self.root/"adb";self.tool.write_text("#!/bin/sh\n");self.tool.chmod(0o700)
        self.calls=[]
    def tearDown(self):self.tmp.cleanup()
    def run_mock(self,args):
        self.calls.append(args)
        if args[-1]=="ro.kernel.qemu":return "1"
        if "dumpsys" in args:return "pkgFlags=[ DEBUGGABLE ]"
        self.assertEqual(args[-2:],["-p","com.example.debug"])
        return "Status: ok\n"
    def test_static_filter(self):
        report=intents.inventory(self.project)
        row=report["filters"][0]
        self.assertEqual(row["component"],"com.example.debug.Main")
        self.assertTrue(row["deepLinkCandidate"])
        self.assertEqual(row["data"][0]["host"],"example.test")
    def test_scoped_debug_launch(self):
        with patch.dict(os.environ,{},clear=True):
            result=intents.test_link("emulator-5554","com.example.debug","https://example.test/demo",adb=str(self.tool),confirmed=True,run=self.run_mock)
        self.assertTrue(result["launchConfirmed"])
        self.assertEqual(len(self.calls),3)
    def test_reject_malformed_and_unconfirmed(self):
        for uri in ("https://example.test/demo?token=x","intent://example.test/demo","https://example.test/a;id","https://user@example.test"):
            with self.assertRaises(ValueError):intents.test_link("emulator-5554","com.example.debug",uri,adb=str(self.tool),confirmed=True,run=self.run_mock)
        with self.assertRaises(ValueError):intents.test_link("emulator-5554","com.example.debug","https://example.test",adb=str(self.tool),run=self.run_mock)
        self.assertEqual(self.calls,[])
