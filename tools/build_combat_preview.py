"""Compose unmodified gameplay screenshots into a reviewable animation preview.

usage: python tools/build_combat_preview.py <capture_dir> <death_frames_dir>
"""
import base64
import sys
from pathlib import Path
from PIL import Image, ImageDraw

root, source = map(Path, sys.argv[1:3])
scenarios = {}
for name, expected in [("slime", 80), ("player", 60)]:
    frames = [Image.open(p).convert("RGB") for p in sorted(root.glob(f"{name}-*.png"))]
    if len(frames) != expected:
        raise SystemExit(f"Expected {expected} captures for {name}; got {len(frames)}")
    scenarios[name] = frames
    frames[0].save(root / f"{name}.webp", save_all=True, append_images=frames[1:],
                   duration=50, loop=0, lossless=True, method=4)
    palette = frames[min(16, len(frames)-1)].quantize(colors=256)
    indexed = [f.quantize(palette=palette) for f in frames]
    indexed[0].save(root / f"{name}.gif", save_all=True, append_images=indexed[1:],
                    duration=50, loop=0, disposal=2)

contact = Image.new("RGB", (1600, 1056), (32, 37, 30))
for row, (name, indices) in enumerate([
        ("slime", [10, 14, 30, 42, 50, 60, 66, 72]),
        ("player", [0, 14, 16, 18, 22, 26, 32, 48])]):
    for k, index in enumerate(indices):
        x, y = k % 4 * 400, (row * 2 + k // 4) * 264
        contact.paste(scenarios[name][index].resize((400, 240), Image.Resampling.LANCZOS), (x, y))
        ImageDraw.Draw(contact).text((x+8, y+243), f"{name} {index/20:.2f}s", fill="white")
contact.save(root / "contact.png")

poses = Image.new("RGB", (1024, 512), (239, 230, 205))
bad = []
for i, direction in enumerate(["s", "se", "e", "ne", "n", "nw", "w", "sw"]):
    im = Image.open(source / f"{direction}_death7.png").convert("RGBA")
    im.thumbnail((256, 256), Image.Resampling.LANCZOS)
    x, y = i % 4 * 256, i // 4 * 256
    poses.paste(im, (x, y), im)
    ImageDraw.Draw(poses).text((x+12, y+12), direction.upper(), fill="#453225")
for path in source.glob("*_death*.png"):
    alpha = Image.open(path).convert("RGBA").getchannel("A")
    box = alpha.point(lambda v: 255 if v > 16 else 0).getbbox()
    if not box or box[0] < 16 or box[1] < 16 or box[2] > 496 or box[3] > 496:
        bad.append((path.name, box))
if bad:
    raise SystemExit(f"Death frame crop errors: {bad}")
poses.save(root / "prone-8dir.png")

def data_image(path):
    mime = "image/webp" if path.suffix == ".webp" else "image/png"
    return "data:"+mime+";base64,"+base64.b64encode(path.read_bytes()).decode()

figures = []
for name, caption in [("slime", "怪物：受擊凹陷 → 攤平 → 核心熄滅、淡出"),
                      ("player", "旅者：雙腿錯開趴倒，武器脫手落在身旁")]:
    figures.append(f'<figure><img src="{data_image(root / (name+".webp"))}" alt="{caption}"><figcaption>{caption}</figcaption></figure>')
html = '''<!doctype html><html lang="zh-Hant"><meta charset="utf-8"><style>
body{margin:0;font-family:var(--font-sans,sans-serif);color:var(--foreground)}
main{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}
figure{margin:0;padding:16px;background:var(--card);border-radius:var(--radius)}
img{display:block;width:100%;border-radius:8px}
figcaption{font-size:14px;line-height:1.5;margin-top:10px}
details{margin-top:16px}summary{cursor:pointer;font-size:14px;margin-bottom:12px}
p{color:var(--muted-foreground);font-size:13px;margin:12px 0 0}
@media(max-width:500px){main{grid-template-columns:1fr}}
</style><body><main>''' + "".join(figures) + '</main><p>實際遊戲錄製，原速播放。武器、手掌與腳部姿勢已重新渲染。</p><details><summary>查看八方向趴姿</summary><img alt="八方向趴姿" src="' + data_image(root / "prone-8dir.png") + '"></details></body></html>'
(root / "preview.html").write_text(html, encoding="utf8")
print("PREVIEW", root / "preview.html", "death crop errors=0")
