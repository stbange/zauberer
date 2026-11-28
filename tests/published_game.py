#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Match a published Pages game to the distribution that passed the campaign tests."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import gzip
import hashlib
from http.client import HTTPException
import json
from pathlib import Path
import re
import ssl
import time
from urllib.parse import quote, urlsplit
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]


def project_url(readme, published):
    line = readme.read_text(encoding="utf-8").splitlines()[0].strip()
    link = re.fullmatch(r"\[[^\]]+\]\((https://[^\s)]+)\)", line)
    if not link:
        raise ValueError("The README must open with the HTTPS game link")
    url = published.rstrip("/") + "/"
    parts = urlsplit(url)
    if parts.scheme != "https" or not parts.netloc or parts.query or parts.fragment or url != link[1].rstrip("/") + "/":
        raise ValueError(f"The published address {published} differs from the first README link {link[1]}")
    return url


def fingerprint(stream):
    count = 0
    digest = hashlib.sha256()
    while chunk := stream.read(128 * 1024):
        count += len(chunk)
        digest.update(chunk)
    return count, digest.hexdigest()


def artifact(directory):
    paths = {p.relative_to(directory).as_posix(): p for p in directory.rglob("*")
             if p.is_file() and p.name != ".nojekyll"}
    required = {"index.html", "zauberer.wasm", "manifest.json", "game/scripts/modules.list",
                "game/assets/ART-CREDITS.md", "LICENSE", "LICENSE-ART.md", "notices/THIRD_PARTY_NOTICES.md"}
    required.update(json.loads((directory / "manifest.json").read_text(encoding="utf-8"))["files"])
    missing = required - paths.keys()
    if missing:
        raise ValueError("Qualified artifact lacks " + ", ".join(sorted(missing)))
    expected = {}
    for name, path in sorted(paths.items()):
        with path.open("rb") as stream:
            expected[name] = fingerprint(stream)
    return expected


def inspect_file(base, name, expected, context):
    path = "" if name == "index.html" else quote(name)
    url = base + path
    try:
        with urlopen(Request(url, headers={"Accept-Encoding": "identity"}), timeout=12, context=context) as response:
            if response.geturl() != url:
                return "redirected to " + response.geturl()
            media = response.headers.get_content_type()
            if name.endswith(".wasm") and media != "application/wasm":
                return "WASM MIME type is " + media
            encoding = response.headers.get("Content-Encoding", "identity").lower()
            if encoding == "gzip":
                with gzip.GzipFile(fileobj=response) as stream:
                    served = fingerprint(stream)
            elif encoding == "identity":
                served = fingerprint(response)
            else:
                return "unsupported HTTP encoding " + encoding
        if served != expected:
            return f"served {served[0]} bytes, SHA-256 {served[1]}. Expected {expected[0]} bytes, SHA-256 {expected[1]}"
    except (OSError, HTTPException, EOFError) as exc:
        return str(exc)
    return None


class PublishedMismatch(RuntimeError):
    def __init__(self, base, issues):
        self.issues = issues
        details = "\n".join(f"{name}: {issue}" for name, issue in sorted(issues.items())[:12])
        super().__init__(f"{len(issues)} published file(s) differ at {base}\n{details}")


def verify(base, expected, wait_seconds, context=None):
    context = context or ssl.create_default_context()
    deadline = time.monotonic() + wait_seconds
    pending = {"index.html": expected["index.html"]}
    checked_opening = False
    with ThreadPoolExecutor(max_workers=6) as pool:
        while pending:
            futures = {name: pool.submit(inspect_file, base, name, digest, context) for name, digest in pending.items()}
            errors = {name: issue for name, future in futures.items() if (issue := future.result())}
            if errors:
                left = deadline - time.monotonic()
                if left <= 0:
                    raise PublishedMismatch(base, errors)
                pending = {name: expected[name] for name in errors}
                time.sleep(min(left, 5))
            elif not checked_opening:
                checked_opening = True
                pending = {name: digest for name, digest in expected.items() if name != "index.html"}
            else:
                break
    tree = hashlib.sha256()
    for name, (_, digest) in sorted(expected.items()):
        tree.update(name.encode("utf-8") + b"\0" + bytes.fromhex(digest))
    return {"url": base, "verified_files": len(expected), "verified_bytes": sum(size for size, _ in expected.values()),
            "artifact_sha256": tree.hexdigest(), "wasm_mime": "application/wasm"}


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--dist", required=True, type=Path)
    parser.add_argument("--url", required=True)
    parser.add_argument("--readme", type=Path, default=ROOT / "README.md")
    parser.add_argument("--wait-seconds", type=int, default=120)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--revision", required=True)
    args = parser.parse_args()
    report = {"url": args.url, "revision": args.revision}
    try:
        report.update(verify(project_url(args.readme, args.url), artifact(args.dist), args.wait_seconds))
        report["status"] = "verified"
    except (PublishedMismatch, OSError, ValueError) as exc:
        report.update(status="failed", error=str(exc))
        if isinstance(exc, PublishedMismatch):
            report["files"] = exc.issues
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    if report["status"] == "failed":
        raise SystemExit(report["error"])
    print(f"{report['verified_files']} published files match the qualified artifact at {report['url']}")
