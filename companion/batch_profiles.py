"""Apply one declared resource profile to up to 20 owned decoded projects."""
import argparse
import json
import os
from pathlib import Path
import tempfile

from resources import create_variant, MAX_XML

MAX_PROJECTS = 20


def batch_variant(projects: list[Path], profile: dict, output: Path | None = None) -> dict:
    roots = [p.resolve(strict=True) for p in projects]
    if not 1 <= len(roots) <= MAX_PROJECTS or len(set(roots)) != len(roots):
        raise ValueError("Select 1–20 distinct projects")
    plans = [{"project": str(root), **create_variant(root, profile)} for root in roots]
    if output is None:
        return {"dryRun": True, "projects": plans}
    target = output.resolve()
    if target.exists() or any(target.is_relative_to(root) for root in roots):
        raise ValueError("Choose a new output directory outside all input projects")
    with tempfile.TemporaryDirectory(prefix=".revapk-batch-", dir=target.parent) as staging:
        group = Path(staging) / "variants"
        group.mkdir()
        for number, root in enumerate(roots, 1):
            # Numbered directories avoid collision between duplicate basenames.
            create_variant(root, profile, group / f"variant-{number:02}")
        if target.exists():
            raise ValueError("Output already exists")
        os.rename(group, target)
    return {"dryRun": False, "originalsPreserved": True,
            "variants": [str(target/f"variant-{number:02}") for number in range(1, len(roots)+1)]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile", type=Path)
    parser.add_argument("projects", type=Path, nargs="+")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    try:
        if args.profile.stat().st_size > MAX_XML:
            raise ValueError("Profile too large")
        result = batch_variant(args.projects, json.loads(args.profile.read_text()), args.output)
        print(json.dumps(result, indent=2))
    except (OSError, ValueError) as error:
        parser.exit(1, f"Batch profile rejected: {error}\n")


if __name__ == "__main__":
    main()
