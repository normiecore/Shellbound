"""Reads and writes the files that carry models between Godot and Blender. A file holds any number of models, and a model
is a dict of named things: numpy arrays with a row for each point (or each triangle's corners, for "index"), and small
facts. tests/collect.gd and tests/store.gd are the same thing on Godot's side."""
import json, struct
import numpy as np

MAGIC = b'MODELS2\n'


def read(path):
    raw = open(path, 'rb').read()
    assert raw[:8] == MAGIC, path
    at = 12
    out = []
    for _ in range(struct.unpack_from('<I', raw, 8)[0]):
        model = {}
        fields, = struct.unpack_from('<I', raw, at); at += 4
        for _ in range(fields):
            n = raw[at]; name = raw[at+1:at+1+n].decode(); at += 1+n
            kind, across, rows = struct.unpack_from('<cII', raw, at); at += 9
            if kind == b'j':
                model[name] = json.loads(raw[at:at+rows]); at += rows
            else:
                a = np.frombuffer(raw, '<f4' if kind == b'f' else '<i4', across*rows, at); at += a.nbytes
                model[name] = a.reshape(rows, across) if across > 1 else a
        out.append(model)
    return out


def write(path, models):
    with open(path, 'wb') as f:
        f.write(MAGIC + struct.pack('<I', len(models)))
        for model in models:
            f.write(struct.pack('<I', len(model)))
            for name, value in model.items():
                f.write(bytes([len(name)]) + name.encode())
                if isinstance(value, np.ndarray):
                    whole = value.dtype.kind in 'iu'
                    f.write(struct.pack('<cII', b'i' if whole else b'f', value.shape[1] if value.ndim > 1 else 1, len(value)))
                    f.write(value.astype('<i4' if whole else '<f4').tobytes())
                else:
                    text = json.dumps(value).encode()
                    f.write(struct.pack('<cII', b'j', 0, len(text)) + text)
