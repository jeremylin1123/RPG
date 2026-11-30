"""Build small stones, sea props, fruit and the modular cabin kit.

Inputs: art/source (CC0 downloads, see docs/asset-credits.md) and assets/meadow.
Everything else is drawn here. Needs Pillow, numpy and playwright (Chromium).
Run from the repository root: python tools/build_decor_assets.py
"""
import math
import os
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art/source"
MEADOW = ROOT / "assets/meadow"
DECOR = ROOT / "assets/decor"
BUILD = ROOT / "assets/building"
OUTLINE = "#3a2413"


def trim(im, pad=2):
    box = im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    im = im.crop(box)
    out = Image.new("RGBA", (im.width + pad * 2, im.height + pad * 2))
    out.paste(im, (pad, pad))
    return out


def fit(im, width=None, height=None):
    k = width / im.width if width else height / im.height
    # Resize premultiplied so edges keep their colour.
    a = np.asarray(im).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    size = (max(1, round(im.width * k)), max(1, round(im.height * k)))
    chans = [np.asarray(Image.fromarray(a[..., i]).resize(size, Image.LANCZOS)) for i in range(4)]
    b = np.clip(np.stack(chans, -1), 0, 1)
    b[..., :3] = np.where(b[..., 3:] > 0.004, b[..., :3] / np.maximum(b[..., 3:], 0.004), 0)
    return Image.fromarray(np.uint8(np.clip(b, 0, 1) * 255 + 0.5))


def hsv_shift(im, hue=0.0, sat=1.0, val=1.0):
    a = np.array(im)
    hsv = np.asarray(Image.fromarray(a[..., :3]).convert("HSV")).astype(float)
    hsv[..., 0] = (hsv[..., 0] + hue * 255) % 256
    hsv[..., 1] = np.clip(hsv[..., 1] * sat, 0, 255)
    hsv[..., 2] = np.clip(hsv[..., 2] * val, 0, 255)
    a[..., :3] = np.asarray(Image.fromarray(np.uint8(hsv), "HSV").convert("RGB"))
    return Image.fromarray(a)


def stones():
    rock = Image.open(MEADOW / "rock.png").convert("RGBA")
    rock_b = Image.open(MEADOW / "rock_b.png").convert("RGBA")
    fit(rock, width=52).save(DECOR / "pebble_a.png")
    fit(rock_b, width=40).save(DECOR / "pebble_b.png")
    cluster = Image.new("RGBA", (112, 62))
    for source, width, x, y, flip in [(rock_b, 40, 34, 4, False), (rock, 46, 4, 22, True), (rock, 54, 52, 22, False), (rock_b, 26, 38, 38, True)]:
        piece = fit(source, width=width)
        if flip:
            piece = piece.transpose(Image.FLIP_LEFT_RIGHT)
        cluster.alpha_composite(piece, (x, y))
    trim(cluster).save(DECOR / "pebble_cluster.png")
    for name, source in (("reef_a", rock), ("reef_b", rock_b)):
        wet = hsv_shift(source, hue=0.0, sat=0.35, val=0.9)
        a = np.array(wet).astype(float)
        h = a.shape[0]
        # Cooler and darker towards the waterline.
        t = np.clip((np.arange(h) / h - 0.35) / 0.5, 0, 1)[:, None, None]
        a[..., :3] = a[..., :3] * (1 - 0.42 * t) + np.array([38, 92, 112]) * 0.42 * t
        wet = Image.fromarray(np.uint8(a))
        canvas = Image.new("RGBA", (wet.width + 36, wet.height + 18))
        foam = Image.new("RGBA", (canvas.width * 4, canvas.height * 4))
        d = ImageDraw.Draw(foam)
        rng = np.random.default_rng(len(name) + wet.width)
        cx, cy = foam.width / 2, (wet.height - 8) * 4
        for ring, alpha in ((1.0, 120), (0.88, 225)):
            pts = []
            for i in range(60):
                ang = i / 60 * math.tau
                wob = 1 + 0.06 * math.sin(ang * 5 + ring * 9) + rng.normal(0, 0.012)
                pts.append((cx + math.cos(ang) * foam.width * 0.46 * ring * wob, cy + math.sin(ang) * 74 * ring * wob))
            d.polygon(pts, fill=(235, 250, 248, alpha))
        canvas.alpha_composite(fit(foam.filter(ImageFilter.GaussianBlur(5)), width=canvas.width))
        canvas.alpha_composite(wet, (18, 0))
        # Water laps over the foot of the stone.
        lap = Image.new("RGBA", foam.size)
        ImageDraw.Draw(lap).arc([cx - foam.width * 0.37, cy - 64, cx + foam.width * 0.37, cy + 46], 12, 168, fill=(240, 252, 250, 235), width=14)
        canvas.alpha_composite(fit(lap.filter(ImageFilter.GaussianBlur(3)), width=canvas.width))
        trim(canvas).save(DECOR / f"{name}.png")


def fruit():
    pick = {"fruit_orange": ("set1_01", 34, None), "fruit_lemon": ("set1_02", 36, None), "fruit_grape": ("set1_03", 42, None),
            "fruit_banana": ("set1_04", 42, None), "fruit_green_apple": ("set1_10", 32, None), "fruit_apple": ("set1_10", 32, "red")}
    for name, (file, width, tint) in pick.items():
        im = Image.open(SRC / "fruit" / f"{file}.png").convert("RGBA")
        if tint:
            a = np.array(im)
            hsv = np.asarray(Image.fromarray(a[..., :3]).convert("HSV")).astype(float)
            skin = (hsv[..., 0] > 40) & (hsv[..., 0] < 110) & (hsv[..., 1] > 60)
            skin[: int(im.height * 0.2)] = False
            # Green skin to apple red, keeping a warm blush in the light areas.
            hsv[..., 0] = np.where(skin, (252 + np.clip(hsv[..., 2] - 190, 0, 40) * 0.25) % 256, hsv[..., 0])
            hsv[..., 1] = np.where(skin, np.clip(hsv[..., 1] * 1.05, 0, 255), hsv[..., 1])
            a[..., :3] = np.asarray(Image.fromarray(np.uint8(hsv), "HSV").convert("RGB"))
            im = Image.fromarray(a)
        small = fit(trim(im), width=width)
        # A thin dark rim so fruit reads against leaves.
        rim = Image.new("RGBA", (small.width + 4, small.height + 4))
        alpha = Image.new("L", rim.size)
        alpha.paste(small.getchannel("A"), (2, 2))
        grown = alpha.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(0.6))
        rim.paste(Image.new("RGBA", rim.size, (52, 30, 16, 255)), (0, 0), grown.point(lambda v: int(v * 0.85)))
        rim.alpha_composite(small, (2, 2))
        rim.save(DECOR / f"{name}.png")


def star_path(cx, cy, r_out, r_in, n=5, tilt=-90):
    pts = []
    for i in range(n * 2):
        ang = math.radians(tilt + i * 180 / n)
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r * 0.86))
    d = ""
    for i in range(0, len(pts), 2):
        tip, valley, nxt = pts[i], pts[i + 1], pts[(i + 2) % len(pts)]
        if i == 0:
            d += f"M{tip[0]:.1f},{tip[1]:.1f} "
        d += f"Q{valley[0]:.1f},{valley[1]:.1f} {nxt[0]:.1f},{nxt[1]:.1f} "
    return d + "Z"


def sea_svgs():
    s = f'stroke="{OUTLINE}" stroke-linejoin="round" stroke-linecap="round"'
    grad = lambda i, a, b, c, kind="linear": (
        f'<linearGradient id="{i}" x1="0" y1="0" x2="0.7" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="0.5" stop-color="{b}"/><stop offset="1" stop-color="{c}"/></linearGradient>'
        if kind == "linear" else
        f'<radialGradient id="{i}" cx="0.38" cy="0.3" r="0.8"><stop offset="0" stop-color="{a}"/><stop offset="0.5" stop-color="{b}"/><stop offset="1" stop-color="{c}"/></radialGradient>')
    out = {}
    # starfish
    dots = "".join(f'<circle cx="{100 + math.cos(math.radians(-90 + k * 72)) * r:.1f}" cy="{104 + math.sin(math.radians(-90 + k * 72)) * r * .86:.1f}" r="{4.6 - r / 34:.1f}" fill="#ffe0b0" opacity=".85"/>' for k in range(5) for r in (14, 30, 46, 62))
    out["starfish"] = (46, f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200"><defs>{grad("g", "#ffb37a", "#e8743f", "#b3451f", "r")}</defs><path d="{star_path(100, 104, 92, 22)}" fill="url(#g)" {s} stroke-width="8"/>{dots}</svg>')
    # scallop
    ribs, n = "", 8
    for i in range(n + 1):
        t = -62 + i * 124 / n
        x = 100 + math.sin(math.radians(t)) * 88
        y = 150 - math.cos(math.radians(t)) * 116
        ribs += f'<path d="M100,152 Q{(100 + x) / 2 + (x - 100) * .12:.1f},{(152 + y) / 2:.1f} {x:.1f},{y:.1f}" fill="none" stroke="#a4563f" stroke-width="4" opacity=".75"/>'
    edge = "M100,156 L" + f"{100 + math.sin(math.radians(-62)) * 88:.1f},{150 - math.cos(math.radians(-62)) * 116:.1f} "
    for i in range(n):
        a0, a1 = -62 + i * 124 / n, -62 + (i + 1) * 124 / n
        am = (a0 + a1) / 2
        edge += f"Q{100 + math.sin(math.radians(am)) * 102:.1f},{150 - math.cos(math.radians(am)) * 136:.1f} {100 + math.sin(math.radians(a1)) * 88:.1f},{150 - math.cos(math.radians(a1)) * 116:.1f} "
    out["shell"] = (40, f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200"><defs>{grad("g", "#fff3e2", "#f6c3a5", "#d58668")}</defs><path d="M70,146 L60,170 Q100,184 140,170 L130,146 Z" fill="#e0a184" {s} stroke-width="7"/><path d="{edge}Z" fill="url(#g)" {s} stroke-width="8"/>{ribs}<path d="M40,78 Q70,42 112,36" fill="none" stroke="#fffaf0" stroke-width="7" opacity=".7" stroke-linecap="round"/></svg>')
    # conch
    out["conch"] = (52, f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 180"><defs>{grad("g", "#fff1d6", "#e9c08a", "#b07a48")}{grad("m", "#ffd9c9", "#f0a08b", "#c76a5c")}</defs><path d="M16,84 L52,66 Q62,44 92,40 Q116,18 154,26 Q206,36 222,82 Q234,124 196,148 Q156,170 110,150 Q80,138 62,112 L34,104 Z" fill="url(#g)" {s} stroke-width="8"/><path d="M52,66 Q66,88 62,112 M92,40 Q112,84 88,134 M154,26 Q140,50 132,76" fill="none" {s} stroke-width="5" opacity=".75"/><path d="M128,82 Q170,62 214,84 Q222,122 192,140 Q150,152 126,124 Q116,100 128,82 Z" fill="url(#m)" {s} stroke-width="6"/><path d="M146,100 Q172,88 200,96" fill="none" stroke="#fff0e8" stroke-width="6" stroke-linecap="round" opacity=".8"/><path d="M74,58 Q100,46 122,48" fill="none" stroke="#fffaf0" stroke-width="7" stroke-linecap="round" opacity=".75"/></svg>')

    # branching coral: draw every stroke three times (outline, body, light)
    def coral(branches, dark, body, light):
        layers = ""
        for color, grow in ((OUTLINE, 9), (dark, 0), (body, -5)):
            layers += "".join(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{max(3, w + grow)}" stroke-linecap="round" stroke-linejoin="round"/>' for d, w in branches)
        layers += "".join(f'<path d="{d}" fill="none" stroke="{light}" stroke-width="{max(2, w * .22):.1f}" stroke-linecap="round" opacity=".8" transform="translate(-{w * .18:.1f},-2)"/>' for d, w in branches)
        return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 220">{layers}</svg>'

    out["coral_red"] = (74, coral([("M120,212 Q118,170 112,132 Q104,96 108,44", 26), ("M113,140 Q84,122 70,86 Q62,62 66,36", 20), ("M72,90 Q44,78 30,52", 16), ("M116,158 Q156,138 166,100 Q172,70 164,30", 22), ("M166,98 Q196,84 208,52", 16), ("M109,78 Q132,62 136,24", 15), ("M120,196 Q78,190 52,158 Q40,142 34,118", 18), ("M122,192 Q168,188 196,156 Q208,142 212,120", 18)], "#b8353f", "#e85c55", "#ffb7a0"))
    out["coral_pink"] = (62, coral([("M120,212 Q122,170 120,120", 34), ("M120,150 Q80,140 66,96", 28), ("M120,146 Q162,138 176,90", 28), ("M120,120 Q114,82 122,52", 28), ("M66,100 Q50,84 46,60", 22), ("M176,94 Q194,80 196,56", 22)], "#a24a86", "#d977b4", "#ffd0ec"))
    blades = [(60, 208, 30, 120, 52, 40, 20), (96, 210, 84, 110, 108, 18, 22), (130, 210, 150, 130, 132, 52, 20), (160, 208, 196, 130, 178, 70, 18)]
    weed = ""
    for x, y, mx, my, tx, ty, w in blades:
        weed += f'<path d="M{x - w / 2},{y} C{mx - w},{my + 40} {mx + w * .6},{my - 10} {tx},{ty} C{mx + w * 1.6},{my} {mx + w * .6},{my + 46} {x + w / 2},{y} Z" fill="url(#g)" {s} stroke-width="6"/><path d="M{x},{y - 8} C{mx - w * .2},{my + 40} {mx + w},{my} {tx},{ty + 14}" fill="none" stroke="#c7e08a" stroke-width="3" opacity=".7"/>'
    out["seaweed"] = (64, f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 220"><defs>{grad("g", "#8fc25a", "#4f9148", "#2a5f42")}</defs>{weed}</svg>')
    out["driftwood"] = (116, f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 340 150"><defs>{grad("g", "#e6cfa6", "#b89467", "#7d5c3c")}</defs><path d="M214,74 Q232,40 262,16 L276,24 Q258,52 246,82 Z" fill="url(#g)" {s} stroke-width="7"/><path d="M18,98 Q12,74 34,66 Q96,52 168,62 Q246,70 318,48 Q332,56 324,74 Q262,112 176,114 Q92,120 40,118 Q22,114 18,98 Z" fill="url(#g)" {s} stroke-width="8"/><ellipse cx="32" cy="92" rx="13" ry="23" transform="rotate(-8 32 92)" fill="#f0dcb6" {s} stroke-width="6"/><ellipse cx="32" cy="92" rx="5" ry="11" transform="rotate(-8 32 92)" fill="none" stroke="#9a7750" stroke-width="3"/><path d="M62,80 Q140,66 214,82 M70,102 Q150,94 236,96 M120,90 Q170,82 196,90" fill="none" stroke="#6b4c2f" stroke-width="4" opacity=".65" stroke-linecap="round"/><path d="M56,70 Q110,60 160,68" fill="none" stroke="#fff3d8" stroke-width="5" opacity=".7" stroke-linecap="round"/></svg>')
    return out


HOUSE_PARTS = {
    "door_wood": (584, 44, 672, 188), "door_red": (684, 45, 770, 187), "door_iron": (778, 45, 864, 187),
    "window_square": (886, 50, 971, 135), "window_arch": (980, 64, 1044, 133), "window_small": (1060, 64, 1105, 128),
    "window_round": (1142, 158, 1228, 244), "clock": (1116, 36, 1214, 135),
    "finial": (1227, 48, 1268, 128), "weathervane": (1284, 36, 1398, 128),
    "shutter": (1405, 61, 1471, 128), "hatch": (1476, 61, 1543, 128),
    "plank": (880, 138, 1045, 168), "beam": (428, 38, 460, 203), "chimney": (228, 379, 300, 471),
    "dormer_shutters": (53, 818, 167, 929), "dormer": (167, 816, 281, 927),
}


def largest_shape(im):
    """Drop stray bits of neighbouring artwork from a crop."""
    import cv2
    a = np.array(im)
    n, labels, stats, _ = cv2.connectedComponentsWithStats(np.uint8(a[..., 3] > 20), connectivity=8)
    keep = 1 + stats[1:, cv2.CC_STAT_AREA].argmax()
    a[..., 3] = np.where(labels == keep, a[..., 3], 0)
    return Image.fromarray(a)


def extra_part_svgs():
    s = f'stroke="{OUTLINE}" stroke-linejoin="round" stroke-linecap="round"'
    lantern = (48, f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 150"><defs><radialGradient id="g"><stop offset="0" stop-color="#fffbe0"/><stop offset=".5" stop-color="#ffd76a"/><stop offset="1" stop-color="#e08a2a"/></radialGradient></defs><path d="M50,30 V10 H78" fill="none" {s} stroke-width="8"/><path d="M26,48 L50,28 L74,48 Z" fill="#56504c" {s} stroke-width="6"/><path d="M28,50 H72 L66,120 H34 Z" fill="url(#g)" {s} stroke-width="6"/><path d="M50,52 V118 M31,84 H69" fill="none" {s} stroke-width="4"/><path d="M28,120 H72 L68,134 H32 Z" fill="#56504c" {s} stroke-width="6"/></svg>')
    sign = (96, f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 150"><defs><linearGradient id="g" x2="0" y2="1"><stop offset="0" stop-color="#b98048"/><stop offset="1" stop-color="#82512b"/></linearGradient></defs><path d="M10,20 H190 M50,22 V50 M150,22 V50" fill="none" {s} stroke-width="8"/><path d="M22,50 L178,46 L184,122 L100,134 L18,124 Z" fill="url(#g)" {s} stroke-width="7"/><path d="M40,74 Q100,66 160,74 M36,104 Q100,112 164,102" fill="none" stroke="#5d3a1f" stroke-width="4" opacity=".6" stroke-linecap="round"/><circle cx="100" cy="90" r="17" fill="#f0c862" {s} stroke-width="5"/></svg>')
    return {"lantern": lantern, "sign": sign}


def flower_box(sheet_plank):
    flowers = Image.open(MEADOW / "flower_cluster.png").convert("RGBA")
    wood = fit(sheet_plank, width=176).resize((176, 44), Image.LANCZOS)
    canvas = Image.new("RGBA", (190, 118))
    for x, w, flip in ((0, 100, False), (84, 104, True), (44, 96, False)):
        f = fit(flowers, width=w)
        canvas.alpha_composite(f.transpose(Image.FLIP_LEFT_RIGHT) if flip else f, (x, 76 - f.height + 8))
    canvas.alpha_composite(wood, (7, 70))
    trim(canvas).save(BUILD / "flower_box.png")


def render(page, svg, width):
    page.set_viewport_size({"width": 700, "height": 700})
    page.set_content(f'<style>body{{margin:0}}svg{{width:{width * 3}px;display:block}}</style>{svg}')
    png = DECOR / "_tmp.png"
    page.screenshot(path=str(png), omit_background=True)
    im = Image.open(png).convert("RGBA").copy()
    png.unlink()
    return im


def painted(im, seed, amount=0.07):
    """Soft brush variation so vector art sits with the painted meadow."""
    rng = np.random.default_rng(seed)
    a = np.array(im).astype(float)
    h, w = a.shape[:2]
    n = np.zeros((h, w))
    for fy, fx, k in ((5, 3, 1.0), (14, 6, 0.6), (40, 12, 0.35)):
        g = Image.fromarray(np.float32(rng.normal(0, 1, (fy + 2, fx + 2)))).resize((w, h), Image.BICUBIC)
        n += np.asarray(g) * k
    a[..., :3] = np.clip(a[..., :3] * (1 + amount * n[..., None] / 1.4), 0, 255)
    return Image.fromarray(np.uint8(a))


def rendered():
    with sync_playwright() as p:
        browser = p.chromium.launch()
        page = browser.new_page(java_script_enabled=False)
        for i, (name, (width, svg)) in enumerate(sea_svgs().items()):
            im = painted(trim(render(page, svg, width)), i)
            fit(im, width=width).save(DECOR / f"{name}.png")
        for i, (name, (width, svg)) in enumerate(extra_part_svgs().items()):
            # Building parts are stored at twice their shown size.
            fit(painted(trim(render(page, svg, width * 2)), 80 + i, 0.05), width=width).save(BUILD / f"{name}.png")
        big = browser.new_page(viewport={"width": 1600, "height": 1200}, device_scale_factor=2, java_script_enabled=False)
        big.goto((SRC / "house/FreeArt_Houses_reusableAssets.svg").as_uri())
        shot = DECOR / "_tmp.png"
        big.screenshot(path=str(shot), omit_background=True)
        sheet = Image.open(shot).convert("RGBA").copy()
        shot.unlink()
        browser.close()
    for i, (name, box) in enumerate(HOUSE_PARTS.items()):
        piece = trim(sheet.crop(tuple(v * 2 for v in box)))
        if name == "weathervane":
            piece = trim(largest_shape(piece))
        painted(piece, 50 + i, 0.05).save(BUILD / f"{name}.png")
        if name == "plank":
            flower_box(piece)


# ---- tintable, seamless building textures (drawn light, coloured in game) ----

K = 4


def brush_noise(w, h, rng, sx, sy):
    """Tileable streaky noise in -1..1."""
    total = np.zeros((h, w))
    for mult, amp in ((1, 1.0), (2, 0.6), (4, 0.4)):
        gy, gx = max(2, h // (sy // mult or 1)), max(2, w // (sx // mult or 1))
        g = np.pad(rng.normal(0, 1, (gy, gx)), 2, mode="wrap")
        big = Image.fromarray(np.float32(g)).resize((int(w * (gx + 4) / gx), int(h * (gy + 4) / gy)), Image.BICUBIC)
        ox, oy = int(2 * w / gx), int(2 * h / gy)
        total += np.asarray(big)[oy:oy + h, ox:ox + w] * amp
    return total / (np.abs(total).max() + 1e-6)


def finish(canvas, noise, name, strength=0.1):
    a = np.array(canvas.convert("RGB").resize((canvas.width // K, canvas.height // K), Image.LANCZOS)).astype(float)
    a = np.clip(a * (1 + strength * noise[..., None]), 0, 255)
    Image.fromarray(np.uint8(a)).save(BUILD / f"{name}.png")


def shade(v, warm=1.0):
    return (int(v), int(v * (0.985 if warm else 1)), int(v * (0.95 if warm else 1)))


def wall_logs(rng):
    w, rows, rh = 384, 4, 32
    im = Image.new("RGB", (w * K, rows * rh * K))
    px = np.zeros((rows * rh * K, w * K, 3))
    for r in range(rows):
        for y in range(rh * K):
            t = y / (rh * K)
            v = 232 - 88 * max(0, t - 0.28) ** 1.15 - 30 * max(0, 0.16 - t) / 0.16
            px[r * rh * K + y, :, :] = shade(v)
    im = Image.fromarray(np.uint8(px))
    d = ImageDraw.Draw(im)
    for r in range(rows):
        y = r * rh * K
        d.rectangle([0, y - 5, w * K, y + 6], fill=(74, 58, 46))
        for _ in range(9):
            x0, yy = rng.integers(0, w * K), y + rng.integers(8, rh - 5) * K
            length = rng.integers(40, 130) * K
            for off in (0, -w * K):
                d.line([(x0 + off + i * length / 8, yy + math.sin(i * .9 + r) * 4) for i in range(9)], fill=(150, 132, 112), width=4)
        for _ in range(2):
            x, yy = rng.integers(20, w - 20) * K, y + rng.integers(12, rh - 9) * K
            d.ellipse([x - 20, yy - 11, x + 20, yy + 11], fill=(150, 128, 104), outline=(98, 78, 60), width=4)
            d.ellipse([x - 9, yy - 5, x + 9, yy + 5], fill=(110, 90, 70))
    finish(im, brush_noise(w, rows * rh, rng, 96, 12), "wall_logs", 0.10)


def wall_planks(rng):
    w, h, pw = 384, 256, 32
    im = Image.new("RGB", (w * K, h * K), (222, 216, 204))
    d = ImageDraw.Draw(im)
    for c in range(w // pw):
        tone = rng.integers(-14, 12)
        x = c * pw * K
        for i in range(pw * K):
            t = i / (pw * K)
            d.line([(x + i, 0), (x + i, h * K)], fill=shade(224 + tone - 26 * max(0, t - 0.7) / 0.3 + 10 * max(0, .2 - t)))
        d.rectangle([x - 4, 0, x + 5, h * K], fill=(78, 62, 50))
        for _ in range(5):
            x0 = x + rng.integers(6, pw - 5) * K
            y0, length = rng.integers(0, h * K), rng.integers(40, 120) * K
            for off in (0, -h * K):
                d.line([(x0 + math.sin(i * .8) * 4, y0 + off + i * length / 8) for i in range(9)], fill=(158, 142, 124), width=4)
        for y in (18, h - 18):
            d.ellipse([x + pw * K / 2 - 9, y * K - 9, x + pw * K / 2 + 9, y * K + 9], fill=(92, 78, 66))
    finish(im, brush_noise(w, h, rng, 10, 90), "wall_planks", 0.09)


def wall_stone(rng):
    w, h, rh = 384, 256, 32
    im = Image.new("RGB", (w * K, h * K), (126, 118, 108))
    for r in range(h // rh):
        x = -int(rng.integers(0, 30))
        widths = []
        total = 0
        while total < w:
            s = int(rng.integers(40, 76))
            if w - total - s < 40:
                s = w - total
            widths.append(s)
            total += s
        x0 = int(rng.integers(0, w))
        for s in widths:
            tone = rng.integers(-20, 16)
            for off in (-w, 0):
                box = [(x0 + off + 2) * K, (r * rh + 2) * K, (x0 + off + s - 2) * K, (r * rh + rh - 2) * K]
                if box[2] < 0 or box[0] > w * K:
                    continue
                d = ImageDraw.Draw(im)
                d.rounded_rectangle(box, 28, fill=shade(178 + tone), outline=(82, 72, 62), width=6)
                d.rounded_rectangle([box[0] + 8, box[1] + 8, box[2] - 14, box[3] - 22], 22, fill=shade(210 + tone))
            x0 = (x0 + s) % w if x0 + s >= w else x0 + s
    finish(im, brush_noise(w, h, rng, 34, 22), "wall_stone", 0.10)


def roof_shingles(rng):
    w, rows, rh, sw = 384, 6, 32, 32
    h = rows * rh
    im = Image.new("RGB", (w * K, h * K), (150, 140, 128))
    d = ImageDraw.Draw(im)
    # Upper rows overlap lower ones, so paint from the bottom up and wrap once.
    for r in range(rows, -2, -1):
        shift = sw // 2 if r % 2 else 0
        for c in range(-1, w // sw + 1):
            seeded = np.random.default_rng((r % rows) * 100 + c % (w // sw))
            tone = int(seeded.integers(-20, 18))
            x = (c * sw + shift) * K
            y = r * rh * K
            drop = int(seeded.integers(-5, 6))
            box = [x + 3, y - rh * K * .6, x + sw * K - 3, y + rh * K * 1.18 + drop]
            d.rounded_rectangle(box, 46, fill=shade(192 + tone), outline=(76, 62, 54), width=9)
            d.rounded_rectangle([box[0] + 16, box[1] + 12, box[2] - 22, box[3] - 22], 34, fill=shade(220 + tone))
            for _ in range(2):
                gx = x + int(seeded.integers(9, sw - 9)) * K
                d.line([(gx, y + 12 * K), (gx + int(seeded.integers(-6, 7)), y + rh * K - 5)], fill=(164, 150, 136), width=4)
    finish(im, brush_noise(w, h, rng, 40, 40), "roof_shingles", 0.09)


def roof_straw(rng):
    w, rows, rh = 384, 4, 48
    h = rows * rh
    im = Image.new("RGB", (w * K, h * K), (206, 198, 178))
    d = ImageDraw.Draw(im)
    for r in range(rows, -2, -1):
        seeded = np.random.default_rng(900 + r % rows)
        y = r * rh * K
        for i in range(w // 2):
            x = i * 2 * K + int(seeded.integers(-5, 6))
            tone = int(seeded.integers(-34, 26))
            end = y + rh * K + int(seeded.integers(-20, 44))
            lean = int(seeded.integers(-14, 15))
            for off in (-w * K, 0, w * K):
                if -60 < x + off < w * K + 60:
                    d.line([(x + off, y - 20), (x + off + lean, end)], fill=shade(min(250, 226 + tone)), width=10)
                    if i % 3 == 0:
                        d.line([(x + off + lean * .6, y + rh * K * .55), (x + off + lean, end)], fill=(146, 130, 102), width=4)
    finish(im, brush_noise(w, h, rng, 60, 40), "roof_straw", 0.08)


def trim_wood(rng):
    w, h = 256, 24
    im = Image.new("RGB", (w * K, h * K))
    d = ImageDraw.Draw(im)
    for y in range(h * K):
        t = y / (h * K)
        d.line([(0, y), (w * K, y)], fill=shade(226 - 70 * max(0, t - .3) - 40 * max(0, .1 - t)))
    for _ in range(16):
        x0, yy, length = rng.integers(0, w * K), rng.integers(4, h - 3) * K, rng.integers(30, 90) * K
        for off in (0, -w * K):
            d.line([(x0 + off + i * length / 8, yy + math.sin(i) * 3) for i in range(9)], fill=(158, 140, 120), width=4)
    finish(im, brush_noise(w, h, rng, 64, 8), "trim_wood", 0.08)


if __name__ == "__main__":
    for folder in (DECOR, BUILD):
        os.makedirs(folder, exist_ok=True)
    stones()
    fruit()
    rendered()
    random = np.random.default_rng(21)
    for make in (wall_logs, wall_planks, wall_stone, roof_shingles, roof_straw, trim_wood):
        make(random)
