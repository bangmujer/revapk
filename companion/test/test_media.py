import io
import os
from pathlib import Path
import shutil
import tempfile
import unittest
import zipfile
from companion.media import export_media, ocr_png

class MediaTests(unittest.TestCase):
    def test_selected_media_only(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp); apk=root/"app.apk"
            with zipfile.ZipFile(apk,"w") as z:
                z.writestr("assets/demo.png",b"fixture")
                z.writestr("assets/secret.png",b"not selected")
            out=root/"demo.png"
            self.assertEqual(export_media(apk,"assets/demo.png",out)["size"],7)
            self.assertEqual(out.read_bytes(),b"fixture")
            with self.assertRaises(FileExistsError): export_media(apk,"assets/demo.png",out)
            with self.assertRaises(ValueError): export_media(apk,"assets/secret.png",root/"other.png")

    def test_real_ocr_when_installed(self):
        tool=shutil.which("tesseract")
        if not tool: self.skipTest("Tesseract not installed")
        try:
            from PIL import Image, ImageDraw, ImageFont
            font=ImageFont.truetype("DejaVuSans.ttf",42)
        except (ImportError,OSError): self.skipTest("Pillow fixture font unavailable")
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);image=root/"test.png";text=root/"result.txt"
            canvas=Image.new("RGB",(500,100),"white")
            ImageDraw.Draw(canvas).text((20,15),"REVAPK TEST",font=font,fill="black")
            canvas.save(image)
            ocr_png(image,text,executable=tool)
            self.assertIn("REVAPK TEST",text.read_text().strip())

if __name__=="__main__": unittest.main()
