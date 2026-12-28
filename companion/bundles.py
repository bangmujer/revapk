"""Build a signed universal APK from an owned AAB with installed bundletool.

Does not combine arbitrary split APKs or reconstruct missing feature modules.
"""
from __future__ import annotations
import argparse
import json
import os
from pathlib import Path, PurePosixPath
import shutil
import stat
import subprocess
import tempfile
import zipfile
from resources import sha256_file

MAX_ARCHIVE = 512 * 1024 * 1024
MAX_EXPANDED = 1024 * 1024 * 1024
MAX_APK = 256 * 1024 * 1024


def validated_index(archive: zipfile.ZipFile) -> dict[str, zipfile.ZipInfo]:
    infos = archive.infolist()
    if len(infos) > 30000:
        raise ValueError("Archive entry limit exceeded")
    result = {}
    total = 0
    for info in infos:
        name = info.filename
        parts = name.rstrip("/").split("/")
        mode = info.external_attr >> 16
        if (not name or name.startswith("/") or any(p in ("", ".", "..") for p in parts)
                or any(ord(c) < 32 for c in name) or "\\" in name or ":" in name
                or name in result or info.flag_bits & 1 or stat.S_ISLNK(mode)
                or info.compress_type not in (zipfile.ZIP_STORED, zipfile.ZIP_DEFLATED)):
            raise ValueError("Unsafe or unsupported archive entry")
        total += info.file_size
        if total > MAX_EXPANDED:
            raise ValueError("Expanded archive limit exceeded")
        result[name] = info
    return result


def inspect_bundle(path: Path) -> dict:
    if not path.is_file() or path.stat().st_size > MAX_ARCHIVE:
        raise ValueError("Bundle missing or too large")
    with zipfile.ZipFile(path) as archive:
        index = validated_index(archive)
        modules = sorted({PurePosixPath(name).parts[0] for name in index
                          if name.endswith("/manifest/AndroidManifest.xml")})
        apks = sorted(name for name in index if name.endswith(".apk"))
        return {"entries": len(index), "modules": modules, "apkEntries": apks,
                "universalAvailable": "universal.apk" in index,
                "androidBundle": "BundleConfig.pb" in index and "base/manifest/AndroidManifest.xml" in index}


def configured(path: str | None, name: str) -> str:
    if not path or not Path(path).is_absolute() or not Path(path).is_file() or not os.access(path, os.X_OK):
        raise ValueError(f"Set {name} to an absolute trusted executable")
    return path


def run_tool(args: list[str]) -> None:
    # Do not echo tool output/command lines that could contain local paths.
    env = {k: v for k, v in os.environ.items() if k not in ("REVAPK_KS_PASS", "REVAPK_KEY_PASS")}
    subprocess.run(args, timeout=240, check=True, stdin=subprocess.DEVNULL,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env=env)


def extract_universal(archive: Path, dest: Path) -> None:
    if archive.stat().st_size > MAX_ARCHIVE:
        raise ValueError("APK set too large")
    with zipfile.ZipFile(archive) as bundle:
        index = validated_index(bundle)
        info = index.get("universal.apk")
        if info is None or info.is_dir() or not 0 < info.file_size <= MAX_APK:
            raise ValueError("One bounded universal.apk required; split sets cannot be arbitrarily merged")
        with bundle.open(info) as source, dest.open("xb") as output:
            copied = 0
            while chunk := source.read(1024 * 1024):
                copied += len(chunk)
                if copied > info.file_size:
                    raise ValueError("APK exceeds declared size")
                output.write(chunk)
            if copied != info.file_size:
                raise ValueError("APK truncated")
    with zipfile.ZipFile(dest) as apk:
        if "AndroidManifest.xml" not in validated_index(apk):
            raise ValueError("Universal APK missing manifest")


def convert(source: Path, output: Path, keystore: Path, alias: str, *,
            bundletool: str | None = None, apksigner: str | None = None,
            env: dict | None = None, runner=run_tool) -> dict:
    src = source.resolve(strict=True)
    destination = output.resolve()
    if destination.suffix.lower() != ".apk" or destination.exists():
        raise ValueError("Choose a new .apk output")
    if src.suffix.lower() != ".aab" or not inspect_bundle(src)["androidBundle"]:
        raise ValueError("A valid Android App Bundle is required")
    tool = configured(bundletool, "REVAPK_BUNDLETOOL")
    verifier = configured(apksigner, "REVAPK_APKSIGNER")
    key = keystore.resolve(strict=True)
    if not key.is_file() or not alias or len(alias) > 128 or any(ord(c) < 32 for c in alias):
        raise ValueError("Own keystore and alias required")
    env = os.environ if env is None else env
    password = env.get("REVAPK_KS_PASS")
    key_password = env.get("REVAPK_KEY_PASS", password)
    if not password or not key_password or any(c in password + key_password for c in "\n\r\x00"):
        raise ValueError("Use private environment variables for keystore passwords")
    with tempfile.TemporaryDirectory(prefix=".revapk-bundle-", dir=destination.parent) as folder:
        work = Path(folder)
        ks_pass, key_pass = work / "ks.pass", work / "key.pass"
        for path, value in ((ks_pass, password), (key_pass, key_password)):
            fd = os.open(path, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
            with os.fdopen(fd, "w") as stream:
                stream.write(value + "\n")
        generated, apk = work / "built.apks", work / "universal.apk"
        try:
            runner([tool, "build-apks", f"--bundle={src}", f"--output={generated}",
                    "--mode=universal", f"--ks={key}", f"--ks-key-alias={alias}",
                    f"--ks-pass=file:{ks_pass}", f"--key-pass=file:{key_pass}"])
        finally:
            ks_pass.unlink(missing_ok=True)
            key_pass.unlink(missing_ok=True)
        extract_universal(generated, apk)
        runner([verifier, "verify", "--verbose", str(apk)])
        # Hardlink from the temporary file on the same filesystem: fail if exists.
        # Fall back to exclusive copy for platforms that don't support hardlinks.
        try:
            os.link(apk, destination)
        except FileExistsError:
            raise
        except OSError:
            with destination.open("xb") as target:
                try:
                    with apk.open("rb") as source_file:
                        shutil.copyfileobj(source_file, target)
                except BaseException:
                    target.close()
                    destination.unlink(missing_ok=True)
                    raise
        return {"output": str(destination), "sha256": sha256_file(destination),
                "verified": True, "runtimeTested": False,
                "limitations": "Only bundletool-fused features are included; external split merging is not supported."}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    inspect = sub.add_parser("inspect")
    inspect.add_argument("archive", type=Path)
    build = sub.add_parser("convert")
    build.add_argument("source", type=Path)
    build.add_argument("output", type=Path)
    build.add_argument("keystore", type=Path)
    build.add_argument("alias")
    args = parser.parse_args()
    try:
        if args.command == "inspect":
            result = inspect_bundle(args.archive)
        else:
            result = convert(args.source, args.output, args.keystore, args.alias,
                             bundletool=os.environ.get("REVAPK_BUNDLETOOL"),
                             apksigner=os.environ.get("REVAPK_APKSIGNER"))
        print(json.dumps(result, indent=2))
    except (OSError, ValueError, zipfile.BadZipFile, subprocess.SubprocessError):
        parser.exit(1, "Bundle operation failed; review tool paths, configuration, input and output.\n")


if __name__ == "__main__":
    main()
