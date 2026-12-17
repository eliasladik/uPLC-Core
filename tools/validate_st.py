#!/usr/bin/env python3
"""Static sanity checker for uPLC-Core OpenPLC Editor v4 library repository.

Checks:
  - Valid OpenPLC JSON manifests (project.json, library.json, devices/*.json)
  - Matching plc-library project type and required library.json fields
  - Pure ASCII encoding on all .st files
  - No '//' comments (strict IEC 61131-3 uses '(* ... *)')
  - Balanced comments (* ... *) and POU/VAR/IF/CASE blocks
  - Every file in pous/function-blocks/<Name>.st declares FUNCTION_BLOCK <Name> on line 1
"""

import glob
import json
import os
import re
import sys


def strip_comments(text: str) -> str:
    depth = 0
    out = []
    i = 0
    n = len(text)
    while i < n:
        if text[i : i + 2] == "(*":
            depth += 1
            i += 2
        elif text[i : i + 2] == "*)":
            depth -= 1
            if depth < 0:
                raise ValueError("Unmatched closing comment '*)'")
            i += 2
        else:
            if depth == 0:
                out.append(text[i])
            i += 1
    if depth != 0:
        raise ValueError("Unclosed comment '(*'")
    return "".join(out)


def check_st_file(path: str, is_fb_dir: bool = False) -> list[str]:
    errors = []
    raw = open(path, "rb").read()
    try:
        text = raw.decode("ascii")
    except UnicodeDecodeError as exc:
        return [f"Non-ASCII byte found: {exc}"]

    if is_fb_dir:
        stem = os.path.splitext(os.path.basename(path))[0]
        first_line = text.splitlines()[0].strip() if text.splitlines() else ""
        if first_line != f"FUNCTION_BLOCK {stem}":
            errors.append(
                f"Expected line 1 to be 'FUNCTION_BLOCK {stem}', got {first_line!r}"
            )

    try:
        code = strip_comments(text)
    except ValueError as exc:
        return [str(exc)]

    if "//" in code:
        errors.append("Found '//' comment; use '(* ... *)' for IEC 61131-3 compatibility")

    pairs = [
        (r"\bVAR(?:_INPUT|_OUTPUT|_IN_OUT|_TEMP|_GLOBAL)?\b", r"\bEND_VAR\b", "VAR/END_VAR"),
        (r"\bIF\b", r"\bEND_IF\b", "IF/END_IF"),
        (r"\bCASE\b", r"\bEND_CASE\b", "CASE/END_CASE"),
        (r"\bFUNCTION_BLOCK\b", r"\bEND_FUNCTION_BLOCK\b", "FUNCTION_BLOCK/END_FUNCTION_BLOCK"),
        (r"\bPROGRAM\b", r"\bEND_PROGRAM\b", "PROGRAM/END_PROGRAM"),
    ]
    for open_pat, close_pat, label in pairs:
        n_open = len(re.findall(open_pat, code))
        n_close = len(re.findall(close_pat, code))
        if n_open != n_close:
            errors.append(f"Unbalanced {label}: {n_open} open vs {n_close} close")

    return errors


def check_json_files(root: str) -> int:
    failed = 0
    json_paths = [
        "project.json",
        "library.json",
        "devices/pin-mapping.json",
        "devices/configuration.json",
    ]
    for rel in json_paths:
        full = os.path.join(root, rel)
        try:
            data = json.load(open(full, "r", encoding="utf-8"))
        except Exception as exc:
            print(f"[FAIL] {rel} ({exc})")
            failed += 1
            continue

        if rel == "project.json" and data.get("meta", {}).get("type") != "plc-library":
            print(f"[FAIL] {rel} (meta.type must be 'plc-library')")
            failed += 1
            continue
        if rel == "library.json" and not all(
            k in data for k in ("name", "displayName", "version", "namespace")
        ):
            print(f"[FAIL] {rel} (missing required metadata fields)")
            failed += 1
            continue
        print(f"[ OK ] {rel}")
    return failed


def main() -> int:
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    failed = check_json_files(root)

    fb_files = sorted(glob.glob(os.path.join(root, "pous", "function-blocks", "*.st")))
    other_files = sorted(
        f
        for p in [
            os.path.join(root, "dist", "*.st"),
            os.path.join(root, "examples", "*.st"),
        ]
        for f in glob.glob(p)
    )

    if not fb_files:
        print("No .st function blocks found in pous/function-blocks/.")
        return 1

    for fpath in fb_files:
        rel = os.path.relpath(fpath, root)
        errs = check_st_file(fpath, is_fb_dir=True)
        if errs:
            failed += 1
            print(f"[FAIL] {rel}")
            for e in errs:
                print(f"       - {e}")
        else:
            print(f"[ OK ] {rel}")

    for fpath in other_files:
        rel = os.path.relpath(fpath, root)
        errs = check_st_file(fpath, is_fb_dir=False)
        if errs:
            failed += 1
            print(f"[FAIL] {rel}")
            for e in errs:
                print(f"       - {e}")
        else:
            print(f"[ OK ] {rel}")

    total = 4 + len(fb_files) + len(other_files)
    print(f"\nChecked {total} file(s), {failed} failed.")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
