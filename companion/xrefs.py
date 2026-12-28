"""Bounded bidirectional static call explorer for decoded owned Smali projects."""
from __future__ import annotations
import argparse
from collections import defaultdict, deque
import json
from pathlib import Path
from project_tools import structure

MAX_DEPTH = 8
MAX_NODES = 500
MAX_SITES = 2000


def explore(report: dict, method: str, depth: int = 3, direction: str = "both") -> dict:
    if type(depth) is not int or not 1 <= depth <= MAX_DEPTH or direction not in ("incoming", "outgoing", "both"):
        raise ValueError("Depth must be 1–8 and direction incoming/outgoing/both")
    declarations = {}
    ambiguous = set()
    for row in report["methods"]:
        if row["id"] in declarations:
            ambiguous.add(row["id"])
        declarations[row["id"]] = row
    if method not in declarations or method in ambiguous:
        raise ValueError("Select exactly one declared method")
    incoming, outgoing = defaultdict(list), defaultdict(list)
    for site in report["invokeSites"]:
        outgoing[site["from"]].append(site)
        incoming[site["to"]].append(site)
    distances = {method:0}
    pending = deque([method])
    edges, seen = [], set()
    budget_hit = False
    while pending:
        current = pending.popleft()
        level = distances[current]
        if level == depth or current in ambiguous:
            continue
        groups = []
        if direction in ("incoming", "both"):
            groups.append((incoming[current], "from"))
        if direction in ("outgoing", "both"):
            groups.append((outgoing[current], "to"))
        for sites, other_end in groups:
            for site in sites:
                other = site[other_end]
                key = (site["from"], site["to"], site["line"])
                if key in seen:
                    continue
                if len(edges) >= MAX_SITES or (other not in distances and len(distances) >= MAX_NODES):
                    budget_hit = True
                    continue
                seen.add(key)
                edges.append({"from":site["from"], "to":site["to"], "line":site["line"],
                              "source":declarations.get(site["from"],{}).get("source") if site["from"] not in ambiguous else None,
                              "targetDeclared":site["to"] in declarations and site["to"] not in ambiguous})
                if other not in distances:
                    distances[other] = level+1
                    # External references are leaves, not transitively expandable.
                    if other in declarations and other not in ambiguous:
                        pending.append(other)
    nodes = [{"id":name, "depth":distance,
              "kind":"ambiguous" if name in ambiguous else "declared" if name in declarations else "external",
              "source":declarations[name]["source"] if name in declarations and name not in ambiguous else None,
              "line":declarations[name]["line"] if name in declarations and name not in ambiguous else None}
             for name,distance in distances.items()]
    warnings = list(report.get("warnings", []))
    if budget_hit:
        warnings.append("Call graph output budget reached")
    if ambiguous:
        warnings.append("Duplicate method declarations prevent unambiguous resolution")
    return {"root":method, "direction":direction, "depth":depth, "nodes":nodes, "sites":edges,
            "warnings":warnings,"partial":bool(report.get("partial") or ambiguous or budget_hit),
            "limitations":"Bounded static declared invoke references only; virtual dispatch, reflection, native and runtime targets are unresolved."}


def dot(result: dict) -> str:
    ids = {n["id"]:f"N{i}" for i,n in enumerate(result["nodes"])}
    lines = ["digraph xrefs {", "  rankdir=LR;"]
    for n in result["nodes"]:
        options = "shape=box" if n["kind"] == "declared" else "shape=ellipse,style=dashed"
        lines.append(f"  {ids[n['id']]} [label={json.dumps(n['id'])},{options}];")
    for s in result["sites"]:
        lines.append(f"  {ids[s['from']]} -> {ids[s['to']]} [label={json.dumps(str(s['line']))}];")
    return "\n".join(lines+["}"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("method")
    parser.add_argument("--mapping", type=Path)
    parser.add_argument("--depth", type=int, default=3)
    parser.add_argument("--direction", choices=("incoming","outgoing","both"), default="both")
    parser.add_argument("--dot", action="store_true")
    args = parser.parse_args()
    try:
        result = explore(structure(args.project, args.mapping), args.method, args.depth, args.direction)
        print(dot(result) if args.dot else json.dumps(result, indent=2))
    except (ValueError, OSError) as error:
        parser.exit(1, f"Call explorer rejected: {error}\n")


if __name__ == "__main__":
    main()
