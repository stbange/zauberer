#!/usr/bin/env python3
"""Run game Lua units; inventory reachable Lua 5.1 bytecode lines before collecting hits."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def source_lines(listing):
    """Ignore compiler-emitted RETURNs after unconditional returns.

    Follow both edges of each conditional irrespective of the unit test inputs.
    A function in a never-loaded file contributes its whole reachable line set.
    """
    blocks, block = [], {}
    for line in listing.splitlines():
        if line.startswith(("main <", "function <")):
            block = {}
            blocks.append(block)
        m = re.match(r"^\s*(\d+)\s+\[(\d+)\]\s+(\w+)\s+([^;]*?)(?:\s*;\s*(.*))?$", line)
        if m:
            pc, num, op, args, comment = m.groups()
            block[int(pc)] = (int(num), op, args.strip().split(), comment or "")
    live = set()
    for code in blocks:
        todo, visited = [1], set()
        while todo:
            pc = todo.pop()
            if pc in visited or pc not in code:
                continue
            visited.add(pc)
            line, op, args, comment = code[pc]
            if line > 0:
                live.add(line)
            if op in {"RETURN", "TAILCALL"}:
                continue
            if op in {"JMP", "FORPREP", "FORLOOP"}:
                todo.append(int(re.search(r"\bto (\d+)", comment).group(1)))
                if op != "FORLOOP":
                    continue
            if op in {"TEST","TESTSET","EQ","LT","LE","TFORLOOP"}:
                todo.append(pc + 2)
            if op == "LOADBOOL" and args[-1] != "0":
                todo.append(pc + 2)
            else:
                todo.append(pc + 1)
    return live


def luastr(s):
    return '"' + "".join("\\%03d" % byte for byte in s.encode("utf8")) + '"'


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--report", type=Path)
    args = parser.parse_args()
    lua = os.environ.get("ZA_LUA") or shutil.which("lua5.1") or "lua"
    luac = os.environ.get("ZA_LUAC") or shutil.which("luac5.1") or "luac"
    catalog = {}
    for file in sorted((ROOT / "game/locales").glob("en*.json")):
        entries = json.loads(file.read_text())
        if len(entries) > 256:
            raise ValueError(f"{file.name} exceeds the engine's 256-entry object limit")
        if catalog.keys() & entries.keys():
            raise ValueError("Duplicate locale keys")
        catalog.update(entries)
    with tempfile.TemporaryDirectory() as tmp:
        locale = Path(tmp)/"en.lua"
        locale.write_text("return {\n" + "".join("["+luastr(k)+"]="+luastr(v)+",\n" for k,v in catalog.items())+"}\n")
        hits = Path(tmp)/"hits"
        command = [lua,"tests/units.lua",str(locale)]
        if args.report:
            command.append(str(hits))
        subprocess.run(command,check=True,cwd=ROOT)
        if not args.report:
            return
        recorded = set()
        for line in hits.read_text().splitlines():
            file, number = line.split("\t")
            recorded.add((file,int(number)))
        by_file, found, total = {}, 0, 0
        for file in sorted(p for p in (ROOT/"game").rglob("*.lua") if "tests" not in p.relative_to(ROOT/"game").parts):
            rel = file.relative_to(ROOT).as_posix()
            listing = subprocess.check_output([luac,"-p","-l",rel],text=True,cwd=ROOT)
            lines = source_lines(listing)
            if not lines:
                raise ValueError("No executable lines in "+rel)
            missed = sorted(n for n in lines if (rel,n) not in recorded)
            by_file[rel] = {"total":len(lines),"hit":len(lines)-len(missed),"missed":missed}
            total += len(lines); found += len(lines)-len(missed)
        args.report.parent.mkdir(parents=True,exist_ok=True)
        args.report.write_text(json.dumps({"files":by_file,"total":total,"hit":found},indent=2))
        print(f"Zauberer Lua unit coverage {found}/{total} ({found/total:.2%})")
        if found*100 < 95*total:
            for name,row in by_file.items():
                if row["missed"]: print(name,row["missed"])
            raise SystemExit(1)


if __name__ == "__main__":
    main()
