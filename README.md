# Shellbound

A relaxed mobile game about making a home on the back of a giant hermit crab. Built with Godot.

- `game/` is the Godot 4.8 project. The rules are in `core/`,
  the picture in `look/` and `world/`, and everything on screen in `ui/`. Each can change without the others.
- Tests: `godot --headless --path game -s res://tests/rules_test.gd`, and `play_test.gd`, which plays seven
  evenings by touch. `tests/shot.gd` takes pictures of any place at any time of day.
- `scripts/export-web.sh` builds the phone browser version.
- `scripts/` and `.github/workflows/` build it and send it to TestFlight. See
  [docs/TESTFLIGHT.md](docs/TESTFLIGHT.md).
