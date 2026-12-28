"""Static deep-link and intent-filter review plus explicit local debug test.

Only an installed, named, debuggable developer package on a disposable local
emulator can be launched. No implicit package selection, extras, or replay.
"""
from __future__ import annotations
import argparse
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import urllib.parse

from project_tools import manifest, ANDROID
from resources import validate_project
from bundles import configured
from splits import command, PACKAGE

A="{"+ANDROID+"}"


def inventory(project: Path):
    root=project.resolve(strict=True);validate_project(root)
    xml,_=manifest(root)
    package=xml.get("package")
    apps=xml.findall("application")
    if len(apps)!=1:raise ValueError("Exactly one application required")
    results=[]
    for node in apps[0]:
        if node.tag not in ("activity","activity-alias","service","receiver"):continue
        name=node.get(A+"name","")
        if name.startswith(".") and package:name=package+name
        elif name and "." not in name and package:name=package+"."+name
        for item in node.findall("intent-filter"):
            actions=[x.get(A+"name") for x in item.findall("action")]
            categories=[x.get(A+"name") for x in item.findall("category")]
            data=[{key.removeprefix(A):value for key,value in row.attrib.items() if key.startswith(A)}
                  for row in item.findall("data")]
            results.append({"component":name,"type":node.tag,"exportedDeclaration":node.get(A+"exported"),
                "autoVerifyDeclaration":item.get(A+"autoVerify"),"actions":actions,"categories":categories,
                "data":data,"deepLinkCandidate":"android.intent.action.VIEW" in actions and "android.intent.category.BROWSABLE" in categories})
            if len(results)>2000:raise ValueError("Intent inventory exceeds limit")
    return {"package":package,"filters":results,"limitations":"Declared filters only; no domain verification, implicit exported-state inference or runtime resolution."}


def test_link(serial:str,package:str,uri:str,*,adb:str|None,confirmed=False,run=command):
    if not confirmed or not re.fullmatch(r"emulator-[0-9]{4,6}",serial) or not PACKAGE.fullmatch(package):
        raise ValueError("Explicit disposable emulator and own debug package required")
    if os.environ.get("ADB_SERVER_SOCKET") or os.environ.get("ANDROID_ADB_SERVER_ADDRESS"):
        raise ValueError("Remote ADB configuration not supported")
    # No query/fragment/userinfo or shell metacharacters; use a synthetic QA URL.
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9+.-]{0,30}://[A-Za-z0-9][A-Za-z0-9._:/%+~-]{0,1000}",uri):
        raise ValueError("Use a bounded synthetic deep link without query, fragment or credentials")
    parsed=urllib.parse.urlsplit(uri)
    if not parsed.netloc or parsed.username or parsed.password or parsed.scheme.lower() in ("file","content","intent","javascript","data"):
        raise ValueError("Unsupported deep-link scheme or authority")
    tool=configured(adb,"REVAPK_ADB")
    def cmd(*args):return run([tool,"-s",serial,*args])
    if cmd("shell","getprop","ro.kernel.qemu").strip()!="1":raise ValueError("Target is not a recognized emulator")
    package_info=cmd("shell","dumpsys","package",package)
    if not re.search(r"^\s*(?:pkgFlags|flags)=\[[^\]\r\n]*\bDEBUGGABLE\b[^\]\r\n]*\]",package_info,re.M):
        raise ValueError("Installed package is not explicitly debuggable")
    # The package restriction keeps resolution within the named application.
    # ADB invokes a device shell; quote the entire validated URI.
    output=cmd("shell","am","start","-W","-a","android.intent.action.VIEW",
               "-d",shlex.quote(uri),"-p",package)
    ok=bool(re.search(r"^Status:\s*ok\s*$",output,re.M|re.I)) and not re.search(r"^Error",output,re.M|re.I)
    return {"package":package,"emulator":serial,"launchConfirmed":ok,
            "limitations":"Android launch status only; does not prove link routing, network behavior or domain verification."}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    sub=parser.add_subparsers(dest="action",required=True)
    scan=sub.add_parser("inventory");scan.add_argument("project",type=Path)
    launch=sub.add_parser("test");launch.add_argument("emulator");launch.add_argument("package");launch.add_argument("uri")
    launch.add_argument("--disposable-emulator",action="store_true")
    args=parser.parse_args()
    try:
        result=inventory(args.project) if args.action=="inventory" else test_link(args.emulator,args.package,args.uri,adb=os.environ.get("REVAPK_ADB"),confirmed=args.disposable_emulator)
        print(json.dumps(result,indent=2))
        if args.action=="test" and not result["launchConfirmed"]:parser.exit(1,"Launch was not confirmed.\n")
    except (ValueError,OSError,subprocess.SubprocessError) as error:parser.exit(1,f"Intent operation rejected: {error}\n")


if __name__=="__main__":main()
