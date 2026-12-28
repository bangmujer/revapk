"""Manual, local editor for selected decoded Smali and UI resource files.

No generated patches or app execution. A change requires the exact selected
file hash and a new variant destination. Security configuration files are not
supported; only developer-owned projects are appropriate.
"""
from __future__ import annotations

import argparse
import difflib
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import tempfile
import xml.etree.ElementTree as ET

from project_tools import parse_smali
from resources import validate_project, sha256_file

MAX_TEXT = 256 * 1024
MAX_LINES = 8000
MAX_IMAGE = 4 * 1024 * 1024
MAX_DIFF = 1024 * 1024


def kind_of(relative: str) -> str | None:
    if not isinstance(relative, str) or not relative or len(relative) > 512 or "\\" in relative:
        return None
    parts = relative.split("/")
    if any(p in ("", ".", "..") or ":" in p or any(ord(c)<32 for c in p) for p in parts):
        return None
    if re.fullmatch(r"smali(?:_classes[0-9]+)?", parts[0]) and len(parts) > 1 and parts[-1].endswith(".smali"):
        return "smali"
    if len(parts) == 3 and parts[0] == "res":
        if re.fullmatch(r"(?:layout|values|drawable|mipmap)(?:-[A-Za-z0-9+]+)*", parts[1]):
            if parts[-1].endswith(".xml"):
                return "xml"
            if parts[-1].endswith(".png") and not parts[-1].endswith(".9.png") and parts[1].startswith(("drawable", "mipmap")):
                return "png"
    return None


def resolve_file(project: Path, relative: str) -> tuple[Path, Path, str]:
    root = project.resolve(strict=True)
    validate_project(root)
    kind = kind_of(relative)
    if kind is None:
        raise ValueError("Unsupported editable path")
    file = root / "decoded" / Path(*PurePosixPath(relative).parts)
    if not file.is_file() or not file.resolve().is_relative_to(root/"decoded"):
        raise ValueError("Existing decoded file required")
    return root, file, kind


def list_files(project: Path, query: str = "") -> dict:
    root = project.resolve(strict=True)
    validate_project(root)
    items = []
    count = 0
    for entry in sorted((root/"decoded").rglob("*")):
        if not entry.is_file():
            continue
        path = entry.relative_to(root/"decoded").as_posix()
        kind = kind_of(path)
        if kind and query.lower() in path.lower():
            count += 1
            if len(items) < 2000:
                items.append({"path":path, "kind":kind, "bytes":entry.stat().st_size})
    return {"files":items, "count":count, "truncated":count>len(items)}


def text_of(data: bytes) -> str:
    if len(data) > MAX_TEXT:
        raise ValueError("Text exceeds editor limit")
    text = data.decode("utf-8")
    if not text.strip() or "\x00" in text or len(text.splitlines()) > MAX_LINES:
        raise ValueError("Empty, non-text or oversized document")
    return text


def open_document(project: Path, relative: str) -> dict:
    _, file, kind = resolve_file(project, relative)
    if kind not in ("smali", "xml") or file.stat().st_size > MAX_TEXT:
        raise ValueError("Only bounded UTF-8 text can be opened here")
    data = file.read_bytes()
    return {"path":relative, "kind":kind, "text":text_of(data),
            "sha256":hashlib.sha256(data).hexdigest()}


def xml_root(text: str) -> ET.Element:
    if re.search(r"<!\s*(?:DOCTYPE|ENTITY)", text, re.I):
        raise ValueError("External entities and document types rejected")
    return ET.fromstring(text)


def validate_png(data: bytes) -> None:
    # Bounded PNG container validation. AAPT performs final image validation.
    import struct
    import zlib
    if len(data) > MAX_IMAGE or not data.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError("Bounded PNG image required")
    pos, chunks, idat, ended = 8, 0, False, False
    while pos + 12 <= len(data):
        length = int.from_bytes(data[pos:pos+4], "big")
        tag = data[pos+4:pos+8]
        end = pos+12+length
        if end > len(data) or chunks >= 4096:
            raise ValueError("Invalid PNG chunk")
        payload = data[pos+8:pos+8+length]
        crc = int.from_bytes(data[end-4:end], "big")
        if zlib.crc32(tag+payload) & 0xffffffff != crc:
            raise ValueError("PNG CRC mismatch")
        if chunks == 0:
            if tag != b"IHDR" or length != 13:
                raise ValueError("Invalid PNG header")
            w,h = struct.unpack(">II",payload[:8])
            if not 1 <= w <= 4096 or not 1 <= h <= 4096 or w*h > 8_000_000:
                raise ValueError("PNG dimensions exceed bound")
        elif tag == b"IHDR":
            raise ValueError("Duplicate PNG header")
        if tag == b"IDAT":
            idat = True
        if tag == b"IEND":
            if length != 0 or end != len(data) or not idat:
                raise ValueError("Invalid PNG end")
            ended = True
            break
        chunks += 1
        pos = end
    if not ended:
        raise ValueError("PNG end missing")


def compare_text(before: str, after: str, path: str) -> str:
    # Avoid quadratic diff over pathological lines: bounded text and line counts,
    # use a deterministic line-wise fallback if sequence size is too large.
    a,b = before.splitlines(keepends=True),after.splitlines(keepends=True)
    if a == b:
        return ""
    if len(a)*len(b)>4_000_000:
        raise ValueError("Diff too large; edit a smaller source document")
    diff = "".join(difflib.unified_diff(a,b,fromfile="before/"+path,tofile="after/"+path,n=3))
    if len(diff.encode("utf-8")) > MAX_DIFF:
        raise ValueError("Diff output too large")
    return diff


def prepare(project: Path, relative: str, expected: str, replacement: bytes) -> tuple[Path, Path, dict]:
    root, file, kind = resolve_file(project, relative)
    if file.stat().st_size > (MAX_IMAGE if kind == "png" else MAX_TEXT):
        raise ValueError("Original file exceeds editor limit")
    old = file.read_bytes()
    oldhash = hashlib.sha256(old).hexdigest()
    if expected != oldhash:
        raise ValueError("File changed since it was opened. Reload before saving.")
    if replacement == old:
        raise ValueError("No change to save")
    report = {"path":relative,"kind":kind,"originalSha256":oldhash,
              "replacementSha256":hashlib.sha256(replacement).hexdigest(),
              "oldBytes":len(old),"newBytes":len(replacement)}
    if kind == "png":
        validate_png(replacement)
    else:
        before, after = text_of(old), text_of(replacement)
        if kind == "xml":
            if xml_root(before).tag != xml_root(after).tag:
                raise ValueError("Resource XML root element must remain unchanged")
        else:
            previous,_,_,_ = parse_smali(before,relative)
            current,_,_,_ = parse_smali(after,relative)
            if previous is None or current != previous:
                raise ValueError("Smali class descriptor must remain unchanged")
        report["diff"] = compare_text(before,after,relative)
    return root, file, report


def edit_document(project: Path, relative: str, expected: str, replacement: bytes,
                  output: Path | None = None) -> dict:
    root,file,report = prepare(project,relative,expected,replacement)
    if output is None:
        return {**report,"dryRun":True,"limitations":"Text or container checks, not a compilation or runtime verification."}
    dest = output.resolve()
    # An exclusive new directory outside the root avoids overwriting previous work.
    if dest.exists() or dest.is_relative_to(root):
        raise ValueError("Choose a new project outside the original")
    with tempfile.TemporaryDirectory(prefix=".revapk-edit-",dir=dest.parent) as staging:
        target=Path(staging)/"variant"
        shutil.copytree(root,target)
        validate_project(target)
        copy=target/file.relative_to(root)
        if sha256_file(copy)!=expected or sha256_file(file)!=expected:
            raise ValueError("Source changed during staging")
        copy.write_bytes(replacement)
        # No raw source is written to the change record.
        (target/"manual-edit.json").write_text(json.dumps({k:v for k,v in report.items() if k!="diff"},indent=2))
        validate_project(target)
        if dest.exists():
            raise ValueError("Output already exists")
        os.rename(target,dest)
    return {**report,"dryRun":False,"project":str(dest),"originalPreserved":True,
            "limits":"Rebuild and test with trusted local tools before using."}


def main() -> None:
    parser=argparse.ArgumentParser(description=__doc__)
    sub=parser.add_subparsers(dest="command",required=True)
    ls=sub.add_parser("list")
    ls.add_argument("project",type=Path);ls.add_argument("--query",default="")
    view=sub.add_parser("open")
    view.add_argument("project",type=Path);view.add_argument("path")
    edit=sub.add_parser("edit")
    edit.add_argument("project",type=Path);edit.add_argument("path")
    edit.add_argument("replacement",type=Path);edit.add_argument("--expect",required=True)
    edit.add_argument("--output",type=Path)
    args=parser.parse_args()
    try:
        if args.command=="list":
            result=list_files(args.project,args.query)
        elif args.command=="open":
            result=open_document(args.project,args.path)
        else:
            if args.replacement.stat().st_size>MAX_IMAGE:
                raise ValueError("Replacement too large")
            result=edit_document(args.project,args.path,args.expect,args.replacement.read_bytes(),args.output)
        print(json.dumps(result,indent=2,ensure_ascii=False))
    except (OSError,ValueError,ET.ParseError) as error:
        parser.exit(1,f"Editor rejected: {error}\n")


if __name__=="__main__":
    main()
