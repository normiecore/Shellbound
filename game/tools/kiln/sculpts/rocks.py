"""Rocks, cliffs and what the sea leaves lying about."""
from clay import *

VARIANTS = {"rock_mid": 3}


def rock_mid(which):
    """A sitting stone with a few broad faces."""
    r = np.random.default_rng(20 + which)
    half = np.array([[.62, .42, .5], [.5, .55, .46], [.72, .34, .58]][which])
    P = space([-.95, -.1, -.85], [.95, 1.0, .85], .03)
    d = ball(P, (0, half[1] * .7, 0), half * 1.12)
    for i in range(9):
        n = unit(r.normal(size=3) * [1, .8, 1]); d = -melt(-d, -plane(P, np.array([0, half[1] * .7, 0]) + n * half * .88, n), .06)
    d = d + .018 * noise(P, .35, which) 
    d = np.maximum(d, -(P[..., 1] + .06))
    return [cast(d, P, tris=420, color=lambda p, n: mix("a2947f", "c9bda6", step(-.2, .9, n[:, 1])), stuff="stone", keep=lambda p, n: p[:, 1] < -.03)]
