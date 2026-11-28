#!/usr/bin/env python3
"""Re-run only game unit fixtures and measure all compiled first-party C lines."""
import argparse
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def report(build, output):
    inventory = {p.resolve(): {} for p in (ROOT / "src").rglob("*.c")}
    objects = []
    for path in build.rglob("*.gcno"):
        if path.name.removesuffix(".gcno") in {p.name for p in inventory}:
            objects.append(path)
            path.with_suffix(".gcda").unlink(missing_ok=True)
    subprocess.run(["ctest","--test-dir",str(build),"-L","^unit$","--output-on-failure"],check=True)
    for obj in objects:
        data = json.loads(subprocess.check_output(["gcov","--json-format","--stdout",str(obj)],text=True))
        for file in data["files"]:
            source = (Path(data["current_working_directory"])/file["file"]).resolve()
            if source in inventory:
                for row in file["lines"]:
                    line = row["line_number"]
                    inventory[source][line] = inventory[source].get(line,0) + row["count"]
    missing = [str(f) for f,lines in inventory.items() if not lines]
    if missing:
        raise RuntimeError("First-party sources have no unit instrumentation: "+str(missing))
    detail = {f.relative_to(ROOT).as_posix(): {"total":len(lines),"hit":sum(bool(c) for c in lines.values()),
              "missed":sorted(n for n,c in lines.items() if not c)} for f,lines in inventory.items()}
    total = sum(r["total"] for r in detail.values())
    hit = sum(r["hit"] for r in detail.values())
    output.parent.mkdir(parents=True,exist_ok=True)
    output.write_text(json.dumps({"files":detail,"total":total,"hit":hit},indent=2))
    print(f"Zauberer C unit coverage {hit}/{total} ({hit/total:.2%})")
    if hit*100 < 95*total:
        print(detail)
        raise SystemExit(1)


if __name__ == "__main__":
    p=argparse.ArgumentParser()
    p.add_argument("build",type=Path)
    p.add_argument("--report",type=Path,required=True)
    args=p.parse_args()
    report(args.build.resolve(),args.report)
