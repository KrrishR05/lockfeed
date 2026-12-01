"""Design sheet for the Buddy mascot (all moods). The geometry here is the reference that the Dart
(lib/ui/buddy.dart) and Kotlin (Overlays.kt) painters mirror.

    python tools/buddy_preview.py   -> build/buddy_sheet.png
"""
import math
import os

from PIL import Image, ImageDraw

INK = (29, 27, 23)
YELLOW = (246, 200, 52)
YELLOW_DARK = (226, 168, 24)
YELLOW_LIGHT = (255, 230, 130)
CHEEK = (240, 128, 96)
PAPER = (246, 240, 225)
CREAM = (243, 236, 216)

SS = 4  # supersample


def buddy(size, mood="happy", bg=PAPER, rim=INK, tilt=-4.0):
    S = size * SS
    img = Image.new("RGBA", (S, S), bg + (255,))
    d = ImageDraw.Draw(img)
    w = S

    def P(x, y):
        # rotate around the centre by `tilt` degrees
        a = math.radians(tilt)
        cx = cy = 0.5
        dx, dy = x - cx, y - cy
        return ((cx + dx * math.cos(a) - dy * math.sin(a)) * w, (cy + dx * math.sin(a) + dy * math.cos(a)) * w)

    def circle(x, y, r, fill=None, outline=None, width=0):
        px, py = P(x, y)
        d.ellipse((px - r * w, py - r * w, px + r * w, py + r * w), fill=fill, outline=outline, width=int(width * w))

    def line(points, width, fill, round_caps=True):
        pts = [P(x, y) for x, y in points]
        d.line(pts, fill=fill, width=max(1, int(width * w)), joint="curve")
        if round_caps:
            for px, py in (pts[0], pts[-1]):
                r = width * w / 2
                d.ellipse((px - r, py - r, px + r, py + r), fill=fill)

    def arc_pts(cx, cy, rx, ry, a0, a1, n=28):
        return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n)))
                for i in range(n + 1)]

    # soft ground shadow
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((0.16 * w, 0.93 * w, 0.84 * w, 0.99 * w), fill=INK + (46,))
    img.alpha_composite(sh)
    d = ImageDraw.Draw(img)

    # shackle: thick dark U with a lighter shine
    sx0, sx1, top, base = 0.30, 0.70, 0.05, 0.48
    cx, r = (sx0 + sx1) / 2, (sx1 - sx0) / 2
    u = [(sx0, base)] + arc_pts(cx, top + r, r, r, 180, 360, 30) + [(sx1, base)]
    line(u, 0.125, rim)
    line([(sx0 + 0.02, 0.36)] + arc_pts(cx, top + r, r - 0.0, r - 0.0, 190, 245, 8)[0:], 0.0, rim, False)
    line(arc_pts(cx, top + r, r, r, 200, 250, 10), 0.028, (92, 86, 76))

    # body: rounded block, slightly wider at the bottom
    bl, bt, br, bb = 0.14, 0.37, 0.86, 0.955
    body = [(bl + 0.03, bt), (br - 0.03, bt), (br, bt + 0.03), (br + 0.005, bb - 0.06), (br - 0.04, bb), (bl + 0.04, bb), (bl - 0.005, bb - 0.06), (bl, bt + 0.03)]
    rad = 0.12

    def rounded_poly(pts, rr, n=8):
        out = []
        m = len(pts)
        for i in range(m):
            p0, p1, p2 = pts[i - 1], pts[i], pts[(i + 1) % m]
            v1 = (p0[0] - p1[0], p0[1] - p1[1])
            v2 = (p2[0] - p1[0], p2[1] - p1[1])
            l1, l2 = math.hypot(*v1), math.hypot(*v2)
            k = min(rr, l1 / 2, l2 / 2)
            a = (p1[0] + v1[0] / l1 * k, p1[1] + v1[1] / l1 * k)
            b = (p1[0] + v2[0] / l2 * k, p1[1] + v2[1] / l2 * k)
            for t in range(n + 1):
                s = t / n
                x = (1 - s) ** 2 * a[0] + 2 * (1 - s) * s * p1[0] + s * s * b[0]
                y = (1 - s) ** 2 * a[1] + 2 * (1 - s) * s * p1[1] + s * s * b[1]
                out.append((x, y))
        return out

    outline = rounded_poly([(x, y) for x, y in [(bl, bt), (br, bt), (br + 0.01, bb), (bl - 0.01, bb)]], rad)
    d.polygon([P(x, y) for x, y in outline], fill=YELLOW)
    # shading: darker lower-right, lighter upper-left (clipped to the body)
    clip = Image.new("L", (S, S), 0)
    ImageDraw.Draw(clip).polygon([P(x, y) for x, y in outline], fill=255)
    shade = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    sd.polygon([P(0.30, bb + 0.02), P(br + 0.02, 0.62), P(br + 0.02, bb + 0.02)], fill=YELLOW_DARK + (255,))
    sd.ellipse(tuple(v for xy in (P(0.15, 0.43), P(0.46, 0.5)) for v in xy), fill=YELLOW_LIGHT + (255,))
    shade.putalpha(Image.composite(shade.getchannel("A"), Image.new("L", (S, S), 0), clip))
    img.alpha_composite(shade)
    d = ImageDraw.Draw(img)
    line(outline + [outline[0]], 0.06, rim)

    # face
    ey = 0.655
    exl, exr = 0.37, 0.63
    ew, eh = 0.052, 0.078

    def eye_open(x, look=(0, 0)):
        px, py = P(x + look[0], ey + look[1])
        d.ellipse((px - ew * w, py - eh * w, px + ew * w, py + eh * w), fill=INK)
        hx, hy = P(x + look[0] - 0.014, ey + look[1] - 0.03)
        d.ellipse((hx - 0.014 * w, hy - 0.014 * w, hx + 0.014 * w, hy + 0.014 * w), fill=(255, 255, 255))

    def spiral(x, y, r, turns=2.2):
        pts = []
        n = 40
        for i in range(n + 1):
            t = i / n
            a = turns * 2 * math.pi * t
            rr = r * t
            pts.append((x + rr * math.cos(a), y + rr * math.sin(a)))
        return pts

    # cheeks
    chk = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    cd = ImageDraw.Draw(chk)
    cal = 150 if mood != "proud" else 200
    for x in (0.275, 0.725):
        px, py = P(x, 0.74)
        cd.ellipse((px - 0.048 * w, py - 0.032 * w, px + 0.048 * w, py + 0.032 * w), fill=CHEEK + (cal,))
    img.alpha_composite(chk)
    d = ImageDraw.Draw(img)

    my = 0.78
    if mood == "happy":
        eye_open(exl); eye_open(exr)
        line(arc_pts(0.5, my - 0.03, 0.085, 0.07, 20, 160), 0.032, INK)
    elif mood == "meh":
        eye_open(exl, (0.008, -0.004)); eye_open(exr, (0.008, -0.004))
        line([(exl - 0.045, ey - 0.12), (exl + 0.045, ey - 0.125)], 0.026, INK)
        line([(exr - 0.045, ey - 0.135), (exr + 0.045, ey - 0.11)], 0.026, INK)
        line([(0.43, my), (0.5, my + 0.008), (0.57, my - 0.01)], 0.03, INK)
    elif mood == "tired":
        for x in (exl, exr):
            px, py = P(x, ey)
            d.ellipse((px - ew * w, py - eh * w, px + ew * w, py + eh * w), fill=INK)
            # heavy lids
            d.pieslice((px - ew * w - 3, py - eh * w - 3, px + ew * w + 3, py + eh * w + 3), 180, 360, fill=YELLOW_DARK)
            line([(x - ew - 0.012, ey - 0.002), (x + ew + 0.012, ey - 0.002)], 0.03, INK)
        line(arc_pts(0.5, my + 0.01, 0.045, 0.035, 0, 360, 16), 0.026, INK)
        # sleepy z's
        for i, (zx, zy, zs) in enumerate(((0.80, 0.30, 0.07), (0.88, 0.2, 0.05))):
            line([(zx - zs, zy - zs), (zx + zs, zy - zs), (zx - zs, zy + zs), (zx + zs, zy + zs)], 0.022, INK)
    elif mood == "dizzy":
        for x in (exl, exr):
            line(spiral(x, ey, 0.062), 0.024, INK)
        line([(0.42, my), (0.46, my - 0.018), (0.5, my), (0.54, my - 0.018), (0.58, my)], 0.028, INK)
        # sweat drop
        dx, dy = 0.83, 0.5
        d.polygon([P(dx, dy - 0.08), P(dx - 0.045, dy + 0.02), P(dx + 0.045, dy + 0.02)], fill=(120, 200, 255))
        circle(dx, dy + 0.02, 0.045, fill=(120, 200, 255))
        circle(dx - 0.012, dy + 0.012, 0.012, fill=(255, 255, 255))
    elif mood == "proud":
        for x in (exl, exr):
            line(arc_pts(x, ey + 0.03, 0.05, 0.06, 200, 340), 0.03, INK)
        # open smile
        pts = arc_pts(0.5, my - 0.045, 0.095, 0.095, 10, 170, 24)
        d.polygon([P(x, y) for x, y in pts], fill=INK)
        tx, ty = P(0.5, my + 0.03)
        d.ellipse((tx - 0.04 * w, ty - 0.022 * w, tx + 0.04 * w, ty + 0.026 * w), fill=(238, 120, 110))
        # sparkles
        for sx, sy, s in ((0.14, 0.30, 0.06), (0.88, 0.34, 0.045)):
            line([(sx, sy - s), (sx, sy + s)], 0.024, INK)
            line([(sx - s, sy), (sx + s, sy)], 0.024, INK)
    return img.resize((size, size), Image.LANCZOS)


def main():
    moods = ["happy", "meh", "tired", "dizzy", "proud"]
    sheet = Image.new("RGB", (5 * 300, 300 + 140), PAPER)
    for i, m in enumerate(moods):
        sheet.paste(buddy(280, m).convert("RGB"), (i * 300 + 10, 10))
        # small sizes on a dark pill, as in the counter
        pill = Image.new("RGB", (280, 110), (21, 19, 16))
        pill.paste(buddy(76, m, bg=(21, 19, 16), rim=CREAM).convert("RGB"), (10, 17))
        sheet.paste(pill, (i * 300 + 10, 300 + 10))
    os.makedirs("build", exist_ok=True)
    sheet.save("build/buddy_sheet.png")
    print("build/buddy_sheet.png")


if __name__ == "__main__":
    main()
