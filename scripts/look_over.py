#!/usr/bin/env python3
"""Pictures of every page and place on each shape of iPhone, with what is wrong with the words and buttons on them.

    scripts/look_over.py build/look                      every page, on both shapes, with normal and largest words
    scripts/look_over.py build/look --only settings more only these (names in tests/look_over.gd)
    scripts/look_over.py build/look --places             every place too, by day and night
    scripts/look_over.py build/look --light night        pages by night
    scripts/look_over.py build/look --tide high --only beach_ashore_x23y12_day    a beach at high water

Look at the sheets as well: it can't tell whether something is too dark, floats, or goes through something else.
Every iPhone with a notch has the same shape to within a hundredth, so one stands for all of them. The SE is wider for its
height. The black shape and the line on the pictures are where the notch and the home bar are.
Needs what places.py needs.
"""
import argparse
import concurrent.futures
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test import ROOT, godot  # noqa: E402

# Width and height as the game measures them, and what is kept clear at the top and the bottom.
# An iPad runs the game in a window of any shape: these are the whole of one, upright and on its side.
PHONES = {"notch": (390, 844, "62,34"), "se": (474, 844, "25,0"), "ipad": (633, 844, "20,16"), "ipad_wide": (1125, 844, "20,16")}
WORDS = {"small": 0.74, "normal": 0.85, "large": 1.02, "larger": 1.22, "largest": 1.45}
PAGES = re.findall(r'^\t"(\w+)": func\(\)', (ROOT / "game/tests/look_over.gd").read_text(), re.M)
PLACES = [f"{p}_{light}" for p in [
    "home", "built", "garden", "third", "home_berg", "prow", "beach_ashore", "beach_ashore_x6y4", "beach_ashore_mid", "beach_berg_ashore", "dunes_1", "dunes_3_planted", "middle",
    "river_ashore", "river_ashore_mid", "pool_near", "pool_bank", "pool_fern", "grass_ashore", "grass_ashore_mid", "caves_ashore", "caves_ashore_mid", "cove_ashore", "cove_ashore_mid",
    "beach_ashore_x17y8", "beach_ashore_x23y12", "beach_ashore_x26y14",
] for light in ("day", "night")]
CLOCK = 1798020000
TIDE = (24 * 60 + 50) * 60 // 2  # Seconds from one high water to the next, as in core/wildlife.gd.
SEASONS = {"summer": 20, "autumn": 105, "winter": 237, "spring": 285}  # Days of the year: driest, between, greenest, and spring.
EACH = 12  # Pictures from one game, before another is started.


def take(program: str, out: Path, phone: str, words: str, light: str, shots: list, clock: int, season: str = "") -> list:
    wide, high, notch = PHONES[phone]
    env = {**os.environ, "TZ": "UTC", "TEST_CLOCK": str(clock), "LP_NUM_THREADS": "2", "NOTCH": notch, "TEXT": str(WORDS[words]), "LIGHT": light}
    if season:
        env["DAY_OF_YEAR"] = str(SEASONS[season])
    if "VK_ICD_FILENAMES" not in env and Path("/opt/lavapipe/lvp_icd.json").exists():
        env["VK_ICD_FILENAMES"] = "/opt/lavapipe/lvp_icd.json"
    with tempfile.TemporaryDirectory() as own:
        run = subprocess.run(["xvfb-run", "-a", "-s", f"-screen 0 {wide}x{high}x24", program, "--path", ROOT / "game", "--rendering-driver", "vulkan", "--rendering-method", "mobile",
                              "--audio-driver", "Dummy", "--resolution", f"{wide}x{high}", "--fixed-fps", "15", "-s", "res://tests/look_over.gd", "--", out, *shots],
                             capture_output=True, text=True, env={**env, "XDG_DATA_HOME": own}, timeout=1500)
    said = run.stdout + run.stderr
    if said.count("TAKEN ") < len(shots) or "SCRIPT ERROR" in said:
        print(f"--- {phone} {words} {shots}: something went wrong\n" + "\n".join([l for l in said.splitlines() if "ERROR" in l or " at: " in l][:12]))
    return re.findall(r"^FOUND (.+)$", run.stdout, re.M)


def sheets(out: Path, shots: list, phone: str, across: int = 6, down: int = 2) -> None:
    from PIL import Image, ImageDraw
    wide, high, notch = PHONES[phone]
    shots = [s for s in shots if (out / f"{s}.png").exists()]
    for n in range(0, len(shots), across * down):
        page = Image.new("RGB", (across * (wide + 8), down * (high + 22)), "white")
        draw = ImageDraw.Draw(page)
        for i, shot in enumerate(shots[n:n + across * down]):
            x, y = i % across * (wide + 8), i // across * (high + 22)
            draw.text((x + 4, y + 5), shot, fill="black")
            page.paste(Image.open(out / f"{shot}.png").convert("RGB"), (x, y + 20))
            if phone == "notch":
                draw.rounded_rectangle((x + 134, y + 31, x + 256, y + 67), 18, fill="black")
                draw.rounded_rectangle((x + 125, y + 20 + high - 13, x + 265, y + 20 + high - 8), 2, fill="black")
        page.save(out / f"sheet_{n // (across * down) + 1}.jpg", quality=88)


def main() -> int:
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("out", type=Path)
    ask.add_argument("--only", nargs="+")
    ask.add_argument("--places", action="store_true")
    ask.add_argument("--phones", nargs="+", choices=PHONES, default=["notch", "se"])
    ask.add_argument("--words", nargs="+", choices=WORDS, default=["normal", "largest"])
    ask.add_argument("--light", default="day", choices=["dawn", "day", "dusk", "night"])
    ask.add_argument("--tide", choices=["low", "high"], help="the first such water after the time the other pictures have")
    ask.add_argument("--season", default="", choices=SEASONS, help="otherwise the time of year is late December")
    ask.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) * 3 // 4))
    a = ask.parse_args()
    shots = a.only or PAGES + (PLACES if a.places else [])
    clock = CLOCK if not a.tide else (CLOCK // TIDE + 1) * TIDE + (TIDE // 2 if a.tide == "low" else 0)
    program = godot()
    for attempt in range(2):
        if subprocess.run([program, "--headless", "--path", ROOT / "game", "--import"], capture_output=True).returncode == 0:
            break
    work = []
    for phone in a.phones:
        for words in a.words:
            out = a.out.resolve() / f"{phone}_{words}_{a.season or a.light}"
            out.mkdir(parents=True, exist_ok=True)
            work += [(out, phone, words, shots[i:i + EACH]) for i in range(0, len(shots), EACH)]
    found = {}
    with concurrent.futures.ThreadPoolExecutor(a.jobs) as pool:
        for job, wrong in zip(work, pool.map(lambda j: take(program, j[0], j[1], j[2], a.light, j[3], clock, a.season), work)):
            for line in wrong:
                found.setdefault(line, []).append(f"{job[1]} {job[2]}")
    for out, phone in {(j[0], j[1]) for j in work}:
        sheets(out, shots, phone)
    for line, where in sorted(found.items()):
        print(f"{line}   [{', '.join(where)}]")
    print(f"{len(found)} things to look at. Pictures in {a.out}.")
    return int(bool(found))


if __name__ == "__main__":
    sys.exit(main())
