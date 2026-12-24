#!/usr/bin/env python3
"""Takes a picture of every place in the iPhone's renderer, with what it costs to draw, and shows what a change did.

    scripts/places.py build/places                          everywhere, under a minute on four cores
    scripts/places.py build/places --before OLD             the same, beside an earlier set: a table, and changed.jpg
    scripts/places.py build/places home_night caves_ashore_day       only these (names as in tests/shot.gd)

Waves and wind are the same each time. Two runs of the same code still differ by up to 0.1% of a picture (an open
postcard 0.4%), so only more than 0.5% counts as different. A smaller change shows in the draws and triangles, or by eye.
Needs xvfb-run, a software Vulkan driver (VK_ICD_FILENAMES, or /opt/lavapipe) and Python's Pillow.
"""
import argparse
import concurrent.futures
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test import ROOT, godot  # noqa: E402

# Those on one line are taken one after another in the same game, so keep them together.
GROUPS = [
    ["home_day", "home_dusk", "home_night", "home_dawn"],
    ["beach_ashore_day", "beach_ashore_night", "beach_ashore_x7y3_day", "river_ashore_day", "river_ashore_dusk"],
    ["pool_near_day", "pool_bank_night", "cove_ashore_day", "cove_ashore_night"],
    ["dunes_0_day", "dunes_1_planted_dusk", "dunes_2_planted_day", "dunes_3_planted_day", "dunes_3_planted_night"],
    ["grass_ashore_day", "grass_ashore_dusk", "caves_ashore_day", "caves_ashore_night"],
    ["built_day", "garden_day", "third_day", "built_night"],
    ["first_day", "cloth_day", "book_day", "card_day"],
    ["look_day", "prow_day", "home_berg_day", "beach_berg_ashore_day"],
    ["note_day", "note_open_day", "settings_day", "settings_night"],
]
SIZE = (390, 844)


# The most any place may cost with everybody's work in it. Counted here, not measured on a phone.
MOST_DRAWS = 180
MOST_TRIANGLES = 260_000

def take(program: str, game: Path, out: Path, shots: list) -> dict:
    env = {**os.environ, "TZ": "UTC", "TEST_CLOCK": "1798020000", "LP_NUM_THREADS": "2"}
    if "VK_ICD_FILENAMES" not in env and Path("/opt/lavapipe/lvp_icd.json").exists():
        env["VK_ICD_FILENAMES"] = "/opt/lavapipe/lvp_icd.json"
    with tempfile.TemporaryDirectory() as own:
        run = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 390x844x24", program, "--path", game, "--rendering-driver", "vulkan", "--rendering-method", "mobile",
                              "--audio-driver", "Dummy", "--resolution", "390x844", "--fixed-fps", "15", "-s", "res://tests/" + ("panels_shot.gd" if any(s.startswith("panels") for s in shots) else "places.gd"), "--", out, *shots],
                             capture_output=True, text=True, env={**env, "XDG_DATA_HOME": own}, timeout=600)
    found = {m[0]: [int(m[1]), int(m[2])] for m in re.findall(r"^PLACE (\S+) (\d+) (\d+)$", run.stdout, re.M)}
    if len(found) < len(shots) or "SCRIPT ERROR" in run.stdout + run.stderr:
        print(f"--- {shots}: something went wrong\n" + "\n".join((run.stdout + run.stderr).splitlines()[-25:]))
    if "Forward Mobile" not in run.stdout:
        print("This was not the iPhone's renderer. Is there a Vulkan driver?")
    return found


def sheet(pairs: list, to: Path) -> None:
    """Rows of pictures with their names. `pairs` is [(name, [picture, ...])]."""
    from PIL import Image, ImageDraw
    w, h = SIZE[0] * 2 // 3, SIZE[1] * 2 // 3
    wide = max(1, min(8 // len(pairs[0][1]), len(pairs)))
    each = len(pairs[0][1]) * w + 12
    rows = -(-len(pairs) // wide)
    page = Image.new("RGB", (wide * each, rows * (h + 26)), "white")
    draw = ImageDraw.Draw(page)
    for i, (name, pictures) in enumerate(pairs):
        x, y = i % wide * each, i // wide * (h + 26)
        draw.text((x + 4, y + 6), name, fill="black")
        for j, path in enumerate(pictures):
            page.paste(Image.open(path).convert("RGB").resize((w, h), Image.LANCZOS), (x + j * w, y + 24))
    page.save(to, quality=88)


def differs(a: Path, b: Path) -> float:
    """The share of the picture, in hundredths, that looks different."""
    from PIL import Image, ImageChops
    one, two = Image.open(a).convert("RGB"), Image.open(b).convert("RGB")
    if one.size != two.size:
        return 100.0
    gap = ImageChops.difference(one, two).convert("L").point(lambda v: 255 if v > 8 else 0)
    return 100.0 * gap.histogram()[255] / (one.size[0] * one.size[1])


def main() -> int:
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("out", type=Path)
    ask.add_argument("names", nargs="*")
    ask.add_argument("--before", type=Path, help="an earlier set to compare with")
    ask.add_argument("--game", type=Path, default=ROOT / "game", help="another copy of the game, such as main in a worktree")
    ask.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) * 3 // 4))
    a = ask.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    out = a.out.resolve()
    program = godot()
    for attempt in range(2):
        if subprocess.run([program, "--headless", "--path", a.game, "--import"], capture_output=True).returncode == 0:
            break
    began = time.time()
    groups = [[n] for n in a.names] or GROUPS
    cost = {}
    with concurrent.futures.ThreadPoolExecutor(a.jobs) as pool:
        for found in pool.map(lambda g: take(program, a.game.resolve(), out, g), groups):
            cost.update(found)
    names = [n for g in groups for n in g if n in cost]
    kept = out / "cost.json"
    kept.write_text(json.dumps({**(json.loads(kept.read_text()) if kept.exists() and a.names else {}), **cost}, indent=1))
    was = json.loads((a.before / "cost.json").read_text()) if a.before else {}
    changed = []
    print(f"{'':<26}{'draws':>7}{'triangles':>11}" + (f"{'before':>16}{'looks different':>18}" if was else ""))
    for n in names:
        line = f"{n:<26}{cost[n][0]:>7}{cost[n][1] // 1000:>10}k"
        if n in was and (a.before / f"{n}.png").exists():
            gap = differs(a.before / f"{n}.png", out / f"{n}.png")
            line += f"{was[n][0]:>9}{was[n][1] // 1000:>6}k{gap:>16.1f}%"
            if gap > 0.5:
                changed.append((n, [a.before / f"{n}.png", out / f"{n}.png"]))
        print(line)
    sheet([(n, [out / f"{n}.png"]) for n in names], out / "all.jpg")
    if changed:
        sheet(changed, out / "changed.jpg")
    if was:
        print(f"{len(changed)} of {len(names)} places look different" + (f": {out / 'changed.jpg'} (before, after)" if changed else "."))
    print(f"Pictures in {out}, all together in all.jpg. {time.time() - began:.0f} s.")
    heavy = [n for n in names if cost[n][0] > MOST_DRAWS or cost[n][1] > MOST_TRIANGLES]
    if heavy:
        print(f"TOO HEAVY for a phone to run cool (at most {MOST_DRAWS} draws and {MOST_TRIANGLES // 1000}k triangles): {', '.join(heavy)}")
    return 0 if len(cost) == sum(len(g) for g in groups) and not heavy else 1


if __name__ == "__main__":
    sys.exit(main())
