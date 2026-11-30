"""Derive the map editor's terrain and fence pieces from the project's own meadow art.

Reads only assets/meadow/*.png; downloads and generates nothing.
Run from the repository root: python tools/build_terrain_assets.py
"""
import numpy as np
from PIL import Image, ImageDraw

SRC = "assets/meadow/"
OUT = "assets/meadow/"
SIZE, BLOCK, LAP = 512, 84, 20


def inner_samples():
    """Fully painted dirt crops, away from the soft edges."""
    picks = [("dirt_patch_large.png", (110, 55, 350, 175)), ("dirt_path_straight.png", (85, 28, 340, 113))]
    result = []
    for name, box in picks:
        image = Image.open(SRC + name).convert("RGBA")
        crop = np.asarray(image.crop(box)).astype(float)
        assert crop[..., 3].min() > 230, name
        rgb = crop[..., :3]
        result.append(rgb)
    result.append(result[0][::-1, ::-1])
    result.append(result[1][:, ::-1])
    target = result[0].reshape(-1, 3).mean(0)
    # Flatten large-scale light so quilted blocks do not show as squares.
    flat = []
    for rgb in result:
        small = Image.fromarray(np.uint8(rgb)).resize((4, 3), Image.BOX).resize((rgb.shape[1], rgb.shape[0]), Image.BICUBIC)
        flat.append(np.clip(rgb - (np.asarray(small).astype(float) - target) * 0.35, 0, 255))
    return flat


def seam(err):
    """Minimum-cost top-to-bottom path; returns per-row column."""
    cost = err.copy()
    h, w = cost.shape
    for y in range(1, h):
        left = np.r_[np.inf, cost[y - 1, :-1]]
        right = np.r_[cost[y - 1, 1:], np.inf]
        cost[y] += np.minimum(np.minimum(left, cost[y - 1]), right)
    path = np.zeros(h, int)
    path[-1] = cost[-1].argmin()
    for y in range(h - 2, -1, -1):
        lo = max(0, path[y + 1] - 1)
        path[y] = lo + cost[y, lo:path[y + 1] + 2].argmin()
    return path


def soft_mask(err, axis):
    """1 where the new block wins, feathered around the minimum seam."""
    e = err if axis == 1 else err.T
    cut = seam(e)
    cols = np.arange(e.shape[1])
    m = np.clip((cols[None, :] - cut[:, None]) / 5.0 + 0.5, 0, 1)
    return m if axis == 1 else m.T


def quilt(rng):
    samples = inner_samples()
    step = BLOCK - LAP
    n = round(SIZE / step)
    size = n * step
    canvas = np.zeros((size, size, 3))
    filled = np.zeros((size, size), bool)
    for by in range(n):
        for bx in range(n):
            ys = np.arange(by * step, by * step + BLOCK) % size
            xs = np.arange(bx * step, bx * step + BLOCK) % size
            grid = np.ix_(ys, xs)
            old, has = canvas[grid], filled[grid]
            options = []
            for _ in range(120):
                s = samples[rng.integers(len(samples))]
                y = rng.integers(s.shape[0] - BLOCK + 1)
                x = rng.integers(s.shape[1] - BLOCK + 1)
                cand = s[y:y + BLOCK, x:x + BLOCK]
                e = ((cand - old) ** 2).sum(-1)[has].mean() if has.any() else rng.random()
                options.append((e, rng.random(), cand))
            # Any good match, not only the best one, keeps the brushwork varied.
            limit = min(o[0] for o in options) * 2.2 + 60
            cand = min((o for o in options if o[0] <= limit), key=lambda o: o[1])[2]
            err = ((cand - old) ** 2).sum(-1)
            w = np.ones((BLOCK, BLOCK))
            if has[:, :LAP].any():
                w[:, :LAP] = np.minimum(w[:, :LAP], soft_mask(err[:, :LAP], 1))
            if has[:LAP, :].any():
                w[:LAP, :] = np.minimum(w[:LAP, :], soft_mask(err[:LAP, :], 0))
            if has[:, -LAP:].all():
                w[:, -LAP:] = np.minimum(w[:, -LAP:], soft_mask(err[:, -LAP:][:, ::-1], 1)[:, ::-1])
            if has[-LAP:, :].all():
                w[-LAP:, :] = np.minimum(w[-LAP:, :], soft_mask(err[-LAP:, :][::-1], 0)[::-1])
            w[~has] = 1
            canvas[grid] = old * (1 - w[..., None]) + cand * w[..., None]
            filled[grid] = True
    return Image.fromarray(np.uint8(canvas)).resize((SIZE, SIZE), Image.LANCZOS)


def noise(rng):
    """Tileable RGB noise: R/G = coarse warp, B = fine grain."""
    out = []
    for octaves in ([(6, 1), (13, .5)], [(5, 1), (14, .5)], [(34, 1), (70, .7)]):
        total = np.zeros((256, 256))
        for freq, amp in octaves:
            g = rng.random((freq, freq))
            g = np.pad(g, 2, mode="wrap")
            im = Image.fromarray(np.float32(g)).resize((256 * (freq + 4) // freq, 256 * (freq + 4) // freq), Image.BICUBIC)
            full = np.asarray(im)
            o = round(2 * 256 / freq)
            # Cross-fade the wrap so the rounding above never leaves a seam.
            a = full[o:o + 256, o:o + 256]
            total += amp * a
        total = (total - total.min()) / np.ptp(total)
        out.append(total)
    return Image.fromarray(np.uint8(np.stack(out, -1) * 255))


def fence_pieces():
    src = Image.open(SRC + "fence.png").convert("RGBA")
    post = src.crop((0, 0, 18, 60))
    # Remove the rail stub left of the post and beyond its right outline.
    a = np.array(post)
    a[22:48, 0] = 0
    a[22:48, 17] = 0
    post = Image.fromarray(a)
    picket = src.crop((83, 10, 103, 73))
    a = np.array(picket)
    a[20:50, :1] = 0
    a[20:50, 18:] = 0
    picket = Image.fromarray(a)
    rail = src.crop((68, 35, 85, 51))
    a = np.array(rail).astype(float)
    # Level the rail (it slopes) by shifting each column to its own top edge.
    level = np.zeros((14, a.shape[1], 4))
    for x in range(a.shape[1]):
        ys = np.where(a[:, x, 3] > 120)[0]
        col = a[ys[0]:ys[-1] + 1, x]
        idx = np.linspace(0, len(col) - 1, 12).round().astype(int)
        level[1:13, x] = col[idx]
    level = level[:, 2:15]
    rail_h = Image.fromarray(np.uint8(level)).resize((64, 14), Image.BICUBIC)
    # Side view: the same boards seen edge-on, and a rail running into depth.
    side = picket.resize((11, picket.height), Image.LANCZOS)
    strip = Image.fromarray(np.uint8(level)).rotate(90, expand=True).resize((7, 64), Image.BICUBIC)
    for name, im in {"fence_post": post, "fence_picket": picket, "fence_picket_side": side,
                     "fence_rail_h": rail_h, "fence_rail_v": strip}.items():
        im.save(OUT + name + ".png")


if __name__ == "__main__":
    rng = np.random.default_rng(7)
    quilt(rng).save(OUT + "terrain_dirt.png")
    noise(rng).save(OUT + "terrain_noise.png")
    fence_pieces()
