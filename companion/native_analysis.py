"""Bounded ELF symbol/needed-library inspection and optional Ghidra analysis."""
from __future__ import annotations
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import tempfile
from resources import sha256_file
from portable_project import publish_file

MAX_ELF=64*1024*1024
MAX_SYMBOLS=10000
MAX_REPORT=1024*1024
MACHINES={3:"x86",40:"ARM",62:"x86_64",183:"AArch64",243:"RISC-V"}
TYPES={0:"NOTYPE",1:"OBJECT",2:"FUNC",3:"SECTION",4:"FILE",6:"TLS",10:"IFUNC"}
BINDINGS={0:"LOCAL",1:"GLOBAL",2:"WEAK"}


def analyze_elf(path:Path)->dict:
    if not path.is_file() or not 52<=path.stat().st_size<=MAX_ELF:
        raise ValueError("Choose bounded ELF library")
    data=path.read_bytes()
    if len(data)>MAX_ELF or data[:4]!=b"\x7fELF" or data[4] not in (1,2) or data[5] not in (1,2) or data[6]!=1:
        raise ValueError("Unsupported ELF header")
    bits=64 if data[4]==2 else 32
    endian="<" if data[5]==1 else ">"
    def unpack(fmt,offset):
        length=struct.calcsize(endian+fmt)
        if offset<0 or offset+length>len(data):raise ValueError("ELF structure exceeds file")
        return struct.unpack_from(endian+fmt,data,offset)
    header=unpack("HHIQQQIHHHHHH" if bits==64 else "HHIIIIIHHHHHH",16)
    etype,machine,version,_,_,shoff,_,ehsize,_,_,shentsize,shnum,shstr=header
    if version!=1 or ehsize!=(64 if bits==64 else 52):raise ValueError("Invalid ELF header")
    result={"bits":bits,"endian":"little" if endian=="<" else "big","machine":MACHINES.get(machine,f"ID {machine}"),
            "type":etype,"sections":[],"symbols":[],"needed":[],"warnings":[]}
    if shoff==0:
        result["warnings"].append("No section table; symbol analysis unavailable.")
        return result
    width=64 if bits==64 else 40
    if shnum<1 or shnum>4096 or shentsize!=width or shoff+shnum*width>len(data) or shstr>=shnum:
        raise ValueError("Extended, invalid or oversized section table")
    sections=[]
    for i in range(shnum):
        name,kind,flags,addr,offset,size,link,info,align,entry=unpack("IIQQQQIIQQ" if bits==64 else "IIIIIIIIII",shoff+i*width)
        if kind!=8 and (offset>len(data) or size>len(data)-offset):raise ValueError("Section exceeds ELF file")
        sections.append({"nameOffset":name,"type":kind,"offset":offset,"size":size,"link":link,"entry":entry})
    def get_string(index,offset):
        if not 0<=index<len(sections):raise ValueError("Invalid string table link")
        section=sections[index]
        if section["type"]!=3 or offset>=section["size"]:return None
        start=section["offset"]+offset
        end=data.find(b"\x00",start,min(start+257,section["offset"]+section["size"]))
        if end<0:return None
        raw=data[start:end]
        # Symbol and library names only; do not expose arbitrary binary data.
        return raw.decode("ascii") if raw and all(32<=c<=126 for c in raw) else None
    for i,section in enumerate(sections):
        name=get_string(shstr,section["nameOffset"]) if shstr else None
        result["sections"].append({"name":name or f"section-{i}","type":section["type"],"bytes":section["size"]})
    examined=0;skipped=0;symbols=set();dependencies=set()
    for section in sections:
        kind=section["type"]
        if kind not in (2,11,6):continue
        entry=section["entry"]
        expected=(24 if bits==64 else 16) if kind in (2,11) else (16 if bits==64 else 8)
        if entry!=expected or section["size"]%entry:
            result["warnings"].append("Unsupported symbol or dynamic entry size.")
            continue
        count=section["size"]//entry
        if kind in (2,11):
            for i in range(count):
                if examined>=100000 or len(result["symbols"])>=MAX_SYMBOLS:
                    skipped+=count-i;break
                examined+=1;p=section["offset"]+i*entry
                if bits==64:name,info,other,index,value,size=unpack("IBBHQQ",p)
                else:name,value,size,info,other,index=unpack("IIIBBH",p)
                label=get_string(section["link"],name)
                symbol_type=info&15
                if not label or not re.fullmatch(r"[A-Za-z0-9_.$@?+-]{1,256}",label) or symbol_type not in (0,1,2,6,10):
                    continue
                signature=(label,index!=0,symbol_type,info>>4)
                if signature in symbols:continue
                symbols.add(signature)
                result["symbols"].append({"name":label,"defined":index!=0,"type":TYPES.get(symbol_type,str(symbol_type)),
                                          "binding":BINDINGS.get(info>>4,str(info>>4)),"bytes":size})
        else:
            for i in range(min(count,10000)):
                tag,val=unpack("qQ" if bits==64 else "iI",section["offset"]+i*entry)
                if tag==0:break
                if tag==1:
                    label=get_string(section["link"],val)
                    if label and re.fullmatch(r"[A-Za-z0-9_.$+-]{1,120}",label):dependencies.add(label)
            if count>10000:result["warnings"].append("Dynamic table capped.")
    result["needed"]=sorted(dependencies)[:200]
    if skipped:result["warnings"].append(f"{skipped} symbols skipped by analysis budget.")
    return result


def run_ghidra(args:list[str]):
    # A trusted installed Ghidra analyzes the binary in a temporary project.
    # No execution of the ELF or remote scripts; subprocess stdout is not retained.
    subprocess.run(args,check=True,timeout=300,stdin=subprocess.DEVNULL,
                   stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)


def ghidra_report(source:Path,output:Path,*,headless:str|None,functions:int=10,runner=run_ghidra)->dict:
    src=source.resolve(strict=True)
    # Strict local ELF format gate, then a separately configured trusted tool.
    meta=analyze_elf(src)
    if not 1<=functions<=25:raise ValueError("Choose 1–25 functions")
    dest=output.resolve()
    if dest.exists() or dest.suffix.lower()!=".txt":raise ValueError("Choose a new .txt destination")
    if not headless or not Path(headless).is_absolute() or not os.path.isfile(headless) or not os.access(headless,os.X_OK):
        raise ValueError("Set REVAPK_GHIDRA_HEADLESS to an installed absolute executable")
    scripts=Path(__file__).resolve().parent/"ghidra"
    digest=sha256_file(src)
    with tempfile.TemporaryDirectory(prefix=".revapk-ghidra-",dir=dest.parent) as folder:
        work=Path(folder);project=work/"projects";project.mkdir()
        binary=work/"sample.so";shutil.copyfile(src,binary)
        if sha256_file(binary)!=digest:raise ValueError("ELF changed while copying")
        report=work/"report.txt"
        runner([headless,str(project),"RevAPK","-import",str(binary),"-scriptPath",str(scripts),
                "-analysisTimeoutPerFile","120","-postScript","RevAPKNativeReport.java",str(report),str(functions),"-deleteProject"])
        if not report.is_file() or report.stat().st_size>MAX_REPORT:raise ValueError("Ghidra report missing or oversized")
        text=report.read_text(encoding="utf-8")
        if not text.startswith("REVAPK_NATIVE_REPORT_V1\n") or not text.rstrip().endswith("REVAPK_REPORT_END"):
            raise ValueError("Ghidra report incomplete")
        publish_file(report,dest)
    return {"output":str(dest),"sourceSha256":digest,"machine":meta["machine"],"maxFunctions":functions,
            "limitations":"Static pseudo-C for detected functions; not original source or runtime verification."}


def main():
    parser=argparse.ArgumentParser(description=__doc__);sub=parser.add_subparsers(dest="command",required=True)
    scan=sub.add_parser("elf");scan.add_argument("library",type=Path)
    gh=sub.add_parser("ghidra");gh.add_argument("library",type=Path);gh.add_argument("output",type=Path)
    gh.add_argument("--functions",type=int,default=10)
    args=parser.parse_args()
    try:
        result=analyze_elf(args.library) if args.command=="elf" else ghidra_report(args.library,args.output,headless=os.environ.get("REVAPK_GHIDRA_HEADLESS"),functions=args.functions)
        print(json.dumps(result,indent=2))
    except (ValueError,OSError,subprocess.SubprocessError) as error:
        parser.exit(1,f"Native operation failed: {error}\n")
if __name__=="__main__":main()
