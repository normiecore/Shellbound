"""Puts the App Store's captions above pictures taken by game/tests/store_pictures.gd. Needs Pillow.

    python3 store/captions.py FOLDER_OF_PICTURES OUT_FOLDER
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

SIZE = (1320, 2868)  # Apple's large iPhone, scaled down by Apple for every smaller one.
CREAM, SEA = "#fdf6e6", "#143040"
# Which picture, what it says, the paper and the ink. The first three show in search results.
SET = [
    ("look_t60_z62_day", "Your home is on\na giant hermit crab", "#e4573a", CREAM),
    ("built_t45_z95_dusk", "Build it up\na little at a time", SEA, CREAM),
    ("stir_t340_z55_dusk", "Grow your supper,\nthen cook it", "#f2c46b", SEA),
    ("pool_near_ashore_z80_day", "Go ashore\nand look around", "#1f5a4c", CREAM),
    ("book", "Meet 24 kinds\nof small crab", "#e4573a", CREAM),
    ("home_berg_warm_t330_z60_day", "Wrap up warm when\nan iceberg comes", "#cfe3ec", SEA),
    ("prow_dusk", "Suggest a place.\nThe crab decides.", "#f2c46b", SEA),
    ("cove_ashore_mid_day", "See who else is\nout on the coast", "#1f5a4c", CREAM),
    ("card_dusk", "Send somebody\na postcard", SEA, CREAM),
]

taken, out = Path(sys.argv[1]), Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
font = ImageFont.truetype(str(Path(__file__).parent.parent / "game/fonts/Alegreya.ttf"), 134)
font.set_variation_by_axes([700])
for n, (name, words, paper, ink) in enumerate(SET, 1):
    card = Image.new("RGB", SIZE, paper)
    ImageDraw.Draw(card).multiline_text((SIZE[0] / 2, 262), words, font=font, fill=ink, anchor="mm", align="center", spacing=22)
    wide = 1080
    shot = Image.open(taken / f"{name}.png").convert("RGB").resize((wide, round(wide * SIZE[1] / SIZE[0])), Image.LANCZOS)
    edge = Image.new("L", (shot.width * 2, shot.height * 2), 0)
    ImageDraw.Draw(edge).rounded_rectangle((0, 0, edge.width - 1, edge.height - 1), 160, fill=255)
    card.paste(shot, ((SIZE[0] - wide) // 2, 476), edge.resize(shot.size, Image.LANCZOS))
    card.save(out / f"{n:02d}.png", optimize=True)
