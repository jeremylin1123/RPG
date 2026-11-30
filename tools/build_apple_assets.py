"""Extract original ImageGen apple clusters; key BEFORE premultiplied resizing.

Run from project root. Source, prompt and before asset are preserved in art/source/apple.
The pixel dimensions here are the actual 1x game dimensions, not oversized icons.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'art/source/apple'
OUT = ROOT / 'assets/decor/apple'


def cutout(im):
    rgb = np.asarray(im.convert('RGB'), dtype=np.float32) / 255
    key = np.array([1., 0., 1.])
    # Use nearest interior colour to unmix antialiased magenta edge pixels.
    core = (rgb[..., 1] > .13) & (rgb[..., 2] < .48)
    _, indices = distance_transform_edt(~core, return_indices=True)
    fg = rgb[tuple(indices)]
    direction = fg - key
    alpha = np.clip(np.sum((rgb-key)*direction, -1) / np.maximum(np.sum(direction**2, -1), .001), 0, 1)
    clean = np.clip((rgb - key * (1-alpha[..., None])) / np.maximum(alpha[..., None], .001), 0, 1)
    clean[alpha < .02] = 0
    alpha[alpha < .02] = 0
    out = Image.fromarray(np.uint8(np.dstack([clean, alpha]) * 255 + .5))
    return out.crop(out.getchannel('A').getbbox())


def fit(im, width):
    a = np.asarray(im).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    size = (width, round(im.height * width / im.width))
    b = np.clip(np.stack([np.asarray(Image.fromarray(a[..., i]).resize(size, Image.Resampling.LANCZOS)) for i in range(4)], -1), 0, 1)
    b[..., :3] /= np.maximum(b[..., 3:], .001)
    # This warm red/olive palette contains no blue-purple. Despill after the
    # Lanczos step as well, so even <10% coverage pixels cannot carry key colour.
    b[..., 2] = np.minimum(b[..., 2], b[..., 1] * .85)
    b[b[..., 3] < 1/255] = 0
    small = Image.fromarray(np.uint8(np.clip(b, 0, 1) * 255 + .5))
    result = Image.new('RGBA', (small.width + 8, small.height + 8))
    result.alpha_composite(small, (4, 4))
    return result


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SRC / 'clusters-magenta.png')
    boxes = [(90, 80, 355, 350), (480, 80, 845, 350), (935, 80, 1450, 350),
             (90, 400, 355, 680), (480, 400, 845, 680), (935, 400, 1450, 680),
             (625, 740, 870, 970)]
    # Source fruit bodies are ~135px wide; target 15px. Clusters stay 32–48px.
    widths = [22, 34, 48, 22, 34, 48, 19]
    names = ['single_light', 'double_light', 'triple_light',
             'single_shade', 'double_shade', 'triple_shade', 'ground']
    for box, width, name in zip(boxes, widths, names):
        result = fit(cutout(sheet.crop(box)), width)
        result.save(OUT / (name + '.png'))
        print(name, result.size)
    # Same small standalone asset remains the editor palette icon.
    Image.open(OUT / 'ground.png').save(ROOT / 'assets/decor/fruit_apple.png')


if __name__ == '__main__':
    main()
