"""Bake one soft ground shadow per map object from its own outline.

Reads assets/meadow and assets/decor; downloads and generates nothing.
Each result is half size, with the object's foot at the exact centre, so the
game only has to put it at the object's position.
Run from the repository root: python tools/build_shadow_assets.py
"""
import re
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

OUT = Path("assets/shadow")
INK = (78, 65, 26)
# Sideways throw per pixel of height, squash on the ground, strength of throw.
LOOK = {"tree": (0.42, 0.27, 0.40), "low": (0.50, 0.30, 0.36), "flat": (0.30, 0.18, 0.26)}


def blur(a, s):
    return cv2.GaussianBlur(a, (0, 0), s)


def shadow(alpha, foot, look, pool=0.0, contact=0.60):
    """Outline thrown to the right, plus a dark line wherever the object touches down."""
    throw, squash, strength = LOOK[look]
    h, w = alpha.shape
    centre = w / 2
    half_w, half_h = int(w / 2 + foot * throw + 40), int(foot * squash + 46)
    half_w += half_w % 2
    half_h += half_h % 2
    size = (half_w * 2, half_h * 2)
    move = np.float32([[1, -throw, half_w - centre + throw * foot], [0, squash, half_h - foot * squash]])
    # Height bands allow near contacts to stay tight while the distant crown
    # becomes progressively softer and lighter. All bands use the same light.
    cast = np.zeros(size[::-1], np.float32)
    height = np.clip((foot - np.arange(h)) / max(foot, 1), 0, 1)
    for lo, hi in zip(np.linspace(0, 1, 7)[:-1], np.linspace(0, 1, 7)[1:]):
        band = alpha * ((height >= lo) & (height <= hi))[:, None]
        projected = cv2.warpAffine(band, move, size)
        cast += blur(projected, 1.2 + 7.0 * hi) * (1.0 - hi * 0.38)
    cast = np.minimum(cast, 1)
    touch = np.zeros(size[::-1], np.float32)
    for x in range(w):
        rows = np.where(alpha[:, x] > 0.45)[0]
        if len(rows) and rows[-1] > foot - 0.2 * h:
            cv2.ellipse(touch, (int(x + half_w - centre), int(rows[-1] + half_h - foot - 1)), (2, 3), 0, 0, 360, 1, -1)
    tight, wide = blur(touch, 2.0), np.minimum(1, blur(touch, 6) * 1.6)
    under = np.zeros(size[::-1], np.float32)
    if pool:
        # A continuous root-to-crown corridor fills the narrow projected trunk.
        # Each successive footprint is weaker and softer, not a detached blob.
        for t in np.linspace(0, 1, 24):
            reach = foot * throw * 0.63 * t
            centre_at = (int(half_w + reach), int(half_h - foot * squash * 0.63 * t))
            patch = np.zeros_like(under)
            rx = int(w * (0.22 - t * 0.07))
            ry = max(3, int(w * (0.055 + t * 0.025)))
            cv2.ellipse(patch, centre_at, (rx, ry), 0, 0, 360, 1, -1)
            under = np.maximum(under, blur(patch, 2.0 + t * 6) * pool * (1 - t * .66))
    return 1 - (1 - cast * strength) * (1 - tight * contact) * (1 - wide * 0.34) * (1 - under)


def save(name, a):
    a = cv2.resize(a, (a.shape[1] // 2, a.shape[0] // 2), interpolation=cv2.INTER_AREA)
    out = np.zeros(a.shape + (4,), np.uint8)
    out[..., :3] = INK
    out[..., 3] = np.uint8(np.clip(a, 0, 1) * 255)
    Image.fromarray(out).save(OUT / f"{name}.png")


def load(path):
    return np.asarray(Image.open(path).convert("RGBA"))[..., 3].astype(np.float32) / 255


def fence(along):
    """A 64 px run of fence, wrapping at both ends so runs join without a seam."""
    f = "assets/meadow/fence_"
    if not along:
        a = np.zeros((128, 64), np.float32)
        a[:, 32:46] = 1
        a = blur(a, 4) * 0.36
        line = np.zeros_like(a)
        line[:, 30:34] = 1
        return (1 - (1 - a) * (1 - blur(line, 2) * 0.3))[32:96]
    a = np.zeros((63, 64 * 5), np.float32)

    def put(im, x, bottom):
        h, n = im.shape
        a[bottom - h:bottom, x:x + n] = np.maximum(a[bottom - h:bottom, x:x + n], im)

    post, picket, rail = load(f + "post.png"), load(f + "picket.png"), load(f + "rail_h.png")
    for i in range(5):
        put(rail, i * 64, 43)
        put(picket, i * 64 + 22, 63)
        if i:
            put(post, i * 64 - 9, 63)
    s = shadow(a, 59, "low", contact=0.5)
    mid = s.shape[1] // 2
    return s[:, mid - 32:mid + 32]


OUT.mkdir(parents=True, exist_ok=True)
source = Path("scripts/world.gd").read_text(encoding="utf8")
start = source.index("const PROP_CONFIG")
block = source[start:source.index("\n}\n", start)]
for m in re.finditer(r'"(\w+)": \{\s*"texture": preload\("res://([^"]+)"\),\s*"anchor_y": ([\d.]+)', block):
    name, path, anchor = m[1], m[2], float(m[3])
    alpha = load(path)
    look = "tree" if name.startswith("tree") else "flat" if name in ("flower", "seaweed", "starfish", "shell") else "low"
    pool = 0.30 if look == "tree" else 0.16 if name == "bush" else 0.0
    save(name, shadow(alpha, alpha.shape[0] * anchor, look, pool, 0.30 if name in ("flower", "bush") else 0.60))
save("fence_h", fence(True))
save("fence_v", fence(False))
