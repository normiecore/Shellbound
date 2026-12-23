"""Puts the name on the picture shown while the game starts, and writes every size of it and the layers it moves in.

First take the layers from the game itself (see tests/cover.gd), 2160 wide, then:
    python game/tools/make_cover.py FOLDER
Writes game/cover/ (Godot's start and the game's own first moment, iPhone launch screen) and web/poster.jpg.

cover.png is exactly what the layers make when nothing has moved, so the phone's still picture turns into the moving
one without a jump. ui/cover.gd moves them. Each layer is cut to what is in it, and layers.json says where it goes.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[2]
taken = Path(sys.argv[1])
SIZE = (1080, 2340)
DRIFT = SIZE[0] // 12  # How much further the clouds go on, on either side.


def open_(name: str, size: tuple = SIZE) -> np.ndarray:
    picture = Image.open(taken / f"{name}.png").convert("RGB")
    assert picture.size == (size[0] * 2, size[1] * 2), picture.size
    return np.asarray(picture.resize(size, Image.BOX)).astype(float) / 255.0


def see_through(name: str, size: tuple = SIZE) -> np.ndarray:
    """What was there before both black and white is solid. The colours come out already multiplied by it."""
    black, white = open_(name + "_black", size), open_(name + "_white", size)
    solid = 1.0 - np.clip((white - black).mean(-1, keepdims=True), 0.0, 1.0)
    return np.concatenate([np.minimum(black, solid), solid], -1)


def bytes_(a: np.ndarray) -> np.ndarray:
    return np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)


def box_of(shown: np.ndarray, room: int) -> tuple:
    ys, xs = np.where(shown)
    return (max(0, int(xs.min()) - room), max(0, int(ys.min()) - room), min(shown.shape[1], int(xs.max()) + 1 + room), min(SIZE[1], int(ys.max()) + 1 + room))


def over(top: np.ndarray, under: np.ndarray) -> np.ndarray:
    return top[..., :3] + (1.0 - top[..., 3:]) * under


out = root / "game/cover"
sea, crab, head, half, shut = open_("sea"), *(see_through(n) for n in ("crab", "head", "half", "shut"))
clouds = see_through("clouds", (SIZE[0] + 2 * DRIFT, SIZE[1]))
where = {}


def keep(name: str, layer: np.ndarray, box: tuple) -> None:
    Image.fromarray(bytes_(layer[box[1]:box[3], box[0]:box[2]])).save(out / f"{name}.png", optimize=True)
    where[name] = [box[0], box[1], box[2] - box[0], box[3] - box[1]]


keep("sea", sea, (0, 0, *SIZE))
keep("clouds", clouds, box_of(clouds[..., 3] > 0, 4))
where["clouds"][0] -= DRIFT

name = Image.new("L", SIZE)
draw = ImageDraw.Draw(name)
font = ImageFont.truetype(str(root / "game/fonts/Alegreya.ttf"), 196)
font.set_variation_by_axes([800])
# High in the sky, but low enough to stay on the squarest iPhone, which cuts a tenth off the top.
for word, y in [("Teacup", 412), ("Tide", 590)]:
    draw.text((540, y), word, font=font, fill=255, anchor="ms")
solid = np.asarray(name).astype(float)[..., None] / 255.0
words = np.concatenate([solid * np.array([29, 58, 82]) / 255.0, solid], -1)
keep("name", words, box_of(solid[..., 0] > 0, 4))
keep("crab", crab, box_of(crab[..., 3] > 0, 4))
# The head has the room its lids need, so that all three can be read at the same place.
eyes = box_of(np.abs(half - head).max(-1) + np.abs(shut - head).max(-1) > 0.02, 6)
all_ = box_of(np.maximum(head, shut)[..., 3] > 0, 6)
keep("head", head, all_)
for name, lids in [("half", half), ("shut", shut)]:
    keep(name, lids, eyes)
(out / "layers.json").write_text(json.dumps(where) + "\n")

picture = Image.fromarray(bytes_(over(words, over(head, over(crab, over(clouds[:, DRIFT:-DRIFT], sea))))))
picture.save(out / "cover.png", optimize=True)
picture.save(out / "iphone/launch@3x.png", optimize=True)
picture.resize((720, 1560), Image.LANCZOS).save(out / "iphone/launch@2x.png", optimize=True)
picture.resize((780, 1690), Image.LANCZOS).save(root / "web/poster.jpg", quality=86, optimize=True, progressive=True)
