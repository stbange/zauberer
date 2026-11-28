#!/usr/bin/env python3
"""Compare the quantized records emitted by actual play on each target."""
import json
from pathlib import Path
import sys

EXPECTED={"bench-42","expedition-42","expedition-1234567","rescue-7201",
          "rule-9078","research-10955","defend-12832","lamplighter","hearth-42","care-42","road-42","garden-42","kitchen-42","morning-1519","handling","priority-42","sidereal","lunar","copyist","stair","compact","ink","glasswright","sight","field-lamp","proof-fork","expansion"}


def records(directory):
    found={file.stem:json.loads(file.read_text()) for file in directory.glob("*.json")}
    assert set(found)==EXPECTED, f"{directory}: missing {EXPECTED-set(found)}, extra {set(found)-EXPECTED}"
    return found


if __name__=="__main__":
    paths=list(map(Path,sys.argv[1:]))
    assert len(paths)>=2, "Supply at least two campaign record directories"
    reference=records(paths[0])
    for path in paths[1:]:
        record=records(path)
        for seed,expected in reference.items():
            for key in expected.keys() | record[seed].keys():
                assert expected.get(key)==record[seed].get(key), (seed,key,paths[0],path,expected.get(key),record[seed].get(key))
    print(f"{len(reference)} logical campaign records agree across {len(paths)} distributions.")
