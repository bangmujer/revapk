"""Local decoded-project SDK editor, symbol graph and hash comparison.

Use only projects you own or have authorization to modify. All mutations
create a new project; no source-code execution, credential extraction or
security-control modification is performed.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import re
import shutil
import tempfile
import xml.etree.ElementTree as ET

from resources import MAX_XML, sha256_file, validate_project

ANDROID = "http://schemas.android.com/apk/res/android"
SDK_KEYS = ("minSdkVersion", "targetSdkVersion", "maxSdkVersion")
ET.register_namespace("android", ANDROID)
MAX_SMALI_FILE = 512 * 1024
MAX_SMALI_TOTAL = 24 * 1024 * 1024
MAX_SYMBOLS = 5000
MAX_EDGES = 15000
CLASS = r"L[A-Za-z0-9_$/-]+;"
METHOD = r"[^\s()<>]+\([^\s()]*\)[^\s()]+|<init>\([^\s()]*\)[^\s()]+|<clinit>\([^\s()]*\)[^\s()]+"
SYMBOL = re.compile(r"^(" + CLASS + r")->(" + METHOD + r")$")
INVOKE = re.compile(r"^invoke-(?:virtual|super|direct|static|interface)(?:/range)?\s+\{[^}]*\},\s*(" + CLASS + r"->(?:" + METHOD + r"))(?:\s*(?:#.*)?)$")
LABEL = re.compile(r"^:[A-Za-z0-9_$.-]+$")
BRANCH = re.compile(r"^(?:if-[a-z]+|goto(?:/16|/32)?)\s+.*?\s*(:[A-Za-z0-9_$.-]+)\s*(?:#.*)?$")


def read_text(path: Path, limit: int = MAX_XML) -> str:
    if not path.is_file() or path.stat().st_size > limit:
        raise ValueError("Missing or oversized text file")
    return path.read_text(encoding="utf-8")


def sdk_number(value: object) -> int:
    if isinstance(value, bool) or not re.fullmatch(r"[0-9]{1,3}", str(value)):
        raise ValueError("SDK must be an integer API level")
    result = int(value)
    if not 1 <= result <= 99:
        raise ValueError("SDK outside supported numeric range")
    return result


def manifest(root: Path) -> tuple[ET.Element, Path]:
    path = root / "decoded/AndroidManifest.xml"
    text = read_text(path)
    if re.search(r"<!\s*(DOCTYPE|ENTITY)", text, re.I):
        raise ValueError("Unsupported manifest XML")
    xml = ET.fromstring(text)
    if xml.tag != "manifest":
        raise ValueError("Expected manifest root")
    return xml, path


def sdk_yaml(root: Path) -> tuple[Path, list[str], int, int, dict[str, int]]:
    """A strict reader for apktool's ordinary numeric sdkInfo mapping only."""
    path = root / "decoded/apktool.yml"
    lines = read_text(path).splitlines(keepends=True)
    matches = [i for i, line in enumerate(lines) if re.fullmatch(r"sdkInfo:\s*", line)]
    if len(matches) != 1:
        raise ValueError("One ordinary apktool sdkInfo mapping required")
    start = matches[0] + 1
    end = start
    values = {}
    while end < len(lines):
        line = lines[end]
        if not line.startswith(" "):
            break
        match = re.fullmatch(r"  (minSdkVersion|targetSdkVersion|maxSdkVersion):\s*(['\"]?)(\d{1,3})\2\s*", line)
        if not match or match[1] in values:
            raise ValueError("Unsupported sdkInfo syntax; use an ordinary numeric apktool project")
        values[match[1]] = sdk_number(match[3])
        end += 1
    if not {"minSdkVersion", "targetSdkVersion"} <= values.keys():
        raise ValueError("Existing minSdk and targetSdk required")
    return path, lines, start, end, values


def prepare_sdk(project: Path, requested: dict[str, object]) -> tuple[dict, dict[Path, bytes]]:
    root = project.resolve(strict=True)
    validate_project(root)
    xml, manifest_path = manifest(root)
    path, lines, start, end, before = sdk_yaml(root)
    if not requested or not requested.keys() <= set(SDK_KEYS):
        raise ValueError("Only minSdk, targetSdk and maxSdk numeric metadata supported")
    after = before | {k: sdk_number(v) for k, v in requested.items()}
    if after["minSdkVersion"] > after["targetSdkVersion"] or (
        "maxSdkVersion" in after and after["maxSdkVersion"] < after["targetSdkVersion"]
    ):
        raise ValueError("Require minSdk <= targetSdk <= maxSdk when max is present")
    if after["targetSdkVersion"] < before["targetSdkVersion"]:
        raise ValueError("Lowering targetSdk is not supported")
    uses = xml.findall("uses-sdk")
    if len(uses) > 1:
        raise ValueError("Ambiguous uses-sdk elements")
    changes = {path.relative_to(root): ("".join(lines[:start]) +
        "".join(f"  {k}: '{after[k]}'\n" for k in SDK_KEYS if k in after)
        + "".join(lines[end:])).encode()}
    # Apktool normally stores this separately. Synchronize only if present.
    if uses:
        node = uses[0]
        for key in SDK_KEYS:
            old = node.get(f"{{{ANDROID}}}{key}")
            if old is not None and (key not in before or sdk_number(old) != before[key]):
                raise ValueError("Conflicting manifest and apktool SDK declarations")
            if key in after:
                node.set(f"{{{ANDROID}}}{key}", str(after[key]))
        changes[manifest_path.relative_to(root)] = ET.tostring(xml, encoding="utf-8", xml_declaration=True)
    lib = root / "decoded/lib"
    abi = sorted(p.name for p in lib.iterdir() if p.is_dir() and any(p.glob("*.so"))) if lib.is_dir() else []
    report = {"before": before, "after": after, "nativeAbis": abi, "changedFiles": [str(p) for p in changes],
              "warnings": ["SDK declarations only; no ABI conversion or runtime validation.",
                           "Test permission and behavior changes on owned Android debug builds."]}
    return report, changes


def edit_sdk(project: Path, requested: dict[str, object], output: Path | None = None) -> dict:
    root = project.resolve(strict=True)
    report, edits = prepare_sdk(root, requested)
    if output is None:
        return {**report, "dryRun": True}
    dest = output.resolve()
    if dest.exists() or dest.is_relative_to(root):
        raise ValueError("Choose a new project outside the original")
    with tempfile.TemporaryDirectory(prefix=".revapk-sdk-", dir=dest.parent) as stage:
        target = Path(stage) / "variant"
        shutil.copytree(root, target)
        validate_project(target)
        for rel, data in edits.items():
            (target / rel).write_bytes(data)
        (target / "sdk-variant.json").write_text(json.dumps(report, indent=2))
        if dest.exists():
            raise ValueError("Destination exists")
        os.rename(target, dest)
    return {**report, "project": str(dest), "originalPreserved": True, "dryRun": False}


def mapping_file(path: Path | None) -> dict[str, str]:
    if path is None:
        return {}
    # Class-level mapping only; do not rewrite descriptors or invent names.
    lines = read_text(path, 8 * 1024 * 1024).splitlines()
    result = {}
    for line in lines:
        m = re.fullmatch(r"([A-Za-z0-9_.$]+) -> ([A-Za-z0-9_.$]+):", line)
        if m:
            key = "L" + m[2].replace(".", "/") + ";"
            if key in result and result[key] != m[1]:
                raise ValueError("Ambiguous class mapping")
            result[key] = m[1]
            if len(result) > 50000:
                raise ValueError("Mapping too large")
    return result


def parse_smali(text: str, source: str) -> tuple[str | None, list[dict], list[dict], int]:
    """Direct invoke sites and labelled branch references, not dynamic dispatch."""
    owner = None
    method = None
    methods, edges = [], []
    unsupported = 0
    for num, raw in enumerate(text.splitlines(), 1):
        line = raw.strip()
        if line.startswith(".class "):
            last = line.split()[-1]
            if owner is not None or not re.fullmatch(CLASS, last):
                raise ValueError("Invalid class descriptor")
            owner = last
        elif line.startswith(".method "):
            member = line.split()[-1]
            if owner is None or method is not None or not SYMBOL.fullmatch(owner + "->" + member):
                raise ValueError("Invalid method declaration")
            method = {"id": owner + "->" + member, "source": source, "line": num,
                      "labels": {}, "branches": []}
        elif line == ".end method":
            if method is None:
                raise ValueError("Unexpected method end")
            for branch in method["branches"]:
                branch["targetLine"] = method["labels"].get(branch.pop("label"))
            methods.append(method)
            method = None
        elif method is not None:
            if LABEL.fullmatch(line):
                method["labels"][line] = num
            elif line.startswith("invoke-"):
                target = INVOKE.fullmatch(line)
                if target:
                    edges.append({"from": method["id"], "to": target[1], "line": num})
                else:
                    unsupported += 1
            elif line.startswith(("if-", "goto")):
                target = BRANCH.fullmatch(line)
                if target:
                    method["branches"].append({"line": num, "label": target[1], "opcode": line.split()[0]})
                else:
                    unsupported += 1
            elif line.startswith(("packed-switch", "sparse-switch", ".catch")):
                unsupported += 1
            if len(edges) > MAX_EDGES or len(method["branches"]) > MAX_SYMBOLS or len(method["labels"]) > MAX_SYMBOLS:
                raise ValueError("Smali structure exceeds per-file budget")
    if method is not None:
        raise ValueError("Unclosed method")
    return owner, methods, edges, unsupported


def structure(project: Path, mapping: Path | None = None) -> dict:
    root = project.resolve(strict=True)
    validate_project(root)
    names = mapping_file(mapping)
    decoded = root / "decoded"
    classes, methods, edges, warnings = [], [], [], []
    counted, skipped, unsupported = 0, 0, 0
    for folder in sorted(decoded.iterdir()):
        if not folder.is_dir() or not re.fullmatch(r"smali(?:_classes[0-9]+)?", folder.name):
            continue
        for file in sorted(folder.rglob("*.smali")):
            size = file.stat().st_size
            if size > MAX_SMALI_FILE or counted + size > MAX_SMALI_TOTAL or len(classes) >= MAX_SYMBOLS:
                skipped += 1
                continue
            counted += size
            try:
                owner, nodes, calls, missed = parse_smali(read_text(file, MAX_SMALI_FILE), str(file.relative_to(decoded)))
                if owner is None or len(methods) + len(nodes) > MAX_SYMBOLS or len(edges) + len(calls) > MAX_EDGES:
                    skipped += 1
                    continue
                classes.append({"id": owner, "originalName": names.get(owner), "source": str(file.relative_to(decoded))})
                methods.extend(nodes)
                edges.extend(calls)
                unsupported += missed
            except (ValueError, UnicodeError):
                skipped += 1
    if skipped:
        warnings.append(f"{skipped} files skipped due to format or analysis budgets")
    if unsupported:
        warnings.append(f"{unsupported} unsupported invoke/branch/exception sites")
    # Distinguish known declared targets from external/unresolved dynamic targets.
    ids = {m["id"] for m in methods}
    for edge in edges:
        edge["declarationPresent"] = edge["to"] in ids
    return {"classes": classes, "methods": methods, "invokeSites": edges,
            "warnings": warnings, "partial": bool(skipped or unsupported),
            "limitations": "Static direct references and branch labels; no reflection, virtual dispatch, complete CFG or execution."}


def project_diff(before: Path, after: Path) -> dict:
    def index(project: Path) -> dict[str, str]:
        root = project.resolve(strict=True)
        validate_project(root)
        decoded = root / "decoded"
        return {str(p.relative_to(decoded)): sha256_file(p) for p in decoded.rglob("*") if p.is_file()}
    a, b = index(before), index(after)
    return {"added": sorted(b.keys() - a.keys()), "removed": sorted(a.keys() - b.keys()),
            "changed": sorted(k for k in a.keys() & b.keys() if a[k] != b[k]),
            "unchanged": sum(a[k] == b[k] for k in a.keys() & b.keys())}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sdk = sub.add_parser("sdk", help="preview or create SDK metadata variant")
    sdk.add_argument("project", type=Path)
    for flag, key in zip(("min", "target", "max"), SDK_KEYS):
        sdk.add_argument("--" + flag, dest=key, type=int)
    sdk.add_argument("--output", type=Path)
    graph = sub.add_parser("structure", help="static Smali invoke and branch map")
    graph.add_argument("project", type=Path)
    graph.add_argument("--mapping", type=Path)
    diff = sub.add_parser("diff", help="hash comparison of decoded project files")
    diff.add_argument("before", type=Path)
    diff.add_argument("after", type=Path)
    args = parser.parse_args()
    try:
        if args.command == "sdk":
            values = {k: getattr(args, k) for k in SDK_KEYS if getattr(args, k) is not None}
            result = edit_sdk(args.project, values, args.output)
        elif args.command == "structure":
            result = structure(args.project, args.mapping)
        else:
            result = project_diff(args.before, args.after)
        print(json.dumps(result, indent=2, ensure_ascii=False))
    except (OSError, ValueError, ET.ParseError) as error:
        parser.exit(1, f"Project operation rejected: {error}\n")


if __name__ == "__main__":
    main()
