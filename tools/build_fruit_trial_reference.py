"""Recreate the existing art trial's unchanged props for the capture scene only.

Uses the user's existing original trial sheets, not downloaded/generated art.
No production building, road, sea or other fruit assets are modified.
"""
from pathlib import Path
from PIL import Image
import numpy as np
from build_apple_assets import cutout, fit, SRC

STAGE = Path('C:/Users/User/rpg-stage/map-editor/art/gen')
OUT = SRC / 'trial'
OUT.mkdir(exist_ok=True)


def piece(sheet, box, name, size):
    im = cutout(Image.open(STAGE / sheet).crop(box))
    im = im.crop(im.getchannel('A').point(lambda v: 255 if v > 32 else 0).getbbox())
    # fit() is the same alpha-premultiplied resampler used by the apple pipeline.
    im = fit(im, size[0]).crop((4, 4, size[0] + 4, round(im.height * size[0] / im.width) + 4))
    if size[1]:
        im = im.convert('RGBa').resize(size, Image.Resampling.LANCZOS).convert('RGBA')
    im.save(OUT / (name + '.png'))
    return im


roof = piece('house_cabin.png', (90, 100, 1460, 530), 'roof', (440, 142))
piece('house_cabin.png', (100, 570, 1430, 950), 'wall', (426, 142))
piece('trial_items.png', (70, 20, 480, 520), 'door', (88, 106))
piece('trial_items.png', (560, 90, 980, 480), 'window', (70, 70))
piece('trial_items.png', (70, 560, 480, 950), 'shell', (38, 0))
piece('trial_items.png', (550, 560, 960, 950), 'starfish', (46, 0))
piece('trial_items.png', (985, 610, 1510, 920), 'driftwood', (126, 0))
# The earlier trial's blue roof, preserving every painted stroke and left light.
a = np.array(roof)
rgb = a[..., :3].astype(float)
v = rgb.mean(-1, keepdims=True)
a[..., :3] = np.uint8(np.clip(v * np.array([0.78, 1.12, 1.09]), 0, 255))
Image.fromarray(a).save(OUT / 'roof_blue.png')
