#!/usr/bin/env python3
"""Generates the mod's poster and Workshop preview from an in-game capture of the action bar.

    python3 tools/make-release-art.py            writes the two files below
    python3 tools/make-release-art.py --out DIR  writes them under DIR instead (a scratch check)

Input:
    workshop/action-bar.png                           the panel cut from a 2560x1440 screenshot: the running action
                                                      (gears), eight queued drinks and a +24 overflow slot

Outputs (paths relative to the repo root):
    Contents/mods/ActionQueueDisplay/42/poster.png    512x512 RGB   mod.info poster=
    workshop/preview.png                              256x256 RGB   Workshop item preview (the in-game uploader
                                                                    demands exactly 256x256 and at most 1000 KB)

The poster shows the whole bar; the preview is too narrow for it at a readable size, so it shows the running action
and the first five queued ones, fading out to the right.

Needs only Python 3 and Pillow. Text uses the first of a few common bold sans-serif fonts that is installed (DejaVu,
Liberation, Noto), else Pillow's built-in font.
"""
import argparse
import os
import sys

try:
    from PIL import Image, ImageDraw, ImageFilter, ImageFont
except ImportError:
    sys.exit("Pillow is required: pip install --user pillow (or your distro's python-pillow package)")

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
BAR_SRC = os.path.join(REPO, "workshop", "action-bar.png")

BG_TOP = (36, 32, 22)
BG_BOTTOM = (12, 11, 9)
GRID = (255, 255, 255, 12)
WHITE = (245, 240, 228)
ACCENT = (64, 168, 240)  # the blue of the gears icon in the bar
MUTED = (170, 160, 140)

# Right edge of the sixth slot in action-bar.png, plus the bar's own padding.
PREVIEW_BAR_WIDTH = 236

FONTS = [
    "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/liberation/LiberationSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    "/usr/share/fonts/noto/NotoSans-Bold.ttf",
    "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf",
]


def font(size):
    for path in FONTS:
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def background(size):
    img = Image.new("RGB", (size, size))
    draw = ImageDraw.Draw(img)
    for y in range(size):
        t = y / (size - 1)
        draw.line([(0, y), (size, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(BG_TOP, BG_BOTTOM)))
    grid = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(grid)
    step = size // 16
    for i in range(0, size, step):
        gdraw.line([(i, 0), (i, size)], fill=GRID)
        gdraw.line([(0, i), (size, i)], fill=GRID)
    img.paste(grid, (0, 0), grid)
    return img


def fade_right(bar, fade_px):
    """Makes the last fade_px columns of bar transparent, left to right."""
    bar = bar.convert("RGBA")
    alpha = Image.new("L", bar.size, 255)
    adraw = ImageDraw.Draw(alpha)
    w = bar.width
    for i in range(fade_px):
        adraw.line([(w - fade_px + i, 0), (w - fade_px + i, bar.height)], fill=round(255 * (1 - (i + 1) / fade_px)))
    bar.putalpha(alpha)
    return bar


def paste_with_shadow(img, bar, pos, radius):
    bar = bar.convert("RGBA")
    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    mask = Image.new("L", bar.size, 0)
    mask.paste(bar.getchannel("A"))
    black = Image.new("RGBA", bar.size, (0, 0, 0, 200))
    shadow.paste(black, (pos[0], pos[1] + radius // 2), mask)
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius))
    img.paste(shadow, (0, 0), shadow)
    img.paste(bar, pos, bar)


def centered_text(draw, y, text, size, fill, size_px):
    f = font(size)
    w = draw.textlength(text, font=f)
    draw.text(((size_px - w) / 2, y), text, font=f, fill=fill)


def poster(src):
    size = 512
    img = background(size)
    scale = 472 / src.width
    bar = src.resize((round(src.width * scale), round(src.height * scale)), Image.LANCZOS)
    paste_with_shadow(img, bar, ((size - bar.width) // 2, 130), 10)
    draw = ImageDraw.Draw(img)
    centered_text(draw, 300, "ACTION QUEUE", 54, WHITE, size)
    centered_text(draw, 364, "DISPLAY", 64, ACCENT, size)
    centered_text(draw, 456, "SEE THE QUEUE  ·  CLICK TO CANCEL", 18, MUTED, size)
    return img


def preview(src):
    size = 256
    img = background(size)
    bar = fade_right(src.crop((0, 0, PREVIEW_BAR_WIDTH, src.height)), 40)
    paste_with_shadow(img, bar, (14, 58), 6)
    draw = ImageDraw.Draw(img)
    centered_text(draw, 160, "ACTION QUEUE", 28, WHITE, size)
    centered_text(draw, 192, "DISPLAY", 32, ACCENT, size)
    return img


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--out", help="write the files under this folder instead of the repo")
    args = parser.parse_args()

    src = Image.open(BAR_SRC).convert("RGB")
    if args.out:
        targets = {"poster": os.path.join(args.out, "poster.png"), "preview": os.path.join(args.out, "preview.png")}
    else:
        targets = {
            "poster": os.path.join(REPO, "Contents", "mods", "ActionQueueDisplay", "42", "poster.png"),
            "preview": os.path.join(REPO, "workshop", "preview.png"),
        }
    for name, make in (("poster", poster), ("preview", preview)):
        os.makedirs(os.path.dirname(targets[name]), exist_ok=True)
        make(src).save(targets[name], optimize=True)
        print("wrote", targets[name])


if __name__ == "__main__":
    main()
