import io
import os
from pathlib import Path
import sys
import tempfile
import unittest
import zipfile
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).parents[1]))
import splits


def apk(kind):
    data=io.BytesIO()
    with zipfile.ZipFile(data,"w") as archive:
        archive.writestr("AndroidManifest.xml",kind)
    return data.getvalue()


class SplitsTest(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.root=Path(self.tmp.name)
        self.source=self.root/"set.apks"
        self.tool=self.root/"tool"
        self.tool.write_text("#!/bin/sh\n")
        self.tool.chmod(0o700)
        self.calls=[]
        self.installed=False
        self.write()
    def tearDown(self):self.tmp.cleanup()

    def write(self, other="config.en"):
        with zipfile.ZipFile(self.source,"w") as archive:
            archive.writestr("base.apk",apk("base"))
            archive.writestr("splits/config.apk",apk(other))
            archive.writestr("metadata.json","{}")

    def runner(self,args):
        self.calls.append(args[1:])
        if args[1:3]==["dump","badging"]:
            with zipfile.ZipFile(args[-1]) as archive:
                kind=archive.read("AndroidManifest.xml").decode()
            package="com.other.app" if kind=="mismatch" else "com.example.own"
            split="" if kind=="base" else " split='"+kind+"'"
            return "package: name='"+package+"' versionCode='1'"+split+"\n"+("application-debuggable\n" if kind=="base" else "")
        if args[1]=="verify":
            return "Signer #1 certificate SHA-256 digest: "+"a"*64+"\n"
        command=args[3:]
        if command==["shell","getprop","ro.kernel.qemu"]:return "1\n"
        if command[:4]==["shell","pm","list","packages"]:return "package:com.example.own\n" if self.installed else ""
        if command[0]=="install-multiple":
            self.installed=True
            self.assertTrue(all(Path(p).is_file() for p in command[1:]))
            return "Success\n"
        if command==["uninstall","com.example.own"]:
            self.installed=False
            return "Success\n"
        self.fail(str(args))

    def options(self):
        return dict(aapt=str(self.tool),apksigner=str(self.tool),run=self.runner)

    def test_extract_verify(self):
        self.assertEqual(len(splits.apk_entries(self.source)),2)
        target=self.root/"out"
        report=splits.export(self.source,target,**self.options())
        self.assertTrue(report["verified"])
        self.assertEqual(report["apks"][0]["split"],None)
        self.assertEqual(report["apks"][1]["split"],"config.en")
        self.assertTrue((target/"apk-set.json").exists())
        with self.assertRaises(ValueError):splits.export(self.source,target,**self.options())

    def test_mismatch_and_duplicate_base_rejected(self):
        for kind in ("mismatch","base"):
            with self.subTest(kind=kind):
                self.write(kind)
                target=self.root/"out"
                with self.assertRaises(ValueError):splits.export(self.source,target,**self.options())
                self.assertFalse(target.exists())

    def test_traversal_rejected(self):
        with zipfile.ZipFile(self.source,"a") as archive:
            archive.writestr("../bad.apk",apk("config"))
        with self.assertRaises(ValueError):splits.apk_entries(self.source)

    def test_smoke_only_empty_debug_emulator_and_cleanup(self):
        params=dict(**self.options(),adb=str(self.tool))
        with patch.dict(os.environ,{},clear=True):
            with self.assertRaises(ValueError):
                splits.smoke(self.source,"emulator-5554","com.example.own",**params)
            result=splits.smoke(self.source,"emulator-5554","com.example.own",confirmed=True,**params)
            self.assertTrue(result["cleanedUp"])
            self.assertFalse(self.installed)
            self.installed=True
            with self.assertRaisesRegex(ValueError,"already installed"):
                splits.smoke(self.source,"emulator-5554","com.example.own",confirmed=True,**params)
            self.assertTrue(self.installed)
