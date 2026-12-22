# Shellbound

A relaxed mobile game about making a home on the back of a giant hermit crab. Built with Godot.

- `game/` is the Godot 4.8 project. The rules are in `core/`,
  what the player does by touch in `play/`, the picture in `look/` and `world/`, and words and the satchel in `ui/`.
  Each can change without the others.
- Tests: `godot --headless --path game -s res://tests/rules_test.gd`, and `play_test.gd`, which plays seven
  evenings by touch. `stories_test.gd` goes through every find, choice and person at the headland, the caves and the
  cove. `crabs_test.gd` checks the odds of meeting small crabs, and `crab_play_test.gd` plays with them in
  an older home. After changing a model, a pose or a beach, run `fit.gd`, which finds anything that goes through
  something else. `tests/shot.gd` takes pictures of any place at any time of day, and
  `tests/film.gd` films one moment as a strip of frames.
- `play/gauge.gd` counts frames, stutters and the phone's heat by place. Testers read and send it from Settings > For
  testing. `tests/perf.gd` counts what a place costs to draw, with `who` to list what the cost is made of.
- Words are sized with `Paper.pt(size)`, so they grow with the text setting. Move the camera with `view.swing` or
  `view.ease_to`, which fade instead when the player wants less movement. Anything told by sound alone needs a line in
  `captions` in `words.json`. `ease_test.gd` checks all three, and that every page still fits.
- Postcards are `play/postcards.gd` (framing, taking, sending) with `ui/postcard.gd` (the card) and
  `ui/postcard_page.gd` (the screen). `postcard_test.gd` makes them by touch and `tests/postcard_shot.gd` saves the
  cards as pictures. `friend_code` on the card is there for later and nothing sets it yet.
- The look is glazed pottery. Models are made in code, then `scripts/improve-meshes.sh` rounds them and stores soft
  light in them with Blender, into `game/look/better.res`. Run it after changing a model, or that model shows its
  plain shape.
- `backup/` keeps copies of the home in the player's own iCloud. It is off until the player turns it on in Settings >
  Homes; `shellbound/home_backup` in `project.godot` turns it on for everyone who hasn't chosen. `backup_test.gd` plays
  it on pretend phones that share a pretend iCloud.
- `scripts/export-web.sh` builds the phone browser version.
- `scripts/` and `.github/workflows/` build it and send it to TestFlight. See
  [docs/TESTFLIGHT.md](docs/TESTFLIGHT.md).
