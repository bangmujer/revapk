"""Explicit local media export and OCR for owned inputs; no execution of APKs."""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import struct
import subprocess
import tempfile
import zipfile

MAX_MEDIA = 8 * 1024 * 1024
MAX_PNG = 2 * 1024 * 1024
MEDIA = re.compile(r"\.(png|jpe?g|webp|gif|wav|ogg|mp3|m4a|mp4|webm)$", re.I)
PRIVATE = re.compile(r"(credential|private[_-]?key|secret|password|keystore|\.env)(?:[./_-]|$)", re.I)

def export_media(apk: Path, entry: str, output: Path) -> dict:
    path = PurePosixPath(entry)
    extension = MEDIA.search(entry)
    if (not extension or path.is_absolute() or ".." in path.parts or
        "\\" in entry or ":" in entry or PRIVATE.search(entry) or
        not entry.startswith(("assets/", "res/raw/", "res/drawable", "res/mipmap"))):
        raise ValueError("Unsupported media entry")
    if output.suffix.lower() != "." + extension.group(1).lower():
        raise ValueError("Output extension must match selected media")
    with zipfile.ZipFile(apk) as archive:
        entries = archive.infolist()
        if len(entries)>30000:
            raise ValueError("Archive entry limit")
        matches = [info for info in entries if info.filename == entry]
        if len(matches)!=1:
            raise ValueError("Missing or ambiguous media entry")
        info = matches[0]
        if (info.is_dir() or info.flag_bits & 1 or not 0 < info.file_size <= MAX_MEDIA or
            info.compress_size>MAX_MEDIA or (info.external_attr>>28)==10):
            raise ValueError("Unsupported media size/type")
        with archive.open(info) as source:
            data = source.read(MAX_MEDIA+1)
        if len(data)!=info.file_size:
            raise ValueError("Media size mismatch")
    with output.open("xb") as f:
        f.write(data)
    return {"entry":entry,"output":str(output),"sha256":hashlib.sha256(data).hexdigest(),
            "size":len(data),"formatVerified":False}

def _png(data: bytes) -> None:
    if len(data)<33 or data[:8]!=b"\x89PNG\r\n\x1a\n" or data[12:16]!=b"IHDR" or data[8:12]!=b"\0\0\0\r":
        raise ValueError("Only PNG supported for OCR")
    width,height=struct.unpack(">II",data[16:24])
    if not 1<=width<=4096 or not 1<=height<=4096 or width*height>8_000_000:
        raise ValueError("PNG dimensions exceed limit")

def ocr_png(image: Path, output: Path, language: str="eng", *, executable: str|None=None) -> dict:
    if not re.fullmatch(r"[a-z]{3}(\+[a-z]{3}){0,2}",language):
        raise ValueError("Use installed three-letter OCR languages")
    tool = executable or os.environ.get("REVAPK_TESSERACT")
    if not tool or not Path(tool).is_absolute() or not os.access(tool,os.X_OK):
        raise ValueError("Set REVAPK_TESSERACT to a trusted local absolute executable")
    if output.exists() or output.suffix.lower()!=".txt":
        raise ValueError("Output must be a new .txt file")
    with image.open("rb") as source:
        data=source.read(MAX_PNG+1)
    if len(data)>MAX_PNG: raise ValueError("PNG size exceeds limit")
    _png(data)
    with tempfile.TemporaryDirectory(prefix="revapk-ocr-") as temp:
        root=Path(temp); copied=root/"input.png"; copied.write_bytes(data)
        report=root/"result"
        # No shell, model downloads, network calls, or user-supplied options.
        result=subprocess.run([tool,str(copied),str(report),"-l",language,"--psm","6"],
            cwd=root,stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,
            timeout=30,check=False)
        if result.returncode!=0: raise ValueError("Tesseract failed; verify PNG and installed language")
        with (root/"result.txt").open("rb") as stream: text=stream.read(256*1024+1)
        if len(text)>256*1024: raise ValueError("OCR output exceeds limit")
        text.decode("utf-8")
        with output.open("xb") as stream: stream.write(text)
    return {"output":str(output),"imageSha256":hashlib.sha256(data).hexdigest(),
        "textBytes":len(text),"language":language,"engine":"Tesseract"}

def main() -> None:
    parser=argparse.ArgumentParser(description=__doc__)
    sub=parser.add_subparsers(dest="command",required=True)
    exp=sub.add_parser("export");exp.add_argument("apk",type=Path);exp.add_argument("entry");exp.add_argument("output",type=Path)
    ocr=sub.add_parser("ocr");ocr.add_argument("image",type=Path);ocr.add_argument("output",type=Path);ocr.add_argument("--language",default="eng")
    args=parser.parse_args()
    if args.command=="export": result=export_media(args.apk,args.entry,args.output)
    else: result=ocr_png(args.image,args.output,args.language)
    print(json.dumps(result,indent=2))

if __name__=="__main__":
    main()
