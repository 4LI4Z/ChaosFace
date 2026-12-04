"""Generates the bitmap fonts (BMFont .fnt + .png) for one screen resolution.

Text fonts (Jersey 10, Hack) are rendered from the TTF files of the 40C3
style guide. The icon and Lucky Cat glyph fonts are rescaled from an existing
resolution, because their atlases are the only source kept in this repo.

    uv run --with pillow python tools/genfonts.py FONT_DIR SIZE [SOURCE_SIZE]

FONT_DIR holds Hack-Regular.ttf, Hack-Bold.ttf and
jersey-10-latin-400-normal.ttf (folder fonts/ of the style guide zip).
SIZE is the screen size in pixels (e.g. 390), SOURCE_SIZE the existing
resources-round-NxN folder to rescale the icon fonts from (default: the
closest one).
"""

import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXISTING = [416, 454]

# font size relative to the screen height, measured from the 416/454 sets
TEXT_FONTS = [
    # name,      face name,      ttf file,                          ratio,   charset
    ("timefont",  "Jersey10",     "jersey-10-latin-400-normal.ttf",  0.3966, "hex"),
    ("aodfont",   "Jersey10",     "jersey-10-latin-400-normal.ttf",  0.2644, "hex"),
    ("headfont",  "Jersey10",     "jersey-10-latin-400-normal.ttf",  0.0862, "ascii"),
    ("datafont",  "Hack-Bold",    "Hack-Bold.ttf",                   0.0482, "ascii"),
    ("smallfont", "Hack-Regular", "Hack-Regular.ttf",                0.0412, "ascii"),
]
GLYPH_FONTS = ["iconfont", "iconsmall", "catfont"]

ATLAS_W = 512


def charset(kind):
    if kind == "hex":
        return [ord(c) for c in "0123456789ABCDEF: "]
    return list(range(32, 127))


def pow2(n):
    p = 32
    while p < n:
        p *= 2
    return p


def pack(cells):
    """cells: list of (id, image, meta). Shelf packing with 2 px spacing."""
    x, y, row_h = 1, 1, 0
    placed = []
    for cid, img, meta in cells:
        w, h = img.size
        if x + w + 1 > ATLAS_W:
            x, y, row_h = 1, y + row_h + 2, 0
        placed.append((cid, img, meta, x, y))
        x += w + 2
        row_h = max(row_h, h)
    atlas = Image.new("RGBA", (ATLAS_W, pow2(y + row_h + 1)), (0, 0, 0, 0))
    for cid, img, meta, px, py in placed:
        atlas.paste(img, (px, py))
    return atlas, placed


def write_font(out_dir, name, face, size, line_h, base, cells):
    atlas, placed = pack(cells)
    atlas.save(os.path.join(out_dir, name + ".png"))
    lines = [
        'info face="%s" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 '
        "padding=0,0,0,0 spacing=1,1" % (face, size),
        "common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0"
        % (line_h, base, ATLAS_W, atlas.size[1]),
        'page id=0 file="%s.png"' % name,
        "chars count=%d" % len(placed),
    ]
    for cid, img, meta, px, py in placed:
        lines.append(
            "char id=%d x=%d y=%d width=%d height=%d xoffset=0 yoffset=%d xadvance=%d page=0 chnl=15"
            % (cid, px, py, img.size[0], img.size[1], meta["yoff"], meta["adv"])
        )
    with open(os.path.join(out_dir, name + ".fnt"), "w") as f:
        f.write("\n".join(lines) + "\n")


def render_text(out_dir, font_dir, screen, name, face, ttf, ratio, kind):
    size = round(screen * ratio)
    font = ImageFont.truetype(os.path.join(font_dir, ttf), size)
    ascent, descent = font.getmetrics()
    cells = []
    for cid in charset(kind):
        ch = chr(cid)
        adv = round(font.getlength(ch))
        l, t, r, b = font.getbbox(ch)
        if r <= l or b <= t:  # blank glyph (space)
            cells.append((cid, Image.new("RGBA", (adv, 1), (0, 0, 0, 0)), {"yoff": ascent, "adv": adv}))
            continue
        w = max(adv, r)
        img = Image.new("RGBA", (w, b - t), (255, 255, 255, 0))
        mask = Image.new("L", img.size, 0)
        ImageDraw.Draw(mask).text((0, -t), ch, font=font, fill=255)
        img.putalpha(mask)
        cells.append((cid, img, {"yoff": t, "adv": adv}))
    line_h, base = ascent + descent, ascent
    if kind == "hex":
        # digits only: trim the line to the glyphs plus 3 px above and below,
        # so that vertical centering centers the digits themselves
        inked = [c for c in cells if c[1].size[1] > 1]
        top = min(c[2]["yoff"] for c in inked)
        bottom = max(c[2]["yoff"] + c[1].size[1] for c in inked)
        shift = 3 - top
        for c in cells:
            c[2]["yoff"] += shift
        line_h, base = bottom - top + 6, ascent + shift
    write_font(out_dir, name, face, size, line_h, base, cells)


def parse_fnt(path):
    with open(path) as f:
        text = f.read()
    kv = lambda line: dict(re.findall(r'(\w+)="?([^"\s]*)"?', line))
    lines = text.splitlines()
    info, common = kv(lines[0]), kv(lines[1])
    chars = [kv(l) for l in lines if l.startswith("char ")]
    return info, common, chars


def rescale_glyphs(out_dir, src_dir, name, scale):
    info, common, chars = parse_fnt(os.path.join(src_dir, name + ".fnt"))
    atlas = Image.open(os.path.join(src_dir, name + ".png")).convert("RGBA")
    size = round(int(info["size"]) * scale)
    cells = []
    for c in chars:
        x, y, w, h = (int(c[k]) for k in ("x", "y", "width", "height"))
        nw = max(1, round(w * scale))
        img = atlas.crop((x, y, x + w, y + h)).resize((nw, size), Image.LANCZOS)
        adv = round(int(c["xadvance"]) * scale)
        cells.append((int(c["id"]), img, {"yoff": 0, "adv": adv}))
    write_font(out_dir, name, info["face"], size, size, size, cells)


def main():
    font_dir = sys.argv[1]
    screen = int(sys.argv[2])
    src = int(sys.argv[3]) if len(sys.argv) > 3 else min(EXISTING, key=lambda s: abs(s - screen))
    out_dir = os.path.join(ROOT, "resources-round-%dx%d" % (screen, screen), "fonts")
    src_dir = os.path.join(ROOT, "resources-round-%dx%d" % (src, src), "fonts")
    os.makedirs(out_dir, exist_ok=True)
    for name, face, ttf, ratio, kind in TEXT_FONTS:
        render_text(out_dir, font_dir, screen, name, face, ttf, ratio, kind)
    for name in GLYPH_FONTS:
        rescale_glyphs(out_dir, src_dir, name, screen / src)
    with open(os.path.join(src_dir, "fonts.xml")) as f:
        xml = f.read()
    with open(os.path.join(out_dir, "fonts.xml"), "w") as f:
        f.write(xml)
    print("wrote", out_dir)


if __name__ == "__main__":
    main()
