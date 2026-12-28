"""Bounded manifest metadata and APK slimming for owned decoded projects.

Preview only until an explicit new output is supplied. Never modifies source,
compiled resources, component security flags, signing or arbitrary code.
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

from project_tools import manifest, ANDROID
from resources import MAX_XML, sha256_file, validate_project

A = "{" + ANDROID + "}"
PACKAGE = re.compile(r"[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+")
ABI = {"armeabi", "armeabi-v7a", "arm64-v8a", "x86", "x86_64", "riscv64"}
LOCALE = re.compile(r"values-(?:[a-z]{2}(?:-r[A-Z]{2})?|b\+[A-Za-z0-9+]{2,40})")
DENSITY = re.compile(r"(drawable|mipmap)-(?:ldpi|mdpi|tvdpi|hdpi|xhdpi|xxhdpi|xxxhdpi)")


def inspect(project: Path) -> dict:
    root = project.resolve(strict=True)
    validate_project(root)
    xml, _ = manifest(root)
    apps = xml.findall("application")
    if len(apps) != 1:
        raise ValueError("Exactly one application required")
    app = apps[0]
    res, lib = root / "decoded/res", root / "decoded/lib"
    folders = [p.name for p in res.iterdir() if p.is_dir()] if res.is_dir() else []
    return {"package": xml.get("package"), "label": app.get(A + "label"),
            "activities": [x.get(A + "name") for x in app.findall("activity")],
            "localeFolders": sorted(n for n in folders if LOCALE.fullmatch(n)),
            "densityFolders": sorted(n for n in folders if DENSITY.fullmatch(n)),
            "nativeAbis": sorted(p.name for p in lib.iterdir() if p.is_dir() and p.name in ABI) if lib.is_dir() else []}


def clone_manifest(xml: ET.Element, new_package: str) -> None:
    """A deliberately small manifest-only application-ID variant, not a code refactor."""
    old = xml.get("package", "")
    if not PACKAGE.fullmatch(old) or not PACKAGE.fullmatch(new_package) or old == new_package:
        raise ValueError("A different valid Android application ID is required")
    # These declarations can couple the package to providers, permissions,
    # installation semantics or shared identities. Refuse rather than guess.
    if any(n.tag in {"provider", "permission", "permission-group", "permission-tree",
                    "instrumentation", "overlay", "uses-split", "queries"}
           for n in xml.iter()):
        raise ValueError("Application-ID variant requires a simple manifest without package-coupled declarations")
    if A + "sharedUserId" in xml.attrib or "split" in xml.attrib or A + "sharedUserMaxSdkVersion" in xml.attrib:
        raise ValueError("Shared IDs and split manifests are unsupported")
    class_fields = {"name", "targetActivity", "parentActivityName", "backupAgent",
                    "appComponentFactory", "manageSpaceActivity", "zygotePreloadName"}
    component_tags = {"application", "activity", "activity-alias", "service", "receiver"}
    for node in xml.iter():
        for key, val in list(node.attrib.items()):
            keyname = key.removeprefix(A)
            if node is xml and key == "package":
                continue
            is_class = (node.tag in component_tags and keyname in class_fields and key.startswith(A))
            if is_class:
                # Preserve existing code's class namespace. Relative Android
                # class names would otherwise resolve against the new package.
                if val.startswith("."):
                    node.set(key, old + val)
                elif "." not in val and not val.startswith(("@", "?")):
                    node.set(key, old + "." + val)
                elif val.startswith(("@", "?")):
                    raise ValueError("Resource class names cannot be resolved safely")
            elif old in val or "${applicationId}" in val:
                raise ValueError("Package-coupled manifest attribute requires a source-level refactor")
    xml.set("package", new_package)


def resource_names(directory: Path) -> set[tuple[str, str]]:
    result = set()
    if not directory.is_dir():
        return result
    for path in directory.iterdir():
        if not path.is_file() or path.suffix != ".xml" or path.stat().st_size > MAX_XML:
            raise ValueError("Locale contains unsupported resource file")
        text = path.read_text(encoding="utf-8")
        if re.search(r"<!\s*(DOCTYPE|ENTITY)", text, re.I):
            raise ValueError("Unsupported resource XML")
        xml = ET.fromstring(text)
        if xml.tag != "resources":
            raise ValueError("Expected resources root")
        for item in xml:
            name = item.get("name")
            kind = item.get("type") if item.tag == "item" else item.tag
            if not name or not kind:
                raise ValueError("Only named resources can be checked for fallback")
            result.add((kind, name))
    return result


def plan(project: Path, *, label: str | None = None, package: str | None = None,
         remove_locales=(), remove_densities=(), keep_abis=()) -> tuple[Path, dict, bytes | None, list[Path]]:
    root = project.resolve(strict=True)
    validate_project(root)
    xml, source = manifest(root)
    apps = xml.findall("application")
    if len(apps) != 1:
        raise ValueError("Exactly one application required")
    original_label = apps[0].get(A+"label")
    old_package = xml.get("package")
    if label is not None:
        if not 1 <= len(label.strip()) <= 100 or label.startswith(("@", "?")) or any(ord(c)<32 for c in label):
            raise ValueError("Label must be 1–100 literal characters")
        apps[0].set(A+"label", label)
    if package is not None:
        clone_manifest(xml, package)

    deleted = []
    res, lib = root / "decoded/res", root / "decoded/lib"
    locales, densities, abis = list(remove_locales), list(remove_densities), list(keep_abis)
    if any(len(x) != len(set(x)) for x in (locales, densities, abis)):
        raise ValueError("Duplicate variant selection")
    # Remove only exact single-qualifier locale folders with equivalent default
    # declarations, preserving resources that would otherwise disappear entirely.
    for name in locales:
        if not LOCALE.fullmatch(name) or not (res/name).is_dir():
            raise ValueError("Select an existing simple locale directory")
        if not resource_names(res/name) <= resource_names(res/"values"):
            raise ValueError("Locale has resources without a default fallback")
        deleted.append(res/name)
    for name in densities:
        match = DENSITY.fullmatch(name)
        if not match or not (res/name).is_dir():
            raise ValueError("Select an existing single-density directory")
        fallback = res/match[1]
        if not fallback.is_dir():
            raise ValueError("Default drawable/mipmap fallback directory required")
        for file in (res/name).iterdir():
            if not file.is_file() or not (fallback/file.name).is_file():
                raise ValueError("Density has a file without an exact default fallback")
        deleted.append(res/name)
    if abis:
        if not lib.is_dir() or any(x not in ABI for x in abis):
            raise ValueError("Select existing native ABIs")
        dirs = {p.name:p for p in lib.iterdir() if p.is_dir()}
        if not set(abis) <= dirs.keys() or any(n not in ABI for n in dirs):
            raise ValueError("Unsupported or missing native ABI")
        sets = {}
        for name, directory in dirs.items():
            if any(not p.is_file() or p.suffix != ".so" for p in directory.iterdir()):
                raise ValueError("Only ordinary native library directories supported")
            sets[name] = {p.name for p in directory.iterdir()}
        if any(not sets[n] or sets[n] != set.union(*sets.values()) for n in abis):
            raise ValueError("Retained ABIs must contain every native library name")
        deleted.extend(dirs[n] for n in sorted(dirs.keys()-set(abis)))
    data = ET.tostring(xml, encoding="utf-8", xml_declaration=True) if label is not None or package is not None else None
    if not deleted and data is None:
        raise ValueError("No variant changes selected")
    files = sorted((p for d in deleted for p in d.rglob("*") if p.is_file()))
    report = {"packageBefore":old_package, "packageAfter":xml.get("package"),
              "labelBefore":original_label, "labelAfter":apps[0].get(A+"label"),
              "removedDirectories":[d.relative_to(root).as_posix() for d in deleted],
              "removedFiles":len(files), "removedUncompressedBytes":sum(p.stat().st_size for p in files),
              "manifestChanged":data is not None, "originalManifestSha256":sha256_file(source),
              "warnings":["Decoded project only; rebuild, sign and test on your own device.",
                          "Resource size savings are uncompressed estimates; runtime compatibility is not guaranteed.",
                          "Application-ID variant does not rewrite DEX, native libraries, hardcoded package IDs, or backend configuration."]}
    return root, report, data, deleted


def create(project: Path, output: Path | None = None, **options) -> dict:
    root, report, data, deleted = plan(project, **options)
    if output is None:
        return {**report, "dryRun":True}
    destination = output.resolve()
    if destination.exists() or destination.is_relative_to(root):
        raise ValueError("Choose a new project outside the original")
    with tempfile.TemporaryDirectory(prefix=".revapk-variant-", dir=destination.parent) as tmp:
        target = Path(tmp)/"variant"
        shutil.copytree(root, target)
        validate_project(target)
        if sha256_file(target/"decoded/AndroidManifest.xml") != report["originalManifestSha256"]:
            raise ValueError("Manifest changed during variant preparation")
        # Re-plan against the captured copy in case any resource changed.
        _, report, data, deleted = plan(target, **options)
        if data is not None:
            (target/"decoded/AndroidManifest.xml").write_bytes(data)
        for directory in deleted:
            shutil.rmtree(directory)
        if destination.exists():
            raise ValueError("Destination exists")
        (target/"safe-variant.json").write_text(json.dumps(report, indent=2))
        os.rename(target, destination)
    return {**report, "dryRun":False, "originalPreserved":True, "project":str(destination)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("--inspect", action="store_true")
    parser.add_argument("--label")
    parser.add_argument("--package")
    parser.add_argument("--remove-locale", action="append", default=[])
    parser.add_argument("--remove-density", action="append", default=[])
    parser.add_argument("--keep-abi", action="append", default=[])
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    try:
        result = inspect(args.project) if args.inspect else create(args.project, args.output,
            label=args.label, package=args.package, remove_locales=args.remove_locale,
            remove_densities=args.remove_density, keep_abis=args.keep_abi)
        print(json.dumps(result, indent=2, ensure_ascii=False))
    except (OSError, ValueError, ET.ParseError) as error:
        parser.exit(1, f"Variant rejected: {error}\n")


if __name__ == "__main__":
    main()
