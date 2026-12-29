#!/usr/bin/env python3
"""Rewrite a Godot web export so browsers fetch fresh files after each deploy."""

from __future__ import annotations

import hashlib
import os
import pathlib
import sys


CACHE_META = (
    '<meta http-equiv="Cache-Control" content="no-cache, no-store, must-revalidate">\n'
    '\t\t<meta http-equiv="Pragma" content="no-cache">\n'
    '\t\t<meta http-equiv="Expires" content="0">'
)


def file_token(path: pathlib.Path) -> str:
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    return digest[:12]


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: cache_bust_web.py <export-dir>", file=sys.stderr)
        return 2
    export_dir = pathlib.Path(sys.argv[1])
    html_path = export_dir / "index.html"
    js_path = export_dir / "index.js"
    pck_path = export_dir / "index.pck"
    wasm_path = export_dir / "index.wasm"
    for required in (html_path, js_path, pck_path, wasm_path):
        if not required.is_file():
            print(f"missing export file: {required}", file=sys.stderr)
            return 1

    build_id = os.environ.get("GITHUB_SHA", "")[:12]
    if not build_id:
        build_id = file_token(pck_path)

    html = html_path.read_text(encoding="utf-8")
    if "Cache-Control" not in html:
        html = html.replace("<title>", CACHE_META + "\n\t\t<title>", 1)
    html = html.replace('src="index.js"', f'src="index.js?v={build_id}"')
    html = html.replace('"index.pck"', f'"index.pck?v={build_id}"')
    html = html.replace('"index.wasm"', f'"index.wasm?v={build_id}"')
    html_path.write_text(html, encoding="utf-8")

    js = js_path.read_text(encoding="utf-8")
    # Godot loads the pack and wasm from the executable basename. Append the
    # deploy token so GitHub Pages/browser caches cannot reuse the previous pack.
    js = js.replace("index.pck", f"index.pck?v={build_id}")
    js = js.replace("index.wasm", f"index.wasm?v={build_id}")
    js_path.write_text(js, encoding="utf-8")
    print(f"CACHE_BUST_OK v={build_id}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
