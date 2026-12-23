"""Puts the name on the picture shown while the game starts, and writes every size of it.

First make the picture from the game itself (see tests/cover.gd), 1080 wide, then:
    python game/tools/make_cover.py PICTURE.png
Writes game/cover/ (Godot's start and the game's own first moment, iPhone launch screen) and web/poster.jpg.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[2]
picture = Image.open(sys.argv[1]).convert("RGB")
assert picture.size == (1080, 2340), picture.size

draw = ImageDraw.Draw(picture)
font = ImageFont.truetype(str(root / "game/fonts/Alegreya.ttf"), 196)
font.set_variation_by_axes([800])
# High in the sky, but low enough to stay on the squarest iPhone, which cuts a tenth off the top.
for word, y in [("Teacup", 450), ("Tide", 628)]:
    draw.text((540, y), word, font=font, fill=(29, 58, 82), anchor="ms")

out = root / "game/cover"
picture.save(out / "cover.png", optimize=True)
picture.save(out / "iphone/launch@3x.png", optimize=True)
picture.resize((720, 1560), Image.LANCZOS).save(out / "iphone/launch@2x.png", optimize=True)
picture.resize((780, 1690), Image.LANCZOS).save(root / "web/poster.jpg", quality=86, optimize=True, progressive=True)
