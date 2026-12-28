"""Declarative resource profiles for authorized decoded APK projects.

Create a new variant project; do not modify the original, manifest, code or
security configurations. Uses only Python standard library XML parsing.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import tempfile
import xml.etree.ElementTree as ET

MAX_XML = 512 * 1024
FILES = {"string": "strings.xml", "color": "colors.xml", "dimen": "dimens.xml"}


def sha256_file(path: Path) -> str:
    with path.open("rb") as fh:
        return hashlib.file_digest(fh, "sha256").hexdigest()


def validate_project(root: Path) -> None:
    if not root.is_dir() or not (root / "decoded").is_dir():
        raise ValueError("Invalid decoded project")
    count = size = 0
    for base, dirs, files in os.walk(root, followlinks=False):
        for name in dirs + files:
            item = Path(base, name)
            count += 1
            if item.is_symlink() or not (item.is_dir() or item.is_file()):
                raise ValueError("Unsupported project entry")
            if item.is_file():
                size += item.stat().st_size
            if count > 100_000 or size > 1024**3:
                raise ValueError("Project size limit")
    metadata_path = root / "project.json"
    if metadata_path.stat().st_size > MAX_XML:
        raise ValueError("Project metadata too large")
    metadata = json.loads(metadata_path.read_text())
    if metadata.get("version") != 1 or sha256_file(root / "original.apk") != metadata.get("originalSha256"):
        raise ValueError("Original APK backup mismatch")


def android_value(kind: str, value: str) -> str:
    if len(value) > 2000 or any(ord(c) < 32 and c not in "\n\t" for c in value):
        raise ValueError("Invalid resource text")
    if kind == "color":
        if not re.fullmatch(r"#[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?", value):
            raise ValueError("Color must be #RRGGBB or #AARRGGBB")
    elif kind == "dimen":
        if not re.fullmatch(r"(?:\d{1,4})(?:\.\d{1,2})?(?:dp|sp)", value):
            raise ValueError("Dimension must be bounded dp/sp")
    elif kind == "string":
        value = value.replace("\\", "\\\\").replace("'", "\\'").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t")
        if value.startswith(("@", "?")):
            value = "\\" + value
    return value


def prepare(root: Path, profile: dict) -> dict[Path, bytes]:
    edits = profile.get("edits")
    if profile.get("version") != 1 or not isinstance(edits, list) or not 1 <= len(edits) <= 40:
        raise ValueError("Profile requires 1–40 edits and version 1")
    trees: dict[Path, ET.Element] = {}
    seen = set()
    for edit in edits:
        if not isinstance(edit, dict):
            raise ValueError("Invalid edit")
        kind, name, value = (edit.get(key) for key in ("type", "name", "value"))
        locale = edit.get("values", "values")
        if kind not in FILES or not isinstance(name, str) or not re.fullmatch(r"[A-Za-z0-9_.-]{1,128}", name):
            raise ValueError("Only existing string/color/dimen resource names")
        if not isinstance(locale, str) or not re.fullmatch(r"values(?:-[a-zA-Z0-9+]+){0,4}", locale):
            raise ValueError("Invalid values qualifier")
        if not isinstance(value, str):
            raise ValueError("Resource value must be text")
        rel = Path("decoded", "res", locale, FILES[kind])
        key = (rel, kind, name)
        if key in seen:
            raise ValueError("Duplicate profile target")
        seen.add(key)
        path = root / rel
        if not path.is_file() or not path.resolve().is_relative_to(root):
            raise ValueError("Existing resource file required")
        if rel not in trees:
            raw = path.read_bytes()
            if len(raw) > MAX_XML or b"<!DOCTYPE" in raw.upper() or b"<!ENTITY" in raw.upper():
                raise ValueError("Unsupported XML input")
            xml = ET.fromstring(raw)
            if xml.tag != "resources":
                raise ValueError("Expected resources root")
            trees[rel] = xml
        elements = [node for node in trees[rel] if node.tag == kind and node.get("name") == name]
        if len(elements) != 1 or len(elements[0]) != 0:
            raise ValueError("Exactly one plain existing resource required")
        elements[0].text = android_value(kind, value)
    return {rel: ET.tostring(xml, encoding="utf-8", xml_declaration=True) for rel, xml in trees.items()}


def create_variant(project: Path, profile: dict, output: Path | None = None) -> dict:
    root = project.resolve(strict=True)
    validate_project(root)
    edits = prepare(root, profile)
    if output is None:
        return {"dryRun": True, "files": [str(name) for name in edits], "edits": len(profile["edits"])}
    dest = output.resolve()
    if dest.exists() or dest.is_relative_to(root):
        raise ValueError("Choose new output project outside input")
    temp = Path(tempfile.mkdtemp(prefix=".revapk-resource-", dir=dest.parent))
    try:
        target = temp / "variant"
        shutil.copytree(root, target)
        for rel, data in edits.items():
            (target / rel).write_bytes(data)
        manifest = {"type": "resource-profile", "version": 1,
                    "files": [str(name) for name in edits], "edits": len(profile["edits"])}
        (target / "resource-variant.json").write_text(json.dumps(manifest, indent=2))
        if dest.exists():
            raise ValueError("Output exists")
        os.rename(target, dest)
        return {**manifest, "project": str(dest), "originalPreserved": True}
    finally:
        shutil.rmtree(temp)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("profile", type=Path)
    parser.add_argument("--output", type=Path, help="Create variant, otherwise dry run")
    args = parser.parse_args()
    if args.profile.stat().st_size > MAX_XML:
        parser.error("Profile too large")
    try:
        profile = json.loads(args.profile.read_text())
        print(json.dumps(create_variant(args.project, profile, args.output), indent=2))
    except (ValueError, OSError, ET.ParseError) as error:
        parser.exit(1, f"Resource profile rejected: {error}\n")


if __name__ == "__main__":
    main()
