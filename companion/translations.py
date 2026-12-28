"""Offline translation exchange for plain strings in owned decoded projects.

Generate a JSON translation template; import explicitly supplied translations
into a new locale variant. No API call, automatic translation or code changes.
"""
from __future__ import annotations
import argparse
from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import tempfile
import xml.etree.ElementTree as ET

from project_tools import read_text
from resources import MAX_XML, android_value, validate_project
from variants import LOCALE

MAX_STRINGS=2000
MAX_TEMPLATE=4*1024*1024
PLACEHOLDER=re.compile(r"%(?:[1-9][0-9]*\$)?[sdf]|%%")


def format_tokens(value):
    tokens=[]
    pos=0
    while (start:=value.find("%",pos))!=-1:
        token=PLACEHOLDER.match(value,start)
        if not token:
            raise ValueError("Unsupported format placeholder")
        if token[0]!="%%":tokens.append(token[0])
        pos=token.end()
    if any("$" in token for token in tokens) and any("$" not in token for token in tokens):
        raise ValueError("Mixed positional/non-positional format placeholders")
    return tokens


def plain_strings(root: Path):
    file=root/"decoded/res/values/strings.xml"
    text=read_text(file)
    if re.search(r"<!\s*(DOCTYPE|ENTITY)",text,re.I):raise ValueError("Unsupported XML")
    tree=ET.fromstring(text)
    if tree.tag!="resources":raise ValueError("Expected resources root")
    result={};seen=set();skipped=0
    for node in tree:
        name=node.get("name")
        if node.tag=="string":
            if name in seen:raise ValueError("Duplicate string resource")
            seen.add(name)
        value=node.text
        if (node.tag!="string" or not name or not re.fullmatch(r"[A-Za-z0-9_.-]{1,128}",name)
            or len(node) or not value or len(value)>2000 or value.startswith(("@","?"))
            or node.get("translatable")=="false" or set(node.attrib)-{"name","translatable","formatted"}
            or node.get("formatted") not in (None,"true","false")):
            skipped+=1;continue
        formatted=node.get("formatted")!="false"
        try:
            if formatted:format_tokens(value)
        except ValueError:
            skipped+=1;continue
        result[name]={"source":value,"sourceSha256":hashlib.sha256(value.encode()).hexdigest(),"formatted":formatted}
        if len(result)>MAX_STRINGS:raise ValueError("Translation template exceeds 2000 strings")
    return result,skipped


def template(project:Path,locale:str):
    root=project.resolve(strict=True);validate_project(root)
    if not LOCALE.fullmatch(locale):raise ValueError("Expected locale directory, e.g. values-id or values-en-rUS")
    strings,skipped=plain_strings(root)
    if not strings:raise ValueError("No supported plain translatable strings")
    return {"version":1,"locale":locale,"skipped":skipped,
            "strings":[{"name":name,**row,"translation":""} for name,row in strings.items()]}


def prepare(project,document):
    root=project.resolve(strict=True);validate_project(root)
    locale=document.get("locale","")
    rows=document.get("strings")
    if document.get("version")!=1 or not isinstance(locale,str) or not LOCALE.fullmatch(locale) or not isinstance(rows,list) or not 1<=len(rows)<=MAX_STRINGS:
        raise ValueError("Invalid translation document")
    known,_=plain_strings(root)
    output=ET.Element("resources");seen=set()
    for row in rows:
        if not isinstance(row,dict):raise ValueError("Invalid translation row")
        name=row.get("name")
        if not isinstance(name,str) or name in seen or name not in known:raise ValueError("Unknown/duplicate string")
        seen.add(name)
        original=known[name]
        if row.get("sourceSha256")!=original["sourceSha256"] or row.get("source")!=original["source"]:
            raise ValueError("Source string changed; regenerate template")
        value=row.get("translation")
        if not isinstance(value,str):raise ValueError("Translation must be text")
        if not value.strip():continue
        if original["formatted"]:
            before,after=format_tokens(original["source"]),format_tokens(value)
            if ((Counter(before)!=Counter(after)) if any("$" in token for token in before) else before!=after):
                raise ValueError("Format placeholders changed: "+name)
        attributes={"name":name}
        if not original["formatted"]:attributes["formatted"]="false"
        ET.SubElement(output,"string",attributes).text=android_value("string",value)
    if not len(output):raise ValueError("At least one nonempty translation required")
    folder=root/"decoded/res"/locale
    if folder.exists():raise ValueError("Target locale already exists; use resource editor for existing translations")
    encoded=ET.tostring(output,encoding="utf-8",xml_declaration=True)
    if len(encoded)>MAX_XML:raise ValueError("Translation resource exceeds XML size limit")
    return root,locale,encoded,{"locale":locale,"translated":len(output),"untranslated":len(known)-len(output),
        "warnings":["No machine translation performed; supplied text and supported placeholders only. Rebuild and validate localization."]}


def apply(project,document,destination=None):
    root,locale,data,report=prepare(project,document)
    if destination is None:return {**report,"dryRun":True}
    dest=destination.resolve()
    if dest.exists() or dest.is_relative_to(root):raise ValueError("Choose a new project outside source")
    with tempfile.TemporaryDirectory(prefix=".revapk-translations-",dir=dest.parent) as tmp:
        target=Path(tmp)/"variant";shutil.copytree(root,target)
        _,locale,data,report=prepare(target,document)
        folder=target/"decoded/res"/locale;folder.mkdir()
        (folder/"strings.xml").write_bytes(data)
        if dest.exists():raise ValueError("Destination exists")
        os.rename(target,dest)
    return {**report,"dryRun":False,"originalPreserved":True,"project":str(dest)}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    sub=parser.add_subparsers(dest="command",required=True)
    export=sub.add_parser("template");export.add_argument("project",type=Path);export.add_argument("locale");export.add_argument("--output",type=Path)
    install=sub.add_parser("apply");install.add_argument("project",type=Path);install.add_argument("translations",type=Path);install.add_argument("--output",type=Path)
    args=parser.parse_args()
    try:
        if args.command=="template":
            result=template(args.project,args.locale)
            if args.output:
                with args.output.open("x",encoding="utf-8") as stream:json.dump(result,stream,indent=2,ensure_ascii=False)
                result={"template":str(args.output),"strings":len(result["strings"]),"skipped":result["skipped"]}
        else:
            if args.translations.stat().st_size>MAX_TEMPLATE:raise ValueError("Translation document too large")
            result=apply(args.project,json.loads(args.translations.read_text(encoding="utf-8")),args.output)
        print(json.dumps(result,indent=2,ensure_ascii=False))
    except (ValueError,OSError,ET.ParseError) as error:parser.exit(1,f"Translation rejected: {error}\n")


if __name__=="__main__":main()
