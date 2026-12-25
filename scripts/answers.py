#!/usr/bin/env python3
"""Pictures of a place with what answers a touch washed over, to find by eye what looks usable and says nothing.

    scripts/answers.py build/answers river_mouth washing_cove     about two minutes a place, side by side

Green does something, blue only says a word, and what has no colour is ground to walk on, sea or sky. A thing without
colour that looks as if it could be used or taken needs a use, or a word: Shore.tells(). Leave hidden spots alone.
Look at sheet_PLACE.jpg in the folder. Needs what places.py needs.
"""
import concurrent.futures
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test import ROOT, godot  # noqa: E402

STEP = 13  # As in tests/answers_shot.gd.


def take(out: Path, place: str) -> None:
    env = {"VK_ICD_FILENAMES": "/opt/lavapipe/lvp_icd.json", **os.environ, "TZ": "UTC", "TEST_CLOCK": "1798020000", "LP_NUM_THREADS": "1"}
    with tempfile.TemporaryDirectory() as own:
        run = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 390x844x24", godot(), "--path", ROOT / "game", "--rendering-driver", "vulkan", "--rendering-method", "mobile",
                              "--audio-driver", "Dummy", "--resolution", "390x844", "--fixed-fps", "15", "-s", "res://tests/answers_shot.gd", "--", out, place],
                             capture_output=True, text=True, env={**env, "XDG_DATA_HOME": own}, timeout=1200)
    said = run.stdout + run.stderr
    if "SCRIPT ERROR" in said or "ANSWERS" not in said:
        print(f"--- {place}: something went wrong\n" + "\n".join(said.splitlines()[-25:]))


def main() -> None:
    out = Path(sys.argv[1]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
        list(pool.map(lambda place: take(out, place), sys.argv[2:]))
    sheets: dict = {}
    for answers in sorted(out.glob("*.json")):
        picture = Image.open(answers.with_suffix(".png")).convert("RGB")
        k = picture.width / 390
        over = picture.copy()
        draw = ImageDraw.Draw(over)
        for x, y, what in json.loads(answers.read_text()):
            if what:
                colour = (255, 0, 0) if "SILENT" in what else (90, 90, 255) if what.startswith("word") or what == "bit" else (0, 220, 90)
                draw.rectangle([(x - STEP / 2) * k, (y - STEP / 2) * k, (x + STEP / 2) * k, (y + STEP / 2) * k], fill=colour)
        sheets.setdefault(answers.stem.rsplit("_", 1)[0], []).append(Image.blend(picture, over, 0.35))
    for place, all_ in sheets.items():
        wide, high = all_[0].size
        sheet = Image.new("RGB", (wide * 4, high * ((len(all_) + 3) // 4)))
        for i, each in enumerate(all_):
            sheet.paste(each, (i % 4 * wide, i // 4 * high))
        sheet.save(out / f"sheet_{place}.jpg", quality=88)
        print(out / f"sheet_{place}.jpg")


if __name__ == "__main__":
    main()
