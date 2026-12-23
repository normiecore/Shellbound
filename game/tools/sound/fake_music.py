#!/usr/bin/env python3
"""Writes a small, complete music.json with its notes and lines, so that the music player can be tested without the real music.

    python3 fake_music.py FOLDER

Only what comes with Python is needed. A line is Ogg Vorbis where ffmpeg is there to make it, and otherwise a .wav, which the player takes too.
"""
import array
import json
import math
import os
import shutil
import subprocess
import sys
import wave

SR = 44100
LEAD = 0.06
LONG_LEAD = 0.18  # For the pulse: see music_test.gd.


def write(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as f:
        f.setparams((1, 2, SR, 0, "NONE", ""))
        f.writeframes(array.array("h", (int(32767 * max(-1.0, min(1.0, s))) for s in samples)).tobytes())


def struck(midi, seconds, loud=0.25, soft=0.002, lead=LEAD):
    """A sine that dies away, after the lead."""
    turn = 2 * math.pi * 440 * 2 ** ((midi - 69) / 12) / SR
    n = int(seconds * SR)
    return [0.0] * round(lead * SR) + [loud * math.sin(turn * i) * math.exp(-6.9 * i / n) * min(1.0, i / (soft * SR)) for i in range(n)]


def line(folder, name, samples):
    path = os.path.join(folder, "music/lines", name)
    write(path + ".wav", samples)
    if shutil.which("ffmpeg"):
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path + ".wav", "-c:a", "libvorbis", "-q:a", "5", path + ".ogg"], check=True)
        os.remove(path + ".wav")


def picked(chord, voice, bars, loud, turn=0):
    """Six notes to a bar of three beats, over one chord after another."""
    return [[bar * 3 + i * 0.5, voice, chord[(i + turn) % len(chord)] + (bar % 2) * 2 * (i % 2), loud] for bar in range(bars) for i in range(6)]


def piece(beat, parts, form, **more):
    return {"beat": beat, "bar": 3, "where": [], "light": [], "walking": None, "keys": [0], "sway": 0.0, "form": form, "parts": parts, **more}


def table():
    low = [[bar * 3, "wood", 48 + 7 * (bar % 2), 0.6] for bar in range(8)]
    a = {"bars": 8, "layers": {"pluck": [picked([60, 64, 67], "cup", 8, 0.4, t) for t in range(3)], "low": [low],
                               "tune": [[[t, "cup", 76, 0.5], [6, "cup", 79, 0.5], [9, "ghost", 60, 0.5], [12, "cup", 74, 0.5, 0.5]] for t in (0, 1)]},
         "chance": {"tune": 0.8}}
    b = {"bars": 8, "layers": {"pluck": [picked([62, 67, 71], "cup", 8, 0.4, t) for t in range(2)], "low": [low]}}
    end = {"bars": 4, "layers": {"low": [[[0, "wood", 48, 0.6], [3, "cup", 72, 0.4]]]}}
    sung = {"bars": 8, "layers": {"line": [[[0, "@home_a1", 0, 0.8]]], "low": [low]}}
    form = [["a"], ["a", "b"], ["b", ""], ["a"], ["a", "b"], ["end"]]
    parts = {"a": a, "b": b, "end": end}
    return {
        "voices": {"cup": {"notes": [60, 64, 67, 72, 76, 79, 84, 88], "lead": LEAD, "db": 0}, "wood": {"notes": [48, 55, 60], "lead": LEAD, "db": -3},
                   "tick": {"notes": [72], "lead": LONG_LEAD, "db": 0}, "@tick": {"lead": LONG_LEAD}},
        "pieces": {
            "morning": piece(0.68, parts, form, where=["sea"], light=["dawn", "day"], keys=[0, 5], sway=0.03),
            "tide": piece(0.7, {"sung": sung, "a": a}, [["sung"], ["a"], ["sung"], ["a"], ["sung"], ["a"]], where=["sea"], light=["day"]),
            "anywhere": piece(0.72, parts, form, keys=[0, 7], sway=0.02),
            "sand": piece(0.66, parts, form, where=["long_sand"], keys=[0, 5, 7]),
            "strolling": piece(0.6, parts, form, where=["river_mouth"], walking=True),
            "quiet": piece(0.9, parts, form, calm=True),
            "drops": piece(0.7, parts, form, rain=True),
            # A regular pulse of plain notes, higher notes and lines, to measure how steadily they are started.
            "pulse": piece(0.2371, {"beat": {"bars": 32, "layers": {"tick": [
                [[i, "@tick", 0, 1.0] if i % 8 == 5 else [i, "tick", 72 + 4 * (i % 2), 1.0] for i in range(96)]]}}}, [["beat"]], where=["pulse"]),
        }}


def main(folder):
    music = table()
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "music.json"), "w") as f:
        json.dump(music, f)
    tick = struck(72, 0.08, 0.5, 0.0003, LONG_LEAD)
    for voice, about in music["voices"].items():
        for midi in about.get("notes", []):
            write(os.path.join(folder, "music/notes/%s_%d.wav" % (voice, midi)), tick if voice == "tick" else struck(midi, 0.9))
    line(folder, "home_a1", struck(64, 6.0) + struck(67, 6.0))
    line(folder, "tick", tick)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
