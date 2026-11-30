"""Pack Blender traveler renders into game atlases + SpriteFrames.
usage: python tools/build_traveler_atlas.py <frames_dir> [death_frames_dir]
"""
import sys
from pathlib import Path
from PIL import Image
SRC = Path(sys.argv[1]); OUT = Path(__file__).resolve().parent.parent / "assets/traveler"
DIRS = ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
ANIMS = {"idle": (8, 7.0, True), "walk": (8, 15.0, True), "attack": (6, 14.0, False)}
if len(sys.argv) > 2:
    ANIMS["death"] = (8, 10.0, False)
CROP = (64, 40, 448, 472); CW, CH = 256, 288
OUT.mkdir(parents=True, exist_ok=True)
subs, anims = [], []
for ai, (a, (n, fps, loop)) in enumerate(ANIMS.items(), 1):
    source, crop, cw, ch = SRC, CROP, CW, CH
    if a == "death":
        # Wider canvas at the same 2/3 pixel scale and centre/foot pivot.
        source, crop, cw, ch = Path(sys.argv[2]), (16, 16, 496, 496), 320, 320
    sheet = Image.new("RGBA", (cw * n, ch * 8))
    for r, d in enumerate(DIRS):
        fr = []
        for k in range(n):
            im = Image.open(source / f"{d}_{a}{k}.png").convert("RGBA").crop(crop).resize((cw, ch), Image.LANCZOS)
            sheet.paste(im, (k * cw, r * ch))
            sid = f"{a}_{d}_{k}"
            subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("{ai}")\nregion = Rect2({k*cw}, {r*ch}, {cw}, {ch})\n')
            fr.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % sid)
        anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %s\n}' % (", ".join(fr), str(loop).lower(), a, d, fps))
    sheet.save(OUT / f"traveler_{a}.png", optimize=True)
ext = "".join(f'[ext_resource type="Texture2D" path="res://assets/traveler/traveler_{a}.png" id="{i}"]\n' for i, a in enumerate(ANIMS, 1))
(OUT / "traveler_frames.tres").write_text(f'[gd_resource type="SpriteFrames" load_steps={len(subs)+len(ANIMS)+1} format=3]\n\n{ext}\n' + "\n".join(subs) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n", encoding="utf8", newline="\n")
