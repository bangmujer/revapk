import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0,str(Path(__file__).parents[1]))
from native_analysis import analyze_elf,ghidra_report

@unittest.skipUnless(shutil.which("cc") and sys.platform.startswith("linux"),"Linux C compiler required")
class NativeAnalysisTest(unittest.TestCase):
    def test_real_elf_and_mock_ghidra(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder);source=root/"own.c";elf=root/"libfixture.so"
            source.write_text("int revapk_fixture_add(int a, int b) { return a + b; }\n")
            subprocess.run(["cc","-shared","-fPIC",str(source),"-o",str(elf)],check=True)
            report=analyze_elf(elf)
            self.assertTrue(any(s["name"]=="revapk_fixture_add" and s["defined"] and s["type"]=="FUNC" for s in report["symbols"]))
            self.assertTrue(any(s["name"]==".dynsym" for s in report["sections"]))
            calls=[]
            def mock(args):
                calls.append(args)
                path=Path(args[args.index("-postScript")+2])
                path.write_text("REVAPK_NATIVE_REPORT_V1\nFixture\nREVAPK_REPORT_END\n")
            output=root/"report.txt"
            result=ghidra_report(elf,output,headless=sys.executable,functions=3,runner=mock)
            self.assertEqual(result["maxFunctions"],3)
            self.assertIn("-deleteProject",calls[0])
            self.assertTrue(output.exists())
            with self.assertRaises(ValueError):
                ghidra_report(elf,output,headless=sys.executable,runner=mock)
            broken=root/"bad.so";broken.write_bytes(elf.read_bytes()[:60])
            with self.assertRaises(ValueError):analyze_elf(broken)
