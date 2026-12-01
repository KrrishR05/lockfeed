"""Build Android launcher icons, the Play Store icon and the in-app logo from
assets/brand/icon_source.webp (the hand-drawn padlock tile).

    python tools/make_icons.py
"""
import os

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
src = Image.open(os.path.join(ROOT, "assets", "brand", "icon_source.webp")).convert("RGB")

# Inside of the drawn tile (just within its black outline) and the whole tile.
inner = src.crop((224, 202, 1013, 1022)).resize((800, 800), Image.LANCZOS)
tile_box = (204, 182, 1032, 1042)
bg_color = tuple(int(c) for c in inner.resize((1, 1), Image.BOX).getpixel((0, 0)))
bg_color = (243, 236, 216)


def rounded(img, radius_ratio=0.22):
    w, h = img.size
    mask = Image.new("L", (w * 4, h * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w * 4 - 1, h * 4 - 1), int(w * 4 * radius_ratio), fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask.resize((w, h), Image.LANCZOS))
    return out


def feathered(img, feather=0.08):
    w, h = img.size
    m = int(w * feather)
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rectangle((m, m, w - m, h - m), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(m * 0.6))
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


# Legacy square + round icons (pre-adaptive launchers).
legacy = rounded(inner, 0.2)
round_icon = inner.convert("RGBA")
cmask = Image.new("L", (3200, 3200), 0)
ImageDraw.Draw(cmask).ellipse((0, 0, 3199, 3199), fill=255)
round_icon.putalpha(cmask.resize(inner.size, Image.LANCZOS))

sizes = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
for d, s in sizes.items():
    folder = os.path.join(RES, f"mipmap-{d}")
    os.makedirs(folder, exist_ok=True)
    legacy.resize((s, s), Image.LANCZOS).save(os.path.join(folder, "ic_launcher.png"))
    round_icon.resize((s, s), Image.LANCZOS).save(os.path.join(folder, "ic_launcher_round.png"))
    # Adaptive foreground: 108dp canvas, artwork scaled into the safe zone.
    fs = int(s * 108 / 48)
    fg = Image.new("RGBA", (fs, fs), (0, 0, 0, 0))
    art = feathered(inner).resize((int(fs * 0.6), int(fs * 0.6)), Image.LANCZOS)
    off = (fs - art.size[0]) // 2
    fg.alpha_composite(art, (off, off))
    fg.save(os.path.join(folder, "ic_launcher_foreground.png"))

anydpi = os.path.join(RES, "mipmap-anydpi-v26")
os.makedirs(anydpi, exist_ok=True)
xml = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
"""
for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
    with open(os.path.join(anydpi, name), "w", encoding="utf-8") as f:
        f.write(xml)
with open(os.path.join(RES, "values", "ic_launcher_background.xml"), "w", encoding="utf-8") as f:
    f.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
            '    <color name="ic_launcher_background">#%02X%02X%02X</color>\n</resources>\n' % bg_color)

# Play Store listing icon: 512×512, full square (Play applies its own mask).
inner.resize((512, 512), Image.LANCZOS).save(os.path.join(ROOT, "assets", "brand", "play_store_icon_512.png"))
# In-app logo: the whole tile on transparent background.
tile = src.crop(tile_box).resize((512, 532), Image.LANCZOS)
tmask = Image.new("L", (src.size), 0)
ImageDraw.Draw(tmask).rounded_rectangle((210, 188, 1026, 1036), 150, fill=255)
logo = src.convert("RGBA")
logo.putalpha(tmask)
logo.crop((206, 184, 1030, 1040)).resize((384, 399), Image.LANCZOS).save(os.path.join(ROOT, "assets", "brand", "logo.png"))
print("icons written; background", bg_color)
