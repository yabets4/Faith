"""Draws the Faith logo and writes every platform icon.

Run from the project root:  python tool/make_logo.py
Needs Pillow. Everything is drawn at 4096px and scaled down for clean edges.
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

S = 4096
INDIGO_TOP = (45, 58, 128)
INDIGO_BOTTOM = (18, 24, 58)
GOLD = (240, 190, 90)
GOLD_LIGHT = (255, 224, 150)
PAGE = (255, 247, 228)
PAGE_SHADE = (236, 220, 186)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(size, top, bottom):
    g = Image.new("RGB", (1, size))
    for y in range(size):
        g.putpixel((0, y), lerp(top, bottom, y / (size - 1)))
    return g.resize((size, size))


def glyph(size=S, scale=1.0):
    """Book + cross + glow on a transparent layer. scale shrinks the art
    toward the centre (used for the Android adaptive safe zone)."""
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))

    def P(x, y):  # design coords are 0..1
        cx = 0.5 + (x - 0.5) * scale
        cy = 0.5 + (y - 0.5) * scale
        return (cx * size, cy * size)

    # Soft light behind the cross.
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gx, gy = P(0.5, 0.40)
    for i in range(60, 0, -1):
        r = size * 0.36 * scale * i / 60
        a = int(120 * (1 - i / 60) ** 1.4)
        gd.ellipse([gx - r, gy - r, gx + r, gy + r], fill=GOLD_LIGHT + (a,))
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.02))
    layer = Image.alpha_composite(layer, glow)

    d = ImageDraw.Draw(layer)

    # Cross rising out of the book.
    w = 0.075
    d.rounded_rectangle([*P(0.5 - w / 2, 0.13), *P(0.5 + w / 2, 0.62)],
                        radius=size * 0.012 * scale, fill=GOLD)
    d.rounded_rectangle([*P(0.36, 0.25), *P(0.64, 0.25 + w)],
                        radius=size * 0.012 * scale, fill=GOLD)

    # Open book: two curved pages meeting at the spine.
    def page(side):
        pts = []
        sgn = -1 if side == "left" else 1
        steps = 48
        # top edge: from spine outward, gently curved
        for i in range(steps + 1):
            t = i / steps
            x = 0.5 + sgn * (0.29 * t)
            y = 0.60 - 0.05 * math.sin(t * math.pi * 0.9) + 0.02 * t
            pts.append(P(x, y))
        # outer edge down
        pts.append(P(0.5 + sgn * 0.29, 0.79))
        # bottom edge back to spine, dipping at spine
        for i in range(steps, -1, -1):
            t = i / steps
            x = 0.5 + sgn * (0.29 * t)
            y = 0.79 - 0.03 * math.sin(t * math.pi * 0.9) + 0.03 * (1 - t)
            pts.append(P(x, y))
        return pts

    # Gold cover peeking under the pages.
    d.polygon([P(0.19, 0.64), P(0.5, 0.70), P(0.81, 0.64),
               P(0.81, 0.825), P(0.5, 0.855), P(0.19, 0.825)], fill=GOLD)

    d.polygon(page("left"), fill=PAGE)
    d.polygon(page("right"), fill=PAGE_SHADE)

    # Page lines.
    lw = max(2, int(size * 0.006 * scale))
    for k in range(3):
        y0 = 0.66 + k * 0.035
        for sgn in (-1, 1):
            a = P(0.5 + sgn * 0.06, y0 + 0.01)
            b = P(0.5 + sgn * 0.24, y0 - 0.005)
            d.line([a, b], fill=(205, 180, 130, 255), width=lw)

    # Spine.
    d.line([P(0.5, 0.60), P(0.5, 0.82)], fill=(196, 150, 70, 255), width=int(size * 0.01 * scale))
    return layer


def full_icon(size=S, rounded=True):
    bg = gradient(size, INDIGO_TOP, INDIGO_BOTTOM).convert("RGBA")
    icon = Image.alpha_composite(bg, glyph(size))
    if rounded:
        mask = Image.new("L", (size, size), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1],
                                               radius=int(size * 0.225), fill=255)
        out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        out.paste(icon, (0, 0), mask)
        return out
    return icon


def save(img, path, px):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.resize((px, px), Image.LANCZOS).save(path)
    print("wrote", path)


def main():
    rounded = full_icon(rounded=True)
    square = full_icon(rounded=False).convert("RGB")  # iOS/macOS mask it themselves

    # In-app logo + source art.
    save(rounded, "lib/assets/app_icon/app_icon.png", 1024)
    save(glyph(), "lib/assets/app_icon/app_logo_glyph.png", 1024)

    # Android legacy + adaptive foreground (art scaled into the 66% safe zone).
    android = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    fg = glyph(scale=0.62)
    for d, px in android.items():
        base = f"android/app/src/main/res/mipmap-{d}"
        save(rounded, f"{base}/ic_launcher.png", px)
        save(fg, f"{base}/ic_launcher_foreground.png", int(px * 108 / 48))

    # iOS.
    ios = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    for name, px in {
        "Icon-App-20x20@1x.png": 20, "Icon-App-20x20@2x.png": 40, "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29, "Icon-App-29x29@2x.png": 58, "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40, "Icon-App-40x40@2x.png": 80, "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120, "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76, "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167, "Icon-App-1024x1024@1x.png": 1024,
    }.items():
        save(square, f"{ios}/{name}", px)

    # macOS (Big Sur style: rounded tile with margin).
    mac = "macos/Runner/Assets.xcassets/AppIcon.appiconset"
    mac_art = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    inner = rounded.resize((int(S * 0.82), int(S * 0.82)), Image.LANCZOS)
    mac_art.paste(inner, ((S - inner.width) // 2, (S - inner.height) // 2), inner)
    for px in (16, 32, 64, 128, 256, 512, 1024):
        save(mac_art, f"{mac}/app_icon_{px}.png", px)

    # Web.
    save(rounded, "web/favicon.png", 32)
    save(rounded, "web/icons/Icon-192.png", 192)
    save(rounded, "web/icons/Icon-512.png", 512)
    mask_bg = gradient(S, INDIGO_TOP, INDIGO_BOTTOM).convert("RGBA")
    maskable = Image.alpha_composite(mask_bg, glyph(scale=0.8))
    save(maskable, "web/icons/Icon-maskable-192.png", 192)
    save(maskable, "web/icons/Icon-maskable-512.png", 512)

    # Windows .ico with the usual sizes.
    ico = "windows/runner/resources/app_icon.ico"
    rounded.resize((256, 256), Image.LANCZOS).save(
        ico, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print("wrote", ico)


if __name__ == "__main__":
    main()
