"""Static intraprocedural Smali basic blocks and conservative CFG.

No interpretation, execution, symbolic solver or runtime dispatch. Input is a
single explicitly selected method in a developer-owned decoded project.
"""
from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from project_tools import parse_smali, LABEL, read_text
from source_editor import resolve_file, MAX_TEXT

MAX_INSTRUCTIONS=5000
MAX_EDGES=20000
LABEL_TOKEN=r":[A-Za-z0-9_$.-]+"
CATCH=re.compile(r"^\.catch(?:all|\s+L[^;\s]+;)\s+\{("+LABEL_TOKEN+r")\s+\.\.\s+("+LABEL_TOKEN+r")\}\s+("+LABEL_TOKEN+r")$")


def without_comment(line):
    quoted=False
    escaped=False
    for i,c in enumerate(line):
        if escaped:
            escaped=False;continue
        if c=="\\" and quoted:
            escaped=True;continue
        if c=='"':quoted=not quoted
        elif c=="#" and not quoted:return line[:i].strip()
    return line.strip()


def graph_from_text(text:str,path:str,method_id:str)->dict:
    owner,methods,_,_=parse_smali(text,path)
    selected=[method for method in methods if method["id"]==method_id]
    if len(selected)!=1 or owner is None:
        raise ValueError("One exact declared method required")
    start=selected[0]["line"]
    lines=text.splitlines()
    instructions=[];labels={};payloads={};catches=[];warnings=[]
    pending=[];payload=None;annotation=0;ended=False
    for lineno in range(start+1,len(lines)+1):
        line=without_comment(lines[lineno-1])
        if not line:continue
        if payload is not None:
            mode,names,targets=payload
            if line==".end "+mode:
                if mode!="array-data":
                    for name in names:payloads[name]=targets[:]
                payload=None;continue
            if mode=="packed-switch" and LABEL.fullmatch(line):
                targets.append(line)
            elif mode=="sparse-switch":
                match=re.fullmatch(r"\S+\s+->\s+("+LABEL_TOKEN+r")",line)
                if match:targets.append(match[1])
                else:warnings.append(f"Unrecognized switch payload line {lineno}")
            elif mode!="array-data":warnings.append(f"Unrecognized switch payload line {lineno}")
            continue
        if line.startswith((".annotation ",".subannotation ")):
            annotation+=1;continue
        if line in (".end annotation",".end subannotation"):
            annotation=max(0,annotation-1);continue
        if annotation:continue
        if line==".end method":
            ended=True
            break
        if LABEL.fullmatch(line):
            if line in labels or line in pending or line in payloads:
                raise ValueError("Duplicate method label")
            pending.append(line);continue
        if line.startswith((".packed-switch ",".sparse-switch",".array-data ")):
            mode=line.split()[0][1:]
            if not pending:raise ValueError("Payload label missing")
            payload=(mode,pending[:],[])
            pending.clear()
            continue
        if line.startswith(".catch"):
            match=CATCH.fullmatch(line)
            if match:catches.append(match.groups())
            else:warnings.append(f"Unsupported catch declaration at line {lineno}")
            continue
        if line.startswith("."):continue
        for label in pending:labels[label]=len(instructions)
        pending.clear()
        opcode=line.split()[0]
        if not re.fullmatch(r"[a-z][a-z0-9/-]*",opcode):
            raise ValueError(f"Unsupported instruction syntax on line {lineno}")
        branch=None
        if opcode.startswith(("if-","goto","packed-switch","sparse-switch")):
            match=re.search(r"("+LABEL_TOKEN+r")$",line)
            branch=match[1] if match else None
            if branch is None:warnings.append(f"Missing branch target on line {lineno}")
        instructions.append({"line":lineno,"opcode":opcode,"target":branch})
        if len(instructions)>MAX_INSTRUCTIONS:raise ValueError("Method exceeds CFG instruction budget")
    if not ended or payload is not None or annotation:
        raise ValueError("Unclosed method, annotation or payload")
    for label in pending:labels[label]=len(instructions)
    n=len(instructions)
    if n==0:return {"method":method_id,"blocks":[],"edges":[],"warnings":warnings+["No executable instructions (possibly native or abstract)."],"partial":True}
    leaders={0}
    def target_index(label):
        return labels.get(label) if label is not None and (labels.get(label,n)<n) else None
    def add_leader(idx):
        if idx is not None and idx<n:leaders.add(idx)
    for i,ins in enumerate(instructions):
        op=ins["opcode"]
        branch=ins["target"]
        if op.startswith(("if-","goto")):
            dest=target_index(branch)
            if dest is None:warnings.append(f"Unresolved branch at line {ins['line']}")
            add_leader(dest);add_leader(i+1)
        elif op in ("packed-switch","sparse-switch"):
            if branch not in payloads:warnings.append(f"Unresolved switch payload at line {ins['line']}")
            for label in payloads.get(branch,[]):
                dest=target_index(label)
                if dest is None:warnings.append(f"Unresolved switch destination at line {ins['line']}")
                add_leader(dest)
            add_leader(i+1)
        elif op.startswith("return") or op=="throw":add_leader(i+1)
    for begin,end,handler in catches:
        if begin not in labels or end not in labels or target_index(handler) is None or labels[begin]>=labels[end]:
            warnings.append("Unresolved or invalid try/catch range")
            continue
        add_leader(labels[begin]);add_leader(labels[end]);add_leader(target_index(handler))
    starts=sorted(leaders);blocks=[];index_to_block={}
    for i,first in enumerate(starts):
        last=(starts[i+1] if i+1<len(starts) else n)-1
        block={"id":f"B{i}","startLine":instructions[first]["line"],"endLine":instructions[last]["line"],
               "instructionCount":last-first+1,"terminalOpcode":instructions[last]["opcode"]}
        blocks.append(block)
        for j in range(first,last+1):index_to_block[j]=block["id"]
    edges=[];seen=set()
    def edge(src,dest,kind):
        if dest is None or dest not in index_to_block:return
        key=(src,index_to_block[dest],kind)
        if key not in seen:
            if len(edges)>=MAX_EDGES:raise ValueError("CFG edge budget exceeded")
            edges.append({"from":src,"to":key[1],"kind":kind});seen.add(key)
    for i,first in enumerate(starts):
        last=(starts[i+1] if i+1<len(starts) else n)-1
        ins=instructions[last];op=ins["opcode"];src=blocks[i]["id"]
        if op.startswith("goto"):edge(src,target_index(ins["target"]),"goto")
        elif op.startswith("if-"):
            edge(src,target_index(ins["target"]),"condition-true")
            edge(src,last+1,"condition-false")
        elif op in ("packed-switch","sparse-switch"):
            for label in payloads.get(ins["target"],[]):edge(src,target_index(label),"switch-case")
            edge(src,last+1,"switch-default")
        elif not (op.startswith("return") or op=="throw"):
            edge(src,last+1,"fallthrough")
            if last+1==n:warnings.append("Last block has no explicit return/throw")
        for begin,end,handler in catches:
            if begin in labels and end in labels and labels[begin]<labels[end] and first < labels[end] and last>=labels[begin]:
                edge(src,target_index(handler),"exception-possible")
    return {"method":method_id,"source":path,"blocks":blocks,"edges":edges,"warnings":warnings,
            "partial":bool(warnings),"limitations":"Static intraprocedural CFG; exception edges conservative, no runtime/virtual dispatch."}


def graph(project:Path,relative:str,method:str)->dict:
    _,file,kind=resolve_file(project,relative)
    if kind!="smali":raise ValueError("Selected method must be in Smali")
    return graph_from_text(read_text(file,MAX_TEXT),relative,method)


def dot(report:dict)->str:
    lines=["digraph cfg {","  node [shape=box];"]
    for block in report["blocks"]:
        label=f"{block['id']} :: lines {block['startLine']}-{block['endLine']} ({block['terminalOpcode']})"
        lines.append(f"  {block['id']} [label={json.dumps(label)}];")
    for edge in report["edges"]:lines.append(f"  {edge['from']} -> {edge['to']} [label={json.dumps(edge['kind'])}];")
    return "\n".join(lines+["}"])


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project",type=Path);parser.add_argument("path");parser.add_argument("method")
    parser.add_argument("--dot",action="store_true")
    args=parser.parse_args()
    try:
        result=graph(args.project,args.path,args.method)
        print(dot(result) if args.dot else json.dumps(result,indent=2))
    except (ValueError,OSError) as error:parser.exit(1,f"CFG rejected: {error}\n")

if __name__=="__main__":main()
