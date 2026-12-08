#!/usr/bin/env python3
"""Add a WinAnsi Unicode cmap to PowerPoint Symbol subsets.

PowerPoint sometimes embeds a symbol font subset with only Mac Roman (1,0) and
symbol (3,0) cmaps while declaring /WinAnsiEncoding. Viewers that map the code
through WinAnsi and then look up Unicode fail on codes such as 0xF2 (integral)
and 0xA5 (infinity). This script derives a (3,1) cmap from the Mac Roman one.
"""

import argparse
import io
import sys
from pathlib import Path

import pikepdf
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._c_m_a_p import CmapSubtable


def has_unicode_cmap(font):
    return any(
        (table.platformID == 3 and table.platEncID == 1)
        or (table.platformID == 0 and table.platEncID >= 3)
        for table in font["cmap"].tables
    )


def patch_font(data):
    font = TTFont(io.BytesIO(data))
    if has_unicode_cmap(font):
        return data

    mac = next(
        (
            table
            for table in font["cmap"].tables
            if table.platformID == 1 and table.platEncID == 0
        ),
        None,
    )
    if mac is None:
        return data

    mapping = {}
    for code, glyph_name in mac.cmap.items():
        try:
            char = bytes([code]).decode("cp1252")
        except UnicodeDecodeError:
            continue
        mapping[ord(char)] = glyph_name

    subtable = CmapSubtable.newSubtable(4)
    subtable.platformID = 3
    subtable.platEncID = 1
    subtable.language = 0
    subtable.cmap = mapping
    font["cmap"].tables.append(subtable)
    font["cmap"].tables.sort(key=lambda table: (table.platformID, table.platEncID))

    out = io.BytesIO()
    font.save(out, reorderTables=False)
    return out.getvalue()


def is_winansi(font):
    encoding = font.get("/Encoding")
    if isinstance(encoding, pikepdf.Name):
        return str(encoding) == "/WinAnsiEncoding"
    if isinstance(encoding, pikepdf.Dictionary):
        return str(encoding.get("/BaseEncoding")) == "/WinAnsiEncoding"
    return False


def find_targets(pdf, font_name):
    targets = {}
    for obj in pdf.objects:
        if not isinstance(obj, pikepdf.Dictionary):
            continue
        if str(obj.get("/Type")) != "/Font" or str(obj.get("/Subtype")) != "/TrueType":
            continue
        if not is_winansi(obj):
            continue
        base = str(obj.get("/BaseFont", ""))
        if font_name not in base:
            continue
        descriptor = obj.get("/FontDescriptor")
        if descriptor is None or "/FontFile2" not in descriptor:
            continue
        stream = descriptor["/FontFile2"]
        entry = targets.setdefault(stream.objgen, {"base": base, "descriptors": []})
        entry["descriptors"].append(descriptor)
    return targets


def main():
    parser = argparse.ArgumentParser(
        description="Repair Symbol font subsets that lack a Unicode cmap."
    )
    parser.add_argument("input", type=Path)
    parser.add_argument(
        "-o",
        "--output",
        type=Path,
        help="output PDF (default: <input>.fixed.pdf)",
    )
    parser.add_argument(
        "--font-name",
        default="Symbol",
        help="value to match in /BaseFont (default: Symbol)",
    )
    args = parser.parse_args()

    output = args.output or args.input.with_name(f"{args.input.stem}.fixed.pdf")
    pdf = pikepdf.open(args.input)
    patched = 0

    for entry in find_targets(pdf, args.font_name).values():
        data = entry["descriptors"][0]["/FontFile2"].read_bytes()
        new = patch_font(data)
        if new == data:
            print(
                f"skip {entry['base']}: no Mac Roman cmap or already has a Unicode cmap",
                file=sys.stderr,
            )
            continue
        for descriptor in entry["descriptors"]:
            descriptor["/FontFile2"] = pdf.make_stream(new)
        patched += 1
        print(f"patched {entry['base']}: {len(data)} -> {len(new)} bytes", file=sys.stderr)

    if patched == 0:
        print("no fonts patched", file=sys.stderr)

    pdf.save(output)
    print(output)


if __name__ == "__main__":
    main()
