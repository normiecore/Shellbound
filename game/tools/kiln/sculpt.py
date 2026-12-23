"""Fires sculpted models into game/look/better/NAME.res, with stored soft light and simpler copies for a distance. In the game
Sculpt.mesh("NAME") gives them.   python3 game/tools/kiln/sculpt.py NAME...  (GODOT is the program; no names makes all)
Every function in sculpts/*.py is one model: it returns a list of parts (see clay.py). A name with a letter at the end, such
as rock_mid_b, may come from a function rock_mid(which) with VARIANTS = {"rock_mid": 3} in the same file."""
import importlib, inspect, os, subprocess, sys, tempfile
import numpy as np

here = os.path.dirname(os.path.abspath(__file__)); game = os.path.normpath(here + "/../..")
sys.path[:0] = [here, here + "/sculpts", os.path.normpath(here + "/..")]


def all_():
    out = {}
    for f in sorted(os.listdir(here + "/sculpts")):
        if f.endswith(".py"):
            m = importlib.import_module(f[:-3]); many = getattr(m, "VARIANTS", {})
            for k, v in vars(m).items():
                if inspect.isfunction(v) and v.__module__ == m.__name__ and not k.startswith("_"):
                    if k in many: out.update({"%s_%s" % (k, "abcdef"[i]): (v, i) for i in range(many[k])})
                    else: out[k] = (v,)
    return out


def fire(name, make):
    """FAR = {"palm_tall": (.3, .08, 240)} in the file of the model gives it lighter copies: see ease, most, least and hold in bake.finish."""
    import clay, bake
    from improve_meshes import improve
    m = clay.together(make[0](*make[1:]))
    c = np.c_[m["colors"], np.ones(len(m["points"]))]
    done = improve(dict(points=m["points"].astype("f4"), normals=m["normals"], colors=c, extras=m["extras"], uvs=m["uvs"], stuffs=m["stuffs"], indices=m["tris"].astype("i4").ravel(), keep_shape=True))
    out = bake.finish(done, *getattr(sys.modules[make[0].__module__], "FAR", {}).get(name, ()), lighten=False) | {"file": name, "sign": np.zeros(12)}
    print("%-16s %5d triangles %5d points, simpler: %s, size %s" % (name, len(out["index"]) // 3, len(out["vertex"]), [len(v) // 3 for k, v in out.items() if k.startswith("simpler")], np.round(np.ptp(out["vertex"], axis=0), 2)))
    return out


if __name__ == "__main__":
    import mesh_file
    known = all_(); names = sys.argv[1:] or list(known)
    names = [k for n in names for k in ([n] if n in known else [k for k in known if k.startswith(n)] or sys.exit("No sculpture called " + n))]
    with tempfile.NamedTemporaryFile(suffix=".models") as f:
        mesh_file.write(f.name, [fire(n, known[n]) for n in names])
        subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", game, "-s", "res://tests/store.gd", "--", f.name], check=True, capture_output=True)
