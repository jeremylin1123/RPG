"""300% crops from supplied before screenshot and actual Godot after screenshot."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path('C:/Users/User/rpg-stage/map-editor')
before = Image.open(OUT / 'style-trial-3.png').convert('RGB')
after = Image.open(OUT / 'sol-full.png').convert('RGB')
panels = [('TREE / LIGHT, SHADE, EDGE, GROUND', (575, 150, 890, 490)),
          ('BUSH / INK / GROUND CONTACT', (970, 540, 1285, 670))]
font = ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 22)
label = ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 18)
canvas = Image.new('RGB', (1920, 1600), '#eee8ce')
d = ImageDraw.Draw(canvas)
d.text((15, 12), 'BEFORE / supplied style-trial-3 / 300%', font=font, fill='#514b2d')
d.text((975, 12), 'AFTER / Godot GL game capture / 300%', font=font, fill='#514b2d')
y = 48
for title, box in panels:
    d.text((15, y), title, font=label, fill='#514b2d')
    d.text((975, y), title, font=label, fill='#514b2d')
    y += 26
    for x, source in [(0, before), (960, after)]:
        crop = source.crop(box)
        crop = crop.resize((crop.width*3, crop.height*3), Image.Resampling.NEAREST)
        canvas.paste(crop, (x, y))
    y += crop.height + 14
canvas.crop((0, 0, 1920, y)).save(OUT / 'sol-fruit-compare.png')

# Inspection sheet of the actual actor crossing the tree's sort position.
occlusion = Image.new('RGB', (960, 780))
for i, name in enumerate(['sol-player-behind', 'sol-player-front']):
    shot = Image.open(OUT / (name + '.png'))
    occlusion.paste(shot.crop((1670, 370, 1830, 630)).resize((480, 780), Image.Resampling.NEAREST), (480*i, 0))
occlusion.save(OUT / 'sol-occlusion-300.png')
print('Saved sol-fruit-compare.png and sol-occlusion-300.png')
