#!/usr/bin/env python3
"""How plainly the things to find on a beach stand out, at five hours of the day. The worst come first.

    scripts/seen.py build/seen long_sand            one place, about five minutes: all that can lie there, tide finds and a waiting shell
    TILES=1 scripts/seen.py build/seen long_sand    the same find on every tile where one may be left: is any of them out of view?
    TILES=1 WALK=1 scripts/seen.py build/seen long_sand    a small shell on each, once a touch on the line at the top has led there

Each is drawn with and without the thing. The number is how many points of the picture (390 wide) it changes plainly.
Under about 80 is easy to miss: look at the pictures in the folder. 0 means something stands in front of it.
Needs xvfb-run, a software Vulkan driver (see places.py), numpy and Pillow.
"""
import concurrent.futures
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test import ROOT, godot  # noqa: E402

PLAIN = 18  # How far apart two colours are, as the eye sees them (CIE Lab), to count as plainly different.


def take(out: Path, place: str) -> None:
    env = {"VK_ICD_FILENAMES": "/opt/lavapipe/lvp_icd.json", **os.environ, "TZ": "UTC", "TEST_CLOCK": "1798020000", "LP_NUM_THREADS": "1"}
    with tempfile.TemporaryDirectory() as own:
        run = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 390x844x24", godot(), "--path", ROOT / "game", "--rendering-driver", "vulkan", "--rendering-method", "mobile",
                              "--audio-driver", "Dummy", "--resolution", "390x844", "--fixed-fps", "15", "-s", "res://tests/seen_measure.gd", "--", out, "shell@" + place],
                             capture_output=True, text=True, env={**env, "XDG_DATA_HOME": own}, timeout=1200)
    if "SCRIPT ERROR" in run.stdout + run.stderr or "PAIR" not in run.stdout:
        print(f"--- {place}: something went wrong\n" + "\n".join((run.stdout + run.stderr).splitlines()[-25:]))


def lab(picture: Path) -> np.ndarray:
    a = np.asarray(Image.open(picture).convert("RGB"), dtype=np.float32) / 255
    a = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
    to_xyz = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]], np.float32)
    x = a @ to_xyz.T / np.array([0.9505, 1, 1.089], np.float32)
    f = np.where(x > 0.008856, np.cbrt(x), 7.787 * x + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def main() -> None:
    out = Path(sys.argv[1]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
        list(pool.map(lambda place: take(out, place), sys.argv[2:]))
    found: dict = {}
    for with_it in out.glob("*_with.png"):
        name, hour = re.match(r"(.*)_(\d+)_with", with_it.name).groups()
        without = with_it.with_name(with_it.name.replace("_with", "_without"))
        if without.exists():
            apart = np.linalg.norm(lab(with_it) - lab(without), axis=-1)
            found.setdefault(name, {})[int(hour)] = int((apart > PLAIN).sum())
    for name, by_hour in sorted(found.items(), key=lambda each: min(each[1].values())):
        print(f"{name:44}" + "  ".join(f"{hour}:00 {count:4}" for hour, count in sorted(by_hour.items())))


if __name__ == "__main__":
    main()
