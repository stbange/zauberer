#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Serve the package through real TLS, then alter individual responses at the Pages subpath."""
import argparse
from collections import Counter
from functools import partial
import gzip
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import ssl
import subprocess
import tempfile
import threading
from urllib.parse import quote, unquote, urlsplit

from published_game import PublishedMismatch, artifact, project_url, verify


class Edge(SimpleHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def do_GET(self):
        path = unquote(urlsplit(self.path).path).removeprefix(self.server.project_path) or "index.html"
        self.server.hits[path] += 1
        fault = self.server.faults.get(path)
        if fault == "old_once":
            self.server.faults.pop(path)
            fault = "wrong"
        if fault == "missing":
            self.send_error(404)
        elif fault == "redirect":
            self.send_response(302)
            self.send_header("Location", self.server.project_path)
            self.end_headers()
        elif fault in {"wrong", "mime", "gzip"}:
            data = (self.server.distribution / path).read_bytes()
            if fault == "wrong":
                data = bytes([data[0] ^ 1]) + data[1:]
            if fault == "gzip":
                data = gzip.compress(data)
            self.send_response(200)
            self.send_header("Content-Type", "text/plain" if fault == "mime" else self.guess_type(path))
            if fault == "gzip":
                self.send_header("Content-Encoding", "gzip")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            try:
                self.wfile.write(data)
            except (BrokenPipeError, ConnectionResetError, ssl.SSLEOFError):
                if fault != "mime":
                    raise
        else:
            super().do_GET()


def check(dist):
    expected = artifact(dist)
    with tempfile.TemporaryDirectory(prefix="zauberer-pages-check-") as tmp:
        temp = Path(tmp)
        key, cert = temp / "local.key", temp / "local.crt"
        subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "1",
                        "-subj", "/CN=localhost", "-addext", "subjectAltName=IP:127.0.0.1",
                        "-keyout", str(key), "-out", str(cert)], check=True, capture_output=True)
        tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        tls.load_cert_chain(cert, key)
        client = ssl.create_default_context(cafile=str(cert))
        with ThreadingHTTPServer(("127.0.0.1", 0), partial(Edge, directory=str(dist.parent))) as server:
            server.socket = tls.wrap_socket(server.socket, server_side=True)
            server.distribution, server.project_path = dist, "/" + quote(dist.name) + "/"
            server.hits, server.faults = Counter(), {"client.js": "gzip"}
            thread = threading.Thread(target=server.serve_forever, daemon=True)
            thread.start()
            try:
                base = f"https://127.0.0.1:{server.server_port}{server.project_path}"
                readme = temp / "README.md"
                readme.write_text(f"[Play Zauberer]({base})\n", encoding="utf-8")
                assert project_url(readme, base.rstrip("/")) == base
                for wrong_url in (base.replace("https:", "http:"), base + "elsewhere/"):
                    try:
                        project_url(readme, wrong_url)
                    except ValueError:
                        continue
                    raise AssertionError("An address outside the README project was accepted")

                live = verify(base, expected, 0, client)
                assert live["verified_files"] == len(expected) and live["wasm_mime"] == "application/wasm"
                far = next(name for name in expected if name.endswith("hell-land.glb"))
                script = "game/packs/lamplighter/rules.lua"
                faults = {script: "wrong", "zauberer.wasm": "mime", far: "missing", "LICENSE-ART.md": "redirect"}
                server.faults = faults.copy()
                try:
                    verify(base, {name: expected[name] for name in ["index.html", *faults]}, 0, client)
                except PublishedMismatch as exc:
                    assert set(exc.issues) == set(faults)
                    for name in faults:
                        assert name in str(exc), exc
                    for symptom in ("SHA-256", "MIME type", "404", "redirected"):
                        assert symptom in str(exc), exc
                else:
                    raise AssertionError("A changed game passed publication checks")

                server.faults, server.hits = {script: "old_once"}, Counter()
                verify(base, {name: expected[name] for name in ("index.html", script, "client.js")}, 12, client)
                assert server.hits == {"index.html": 1, script: 2, "client.js": 1}, server.hits
                print(f"{len(expected)} files matched over HTTPS. The check caught stale Lua, an absent realm, "
                      "wrong WASM headers and a redirected license, then recovered a delayed edge update.")
            finally:
                server.shutdown()
                thread.join()


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--dist", required=True, type=lambda p: Path(p).resolve())
    check(cli.parse_args().dist)
