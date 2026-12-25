"""Makes the game data for scripts/read-while-saving.gd.

    python3 scripts/pack_reading_test.py NEW_FILE.pck

On Linux it can be tried with godot --headless --main-pack ./NEW_FILE.pck, and again with its whole path.
The layout is that of Godot 4.8's PCKPacker (core/io/pck_packer.cpp), written here so that the Mac needn't start Godot for it.
"""
import hashlib
import struct
import sys
from pathlib import Path

FILES = {
    "main.gd": Path(__file__).with_name("read-while-saving.gd").read_bytes(),
    "project.godot": b'config_version=5\n[application]\nconfig/name="Reading test"\nrun/main_scene="res://main.tscn"\n',
    "main.tscn": b'[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://main.gd" id="1"]\n'
                 b'[node name="Main" type="Node"]\nscript = ExtResource("1")\n',
}
FILES.update({f"{i}.tres": b'[gd_resource type="Resource" format=3]\n[resource]\n' for i in range(40)})
ALIGN = 32


def filled(data, to):
    return data + b"\0" * (-len(data) % to)


body, listed = b"", struct.pack("<I", len(FILES))
for name, data in FILES.items():
    path = filled(name.encode(), 4)
    listed += struct.pack("<I", len(path)) + path + struct.pack("<QQ", len(body), len(data)) + hashlib.md5(data).digest() + struct.pack("<I", 0)
    body = filled(body + data, ALIGN)
start = len(filled(b"\0" * 104, ALIGN))  # After the head: six numbers, two places and sixteen empty numbers.
head = struct.pack("<4sIIIIIQQ", b"GDPC", 4, 4, 8, 0, 2, start, start + len(body))  # 2: places are counted from the first file.
Path(sys.argv[1]).write_bytes(head.ljust(start, b"\0") + body + listed)
