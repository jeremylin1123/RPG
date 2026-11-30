"""Compose actual Godot captures into GIFs and a self-contained preview.

usage: python tools/build_slime_attack_preview.py <capture_dir>
"""
import base64
import sys
from pathlib import Path

from PIL import Image, ImageDraw

root = Path(sys.argv[1])
scenarios = {name: [Image.open(p).convert("RGB") for p in sorted(root.glob(f"{name}-*.png"))]
             for name in ("hit", "dodge")}
if any(len(frames) != 40 for frames in scenarios.values()):
    raise SystemExit("Expected 40 frames per scenario; run capture_slime_attack.gd first")

palette_source = Image.new("RGB", (480 * 3, 300 * 2))
for row, frames in enumerate(scenarios.values()):
    for col, i in enumerate((0, 17, 26)):
        palette_source.paste(frames[i], (col * 480, row * 300))
palette = palette_source.quantize(colors=256)
for name, frames in scenarios.items():
    indexed = [frame.quantize(palette=palette) for frame in frames]
    indexed[0].save(root / f"{name}.gif", save_all=True, append_images=indexed[1:],
                    duration=50, loop=0, optimize=False, disposal=2)
    frames[0].save(root / f"{name}.webp", save_all=True, append_images=frames[1:],
                   duration=50, loop=0, lossless=True, method=4)

contact = Image.new("RGB", (480 * 3, 324 * 4), (30, 35, 30))
for row, (name, frames) in enumerate(scenarios.items()):
    for k, i in enumerate((10, 14, 17, 19, 24, 34)):
        x, y = k % 3 * 480, (row * 2 + k // 3) * 324
        contact.paste(frames[i], (x, y))
        ImageDraw.Draw(contact).text((x + 8, y + 305), f"{name} {i / 20:.2f}s", fill="white")
contact.save(root / "contact.png")

figures = []
for name, caption in (("hit", "命中：暖色閃光與短暫擊退"), ("dodge", "閃避：蓄力後維持撲撞方向")):
    data = base64.b64encode((root / f"{name}.webp").read_bytes()).decode()
    figures.append(f'<figure><img alt="{caption}" src="data:image/webp;base64,{data}"><figcaption>{caption}</figcaption></figure>')
html = '''<!doctype html><html lang="zh-Hant"><meta charset="utf-8">
<style>
body{margin:0;font-family:var(--font-sans,sans-serif);color:var(--foreground)}
main{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}
figure{margin:0;padding:16px;background:var(--card);border-radius:var(--radius)}
img{display:block;width:100%;border-radius:8px}
figcaption{font-size:14px;line-height:1.5;margin-top:10px}
p{color:var(--muted-foreground);font-size:13px;margin:12px 0 0}
@media(max-width:500px){main{grid-template-columns:1fr}}
</style><body><main>''' + "".join(figures) + '</main><p>實際遊戲錄製，原速循環播放。</p></body></html>'
(root / "preview.html").write_text(html, encoding="utf-8")
print(f"Preview: {root / 'preview.html'}")
