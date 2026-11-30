"""Pack Blender slime renders into per-color game atlases + SpriteFrames.
usage: python tools/build_slime_atlas.py <frames_dir>
"""
import sys
from pathlib import Path
from PIL import Image
SRC = Path(sys.argv[1]); OUT = Path(__file__).resolve().parent.parent / "assets/slime"
COLORS = ["moss", "dew", "honey", "berry", "lavender", "mint", "ember", "night"]
DIRS = ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
ANIMS = {"idle": (8, 7.0, True), "move": (8, 10.0, True), "attack": (6, 10.0, False),
         "hit": (3, 12.0, False), "death": (8, 10.0, False)}
# Longer anticipation and recovery, with a short, sharp lunge (frames 2–3).
ATTACK_DURATIONS = [1.8, 1.6, 0.8, 0.9, 1.2, 1.7]
CROP = (80, 112, 432, 480); CW, CH = 176, 184
OUT.mkdir(parents=True, exist_ok=True)
for c in COLORS:
    subs, anims = [], []
    for ai, (a, (n, fps, loop)) in enumerate(ANIMS.items(), 1):
        crop, cw, ch = CROP, CW, CH
        if a == "death":
            # The puddle spreads well beyond the standing body. Keep the same
            # source-space centre (256,296), half scale and foot pivot.
            crop, cw, ch = (16, 80, 496, 512), 240, 216
        sheet = Image.new("RGBA", (cw * n, ch * 8))
        for r, d in enumerate(DIRS):
            fr = []
            for k in range(n):
                im = Image.open(SRC / c / f"{d}_{a}{k}.png").convert("RGBA").crop(crop).resize((cw, ch), Image.LANCZOS)
                sheet.paste(im, (k * cw, r * ch))
                sid = f"{a}_{d}_{k}"
                subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("{ai}")\nregion = Rect2({k*cw}, {r*ch}, {cw}, {ch})\n')
                duration = ATTACK_DURATIONS[k] if a == "attack" else 1.0
                fr.append('{\n"duration": %s,\n"texture": SubResource("%s")\n}' % (duration, sid))
            anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %s\n}' % (", ".join(fr), str(loop).lower(), a, d, fps))
        sheet.save(OUT / f"slime_{c}_{a}.png", optimize=True)
    ext = "".join(f'[ext_resource type="Texture2D" path="res://assets/slime/slime_{c}_{a}.png" id="{i}"]\n' for i, a in enumerate(ANIMS, 1))
    (OUT / f"slime_{c}.tres").write_text(f'[gd_resource type="SpriteFrames" load_steps={len(subs)+len(ANIMS)+1} format=3]\n\n{ext}\n' + "\n".join(subs) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n", encoding="utf8", newline="\n")
