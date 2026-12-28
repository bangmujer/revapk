"""Offline, hash-verified RevAPK project archive for own authorized projects.

The archive can contain private decoded source. It is local only; no sharing,
network transport, key file or account information is included automatically.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path,PurePosixPath
import shutil
import stat
import tempfile
import zipfile

from resources import validate_project

MAX_FILES=30000
MAX_TOTAL=1024**3
MAX_MANIFEST=8*1024*1024
INVENTORY="revapk-inventory.json"
ROOT_FILES={"original.apk","project.json","sdk-variant.json","resource-variant.json","manual-edit.json"}


def allowed(name:str)->bool:
    parts=name.split("/")
    if not name or len(name)>512 or any(p in ("",".","..") or p.endswith(("."," ")) or ":" in p or "\\" in p or any(ord(c)<32 for c in p) for p in parts):
        return False
    if len(parts)==1:return name in ROOT_FILES
    # Only project data, not the operator's arbitrary home directory.
    return parts[0] in ("decoded","java")


def copy_hash(src,dst,limit):
    digest=hashlib.sha256()
    total=0
    while chunk:=src.read(1024*1024):
        total+=len(chunk)
        if total>limit:raise ValueError("Project archive size exceeds limit")
        digest.update(chunk);dst.write(chunk)
    return total,digest.hexdigest()


def publish_file(src:Path,dest:Path):
    try:os.link(src,dest)
    except FileExistsError:raise
    except OSError:
        with dest.open("xb") as target:
            try:
                with src.open("rb") as source:shutil.copyfileobj(source,target)
            except BaseException:
                target.close();dest.unlink(missing_ok=True);raise


def export_project(project:Path,output:Path)->dict:
    root=project.resolve(strict=True);validate_project(root)
    dest=output.resolve()
    if dest.exists() or dest.is_relative_to(root) or not dest.name.lower().endswith(".zip"):
        raise ValueError("Choose a new .zip outside the project")
    candidates=[];keys=set()
    for path in sorted(root.rglob("*")):
        if not path.is_file():continue
        name=path.relative_to(root).as_posix()
        if not allowed(name):continue
        folded=name.casefold()
        if folded in keys:raise ValueError("Case-colliding project path")
        keys.add(folded);candidates.append((name,path))
    if len(candidates)>MAX_FILES:raise ValueError("Project file count exceeds limit")
    if not {"original.apk","project.json"}.issubset(dict(candidates)):raise ValueError("Incomplete project")
    expected=json.loads((root/"project.json").read_text())["originalSha256"]
    with tempfile.TemporaryDirectory(prefix=".revapk-export-",dir=dest.parent) as stage:
        temp=Path(stage)/"project.zip"
        entries={};total=0
        with zipfile.ZipFile(temp,"w",compression=zipfile.ZIP_DEFLATED,compresslevel=3,allowZip64=False) as archive:
            for name,path in candidates:
                with path.open("rb") as src,archive.open(name,"w") as target:
                    count,digest=copy_hash(src,target,MAX_TOTAL-total)
                total+=count
                entries[name]={"sha256":digest,"bytes":count}
            if entries["original.apk"]["sha256"]!=expected:
                raise ValueError("Original APK changed while exporting")
            manifest=json.dumps({"format":"revapk-project-v1","files":entries},sort_keys=True).encode()
            if len(manifest)>MAX_MANIFEST:raise ValueError("Inventory exceeds size bound")
            archive.writestr(INVENTORY,manifest)
        publish_file(temp,dest)
    return {"archive":str(dest),"files":len(entries),"bytes":total,
            "warning":"Contains local project source. Review before sharing; hashes are integrity checks, not publisher authenticity."}


def import_project(archive_path:Path,output:Path)->dict:
    src=archive_path.resolve(strict=True);dest=output.resolve()
    if dest.exists() or src.stat().st_size>MAX_TOTAL+16*1024*1024:
        raise ValueError("Choose new output and bounded project archive")
    with tempfile.TemporaryDirectory(prefix=".revapk-import-",dir=dest.parent) as stage:
        target=Path(stage)/"project";target.mkdir();(target/"decoded").mkdir()
        with zipfile.ZipFile(src) as archive:
            infos=archive.infolist();index={};keys=set();total=0
            if len(infos)>MAX_FILES+1:raise ValueError("Archive file count exceeds limit")
            for entry in infos:
                name=entry.filename
                mode=entry.external_attr>>16
                if (entry.is_dir() or entry.flag_bits&1 or stat.S_ISLNK(mode) or
                    entry.compress_type not in (zipfile.ZIP_STORED,zipfile.ZIP_DEFLATED) or
                    name.casefold() in keys or (name!=INVENTORY and not allowed(name))):
                    raise ValueError("Unsafe or unsupported project archive entry")
                keys.add(name.casefold());index[name]=entry
                total+=entry.file_size
                if total>MAX_TOTAL+MAX_MANIFEST:raise ValueError("Expanded archive size exceeds limit")
            manifest=index.pop(INVENTORY,None)
            if manifest is None or manifest.file_size>MAX_MANIFEST:raise ValueError("Missing or oversized inventory")
            doc=json.loads(archive.read(manifest))
            entries=doc.get("files")
            if doc.get("format")!="revapk-project-v1" or not isinstance(entries,dict) or entries.keys()!=index.keys():
                raise ValueError("Archive inventory mismatch")
            total=0
            for name,entry in index.items():
                expected=entries[name]
                if not isinstance(expected,dict) or expected.get("bytes")!=entry.file_size:
                    raise ValueError("Entry size mismatch")
                path=target.joinpath(*PurePosixPath(name).parts)
                path.parent.mkdir(parents=True,exist_ok=True)
                with archive.open(entry) as data,path.open("xb") as output_file:
                    count,digest=copy_hash(data,output_file,min(entry.file_size,MAX_TOTAL-total))
                if count!=entry.file_size or digest!=expected.get("sha256"):
                    raise ValueError("Archive content hash mismatch")
                total+=count
        validate_project(target)
        if dest.exists():raise ValueError("Destination exists")
        os.rename(target,dest)
    return {"project":str(dest),"files":len(entries),"hashesVerified":True,
            "warning":"Integrity only. Review all imported source and files before using a build tool."}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command",choices=("export","import"))
    parser.add_argument("source",type=Path);parser.add_argument("output",type=Path)
    args=parser.parse_args()
    try:
        result=export_project(args.source,args.output) if args.command=="export" else import_project(args.source,args.output)
        print(json.dumps(result,indent=2))
    except (OSError,ValueError,zipfile.BadZipFile,KeyError,TypeError) as error:
        parser.exit(1,f"Project archive rejected: {error}\n")
if __name__=="__main__":main()
