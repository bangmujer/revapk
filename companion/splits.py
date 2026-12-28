"""Inspect and export signed APK sets (APKS/APKM/XAPK) from owned builds.

No arbitrary merge or resource reconstruction. Splits are preserved intact.
The optional smoke test runs only a verified debuggable package on an empty
disposable local emulator and removes that package afterwards.
"""
from __future__ import annotations
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import zipfile

from bundles import validated_index, configured, MAX_ARCHIVE, MAX_APK
from resources import sha256_file

MAX_SPLITS = 32
PACKAGE = re.compile(r"[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+")
SPLIT = re.compile(r"[A-Za-z0-9_.-]{1,120}")


def apk_entries(source: Path):
    if source.suffix.lower() not in (".apks", ".apkm", ".xapk", ".zip") or not source.is_file() or not 0 < source.stat().st_size <= MAX_ARCHIVE:
        raise ValueError("Select a bounded APK set archive")
    with zipfile.ZipFile(source) as archive:
        index = validated_index(archive)
        entries = [name for name, info in index.items() if name.lower().endswith(".apk") and not info.is_dir()]
        if not 1 <= len(entries) <= MAX_SPLITS or any(not 0 < index[name].file_size <= MAX_APK for name in entries):
            raise ValueError("APK set must contain 1–32 bounded APK files")
        return [{"entry":name,"bytes":index[name].file_size} for name in sorted(entries)]


def command(args):
    env = dict(os.environ)
    env.pop("REVAPK_KS_PASS", None)
    env.pop("REVAPK_KEY_PASS", None)
    result = subprocess.run(args, stdin=subprocess.DEVNULL, capture_output=True,
                            timeout=120, check=True, env=env)
    if len(result.stdout) > 2*1024*1024:
        raise ValueError("Tool output exceeds limit")
    return result.stdout.decode("utf-8", errors="replace")


def info(apk: Path, aapt: str, signer: str, run=command):
    # Validate nested ZIP structure before invoking external tools.
    with zipfile.ZipFile(apk) as inner:
        if "AndroidManifest.xml" not in validated_index(inner):
            raise ValueError("Nested APK lacks manifest")
    badging = run([aapt,"dump","badging",str(apk)])
    line = next((l for l in badging.splitlines() if l.startswith("package: ")), "")
    attrs = dict(re.findall(r"([A-Za-z][A-Za-z0-9]*)='([^']*)'",line))
    package, version, split = attrs.get("name",""), attrs.get("versionCode",""), attrs.get("split","")
    if not PACKAGE.fullmatch(package) or not re.fullmatch(r"[0-9]{1,20}",version) or (split and not SPLIT.fullmatch(split)):
        raise ValueError("Invalid or unsupported package metadata")
    certs = run([signer,"verify","--verbose","--print-certs",str(apk)])
    hashes=sorted(set(v.lower() for v in re.findall(r"^Signer #\d+ certificate SHA-256 digest:\s*([0-9a-fA-F]{64})\s*$",certs,re.M)))
    if not hashes:
        raise ValueError("APK signer digest missing")
    return {"package":package,"versionCode":version,"split":split or None,"signerSha256":hashes,
            "debuggable":bool(re.search(r"^application-debuggable\s*$",badging,re.M))}


def export(source: Path, destination: Path, *, aapt: str | None, apksigner: str | None, run=command):
    src = source.resolve(strict=True)
    dest = destination.resolve()
    if dest.exists():
        raise ValueError("Choose a new APK set output directory")
    entries = apk_entries(src)
    app_tool=configured(aapt,"REVAPK_AAPT")
    signer=configured(apksigner,"REVAPK_APKSIGNER")
    original_hash=sha256_file(src)
    with tempfile.TemporaryDirectory(prefix=".revapk-splits-",dir=dest.parent) as folder:
        work=Path(folder)/"output";work.mkdir()
        records=[]
        with zipfile.ZipFile(src) as archive:
            index=validated_index(archive)
            for i,row in enumerate(entries):
                entry=index[row["entry"]]
                path=work/f"part-{i:02}.apk"
                copied=0
                with archive.open(entry) as stream,path.open("xb") as target:
                    while chunk := stream.read(1024*1024):
                        copied+=len(chunk)
                        if copied>entry.file_size:raise ValueError("APK exceeds declared size")
                        target.write(chunk)
                if copied!=entry.file_size:raise ValueError("Truncated nested APK")
                data=info(path,app_tool,signer,run)
                records.append({**row,**data,"file":path.name,"sha256":sha256_file(path)})
        base=[x for x in records if x["split"] is None]
        if len(base)!=1 or len({x["split"] for x in records})!=len(records):
            raise ValueError("Exactly one base APK and unique split IDs required; choose a single device set")
        first=base[0]
        if any((x["package"],x["versionCode"],x["signerSha256"])!=(first["package"],first["versionCode"],first["signerSha256"]) for x in records):
            raise ValueError("Package/version/signer mismatch across splits")
        if sha256_file(src)!=original_hash:raise ValueError("Source archive changed while exporting")
        report={"archiveSha256":original_hash,"package":first["package"],"versionCode":first["versionCode"],
                "signerSha256":first["signerSha256"],"debuggable":first["debuggable"],
                "apks":sorted(records,key=lambda x:(x["split"] is not None,x["split"] or "")),
                "verified":True,"runtimeTested":False,"limitations":"Signature and identity consistency only, not complete device compatibility or publisher trust."}
        (work/"apk-set.json").write_text(json.dumps(report,indent=2))
        if dest.exists():raise ValueError("Output exists")
        os.rename(work,dest)
    return {**report,"output":str(dest)}


def smoke(source: Path, serial: str, package: str, *, aapt: str | None, apksigner: str | None,
          adb: str | None, confirmed=False, run=command):
    if not confirmed or not re.fullmatch(r"emulator-[0-9]{4,6}",serial) or not PACKAGE.fullmatch(package):
        raise ValueError("Explicit disposable emulator and owned debug package required")
    if os.environ.get("ADB_SERVER_SOCKET") or os.environ.get("ANDROID_ADB_SERVER_ADDRESS"):
        raise ValueError("Remote ADB configuration not supported")
    adb_tool=configured(adb,"REVAPK_ADB")
    def cmd(*args):return run([adb_tool,"-s",serial,*args])
    with tempfile.TemporaryDirectory(prefix="revapk-split-smoke-") as tmp:
        folder=Path(tmp)/"set"
        report=export(source,folder,aapt=aapt,apksigner=apksigner,run=run)
        if report["package"]!=package or not report["debuggable"]:
            raise ValueError("Require selected debuggable developer build")
        if cmd("shell","getprop","ro.kernel.qemu").strip()!="1":
            raise ValueError("Target is not a recognized emulator")
        if "package:"+package in cmd("shell","pm","list","packages",package).splitlines():
            raise ValueError("Package already installed; use an empty emulator")
        installed=False
        try:
            status=cmd("install-multiple",*(str(folder/x["file"]) for x in report["apks"]))
            if not re.search(r"^Success\s*$", status,re.M):raise ValueError("Installation not confirmed")
            installed=True
            # Check package is actually installed; no arbitrary activity execution.
            if "package:"+package not in cmd("shell","pm","list","packages",package).splitlines():
                raise ValueError("Installed package not observed")
        finally:
            if installed and not re.search(r"^Success\s*$",cmd("uninstall",package),re.M):
                raise ValueError("Cleanup not confirmed; inspect disposable emulator")
        return {"package":package,"emulator":serial,"splitCount":len(report["apks"])-1,
                "installed":True,"cleanedUp":True,"limitations":"Installation only; no launch, behavior, or backend validation."}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    sub=parser.add_subparsers(dest="action", required=True)
    scan=sub.add_parser("inspect");scan.add_argument("archive",type=Path)
    exp=sub.add_parser("export");exp.add_argument("archive",type=Path);exp.add_argument("destination",type=Path)
    test=sub.add_parser("smoke");test.add_argument("archive",type=Path);test.add_argument("emulator");test.add_argument("package")
    test.add_argument("--disposable-emulator",action="store_true")
    args=parser.parse_args()
    tools=dict(aapt=os.environ.get("REVAPK_AAPT"),apksigner=os.environ.get("REVAPK_APKSIGNER"))
    try:
        if args.action=="inspect":result={"apks":apk_entries(args.archive),"verified":False}
        elif args.action=="export":result=export(args.archive,args.destination,**tools)
        else:result=smoke(args.archive,args.emulator,args.package,**tools,adb=os.environ.get("REVAPK_ADB"),confirmed=args.disposable_emulator)
        print(json.dumps(result,indent=2))
    except (OSError,ValueError,zipfile.BadZipFile,subprocess.SubprocessError) as error:
        parser.exit(1,f"APK set operation failed: {type(error).__name__}; check input, configured tools and emulator.\n")


if __name__=="__main__":main()
