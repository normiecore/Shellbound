"""The music of Teacup Tide, written out: tunes, chords and how they are played, one entry for each place and time of day.

Everything grows from the tune of the shell chime (C E G C' A G). All of it stays in C, F and G major and their relatives without sharps
and flats, so that small sounds tuned to C D E G A always fit. music.py turns this into audio/music.json and the note files.

A tune is written bar by bar: "C5:1 E5:1 G5:1 | C6:2 A5:1 | -:3". The number is how many beats it lasts, "-" is silence.
"""

CHORDS = {  # bass, then four notes from low to high
    "C": "C3 G3 C4 E4 G4", "C/E": "E3 G3 C4 E4 G4", "Cadd9": "C3 G3 D4 E4 G4", "Cmaj7": "C3 G3 B3 E4 G4", "C6": "C3 G3 A3 E4 G4", "C5": "C3 G3 C4 G4 C5",
    "F": "F2 A3 C4 F4 A4", "Fmaj7": "F2 A3 C4 E4 A4", "F6": "F2 A3 C4 D4 A4", "Fadd9": "F2 A3 C4 G4 A4", "Flyd": "F2 A3 B3 E4 A4", "F5": "F2 F3 C4 F4 C5",
    "Am": "A2 A3 C4 E4 A4", "Am7": "A2 G3 C4 E4 G4", "Am11": "A2 G3 C4 D4 E4", "Dm": "D3 A3 D4 F4 A4", "Dm7": "D3 A3 C4 F4 A4", "Dm11": "D3 A3 C4 F4 G4",
    "G": "G2 G3 B3 D4 G4", "G6": "G2 G3 B3 D4 E4", "Gsus": "G2 G3 C4 D4 G4", "G7sus": "G2 A3 C4 D4 F4", "G/B": "B2 G3 B3 D4 G4", "G5": "G2 G3 D4 G4 D5", "Em7": "E3 G3 B3 D4 G4", "Dsus": "D3 A3 D4 G4 A4",
}

# Ways to roll a chord, by beats in the bar: (beat, which note of the chord, how loud). The first notes of the bar come from the bass and the low note.
ROLLS = {
    3: [[(.5, 0, .5), (1, 1, .7), (1.5, 2, .55), (2.5, 1, .5)], [(.5, 0, .5), (1, 2, .7), (2, 1, .6), (2.5, 3, .5)], [(.5, 1, .5), (1, 2, .7), (2, 0, .55)], [(1, 1, .65), (1.5, 3, .5), (2, 2, .6)], [(.5, 0, .5), (1.5, 1, .55), (2, 2, .6), (2.5, 1, .45)]],
    4: [[(.5, 0, .5), (1, 1, .6), (2, 2, .7), (3, 1, .55), (3.5, 3, .45)], [(1, 1, .6), (1.5, 2, .55), (2.5, 1, .55), (3, 3, .55)], [(.5, 1, .5), (1.5, 2, .6), (2, 0, .55), (3, 2, .6)], [(1, 2, .65), (2, 1, .55), (2.5, 3, .5), (3.5, 1, .45)]],
    5: [[(.5, 0, .5), (1, 1, .6), (2, 2, .6), (2.5, 1, .5), (3, 3, .7), (4, 1, .5), (4.5, 2, .5)], [(1, 1, .6), (1.5, 2, .5), (2.5, 3, .55), (3, 0, .65), (3.5, 1, .5), (4.5, 2, .5)], [(.5, 1, .5), (1.5, 2, .55), (2, 3, .5), (3, 1, .7), (4, 2, .55)]],
    6: [[(2, 1, .5), (3, 0, .65), (5, 2, .5)], [(1, 1, .45), (2, 2, .5), (3, 1, .65), (5, 3, .45)], [(2, 2, .55), (3, 1, .6), (4, 3, .45), (5, 2, .45)]],
}
OPEN = {3: [[(1, 1, .5), (2, 2, .45)], [(1.5, 2, .45)], [(1, 2, .5)]], 4: [[(1.5, 1, .5), (3, 2, .45)], [(2, 2, .5)], [(1, 1, .45), (2.5, 3, .4)]], 5: [[(2, 1, .5), (3, 2, .45)], [(3, 2, .5)]], 6: [[(3, 1, .5)], [(2, 2, .45), (3, 1, .5)]]}

HOME = ["sea"]
SHORES = ["long_sand", "river_mouth", "grass_shoulder", "washing_cove"]

# For each piece: beats a minute, beats in a bar, where and when, and its parts. In a part, "tune" takes are played by the voice named before ">"
# (whistle, cup, tine, far), "answer" takes are cups that speak where the tune holds its breath. thin: use the open rolls. air: glasses under it.
PIECES = {
    "above_the_water": dict(bpm=86, bar=3, where=HOME, light=["day"], keys=[0], loud=-21,
        form=[["open"], ["a"], ["a2"], ["b"], ["a2", "a"], ["b", ""], ["a2"], ["close"]],
        open=dict(chords="C Fmaj7 C/E Am7", answer=["-:3|-:3|-:2 G5:1|C6:3", "-:3|-:1 E6:1 D6:1|-:3|-:3"]),
        a=dict(chords="C Fmaj7 C/E Am7 Dm7 F6 Cmaj7 Cadd9", tune=["whistle>C5:1 E5:1 G5:1|C6:2 A5:1|G5:3|-:3|D5:1 E5:1 G5:1|A5:2 G5:1|E5:3|-:3", "whistle>C5:1 E5:1 G5:1|C6:1.5 D6:.5 A5:1|G5:3|-:3|D5:1 E5:1 G5:1|A5:1 G5:1 D5:1|E5:3|-:3", "tine>C5:1 E5:1 G5:1|C6:2 A5:1|G5:3|-:2 E5:1|D5:1 E5:1 G5:1|A5:2 G5:1|E5:3|-:3"],
               answer=["-:3|-:3|-:1 E6:1 G6:1|C6:3|-:3|-:3|-:1 G5:1 D6:1|E6:2 D6:1", "-:3|-:3|-:2 G5:1|D6:1 C6:2|-:3|-:3|-:2 D6:1|G5:3", "-:3|-:3|-:1.5 G6:1.5|E6:3|-:3|-:3|-:3|-:1 C6:1 E6:1"]),
        a2=dict(chords="Am7 Fmaj7 C F C/E Dm11 C Cadd9", air=1, tune=["whistle>C5:1 E5:1 G5:1|C6:2 D6:1|E6:2 D6:1|C6:2 A5:1|G5:2 E5:1|D5:2 E5:1|C5:3|-:3", "whistle>C5:1 E5:1 G5:1|C6:2 D6:1|E6:1.5 D6:.5 C6:1|A5:2 C6:1|G5:2 E5:1|D5:1 E5:1 D5:1|C5:3|-:3", "cup>C5:1 E5:1 G5:1|C6:2 D6:1|E6:2 D6:1|C6:2 A5:1|G5:2 E5:1|D5:2 E5:1|C5:3|-:3"],
                answer=["-:3|-:3|-:3|-:3|-:3|-:3|-:1 G5:1 C6:1|E6:3", "-:3|-:3|-:3|-:3|-:3|-:3|-:2 G5:1|D6:1.5 G6:1.5"]),
        b=dict(chords="Fmaj7 Am7 G Em7 Fmaj7 Dm7 Gsus G", air=1, tune=["whistle>A5:2 B5:1|C6:2 E6:1|D6:3|G5:3|A5:2 B5:1|C6:2 A5:1|G5:3|-:3", "tine>A5:2 B5:1|C6:2 E6:1|D6:3|-:1 B5:1 G5:1|A5:2 B5:1|C6:1 D6:1 A5:1|G5:3|-:3", "cup>A5:3|E6:2 C6:1|D6:3|G5:3|A5:3|C6:2 A5:1|G5:3|-:3"],
               answer=["-:3|-:3|-:1 G6:1 D6:1|-:3|-:3|-:3|-:1 C6:1 D6:1|G6:3", "-:3|-:3|-:3|-:1 D6:1 G6:1|-:3|-:3|-:3|-:1 B5:1 D6:1"]),
        close=dict(chords="C Fmaj7 Cadd9", thin=1, air=1, answer=["-:1 G5:1 C6:1|E6:3|-:3", "-:2 C6:1|A5:3|G5:1 D6:2"])),

    "pegs_on_the_line": dict(band="story", bpm=90, bar=4, where=HOME, light=["day", "dawn"], walking=None, keys=[0, 0, -5], sway=.03, loud=-21.5,
        form=[["open"], ["a"], ["a"], ["b"], ["a", "b"], ["a"], ["close"]],
        open=dict(chords="F C/E Dm7 C", answer=["-:4|-:2 G5:1 C6:1|-:4|-:4"]),
        a=dict(chords="F C/E Dm7 C F Am7 Gsus C", tune=["cup>A5:1 C6:1 A5:.5 G5:.5 F5:1|G5:1.5 E5:.5 C5:2|D5:.5 E5:.5 F5:1 A5:1 G5:1|G5:3 -:1|A5:1 C6:1 D6:.5 C6:.5 A5:1|C6:1.5 A5:.5 G5:2|A5:1 G5:.5 E5:.5 D5:2|C5:3 -:1", "tine>A5:1 C6:1 A5:.5 G5:.5 F5:1|G5:1.5 E5:.5 C5:2|D5:.5 E5:.5 F5:1 A5:1 G5:1|E5:3 -:1|A5:1 C6:1 D6:.5 C6:.5 A5:1|G5:1.5 A5:.5 E5:2|D5:1 E5:.5 G5:.5 D5:2|C5:3 -:1", "tine>-:1 C6:1 A5:1 -:1|G5:1 -:1 E5:1 C5:1|-:1 F5:1 A5:1 -:1|G5:3 -:1|-:1 C6:1 D6:1 -:1|C6:1 -:1 A5:1 G5:1|-:1 G5:1 D5:2|C5:3 -:1"],
               answer=["-:4|-:4|-:4|-:1 C6:.5 E6:.5 G6:2|-:4|-:4|-:4|-:1 G5:1 E6:2", "-:4|-:3 G6:1|-:4|-:2 E6:1 C6:1|-:4|-:4|-:4|-:4"]),
        b=dict(chords="Dm7 Am7 F C Dm7 Em7 F Gsus", air=1, tune=["cup>D5:1 F5:1 A5:2|G5:1 E5:1 C5:2|A5:1 C6:1 D6:1 C6:1|G5:4|F5:1 A5:1 D6:2|D6:1 B5:1 G5:2|A5:1.5 G5:.5 F5:2|D5:2 G5:2", "tine>D5:1 F5:1 A5:2|G5:1 E5:1 C5:2|A5:1 C6:1 A5:2|G5:4|F5:1 A5:1 D6:2|B5:1 G5:1 D5:2|C6:1.5 A5:.5 F5:2|G5:4"],
               answer=["-:4|-:4|-:4|-:1 E6:1 D6:1 C6:1|-:4|-:4|-:4|-:4", "-:4|-:2 E6:2|-:4|-:2 G6:2|-:4|-:4|-:4|-:4"]),
        close=dict(chords="F C/E Cadd9", thin=1, answer=["-:4|-:1 G5:1 C6:1 E6:1|-:4", "A5:2 C6:2|G5:4|-:4"])),

    "first_light": dict(band="piano", bpm=62, bar=3, where=HOME, light=["dawn"], keys=[0], loud=-23, calm=1,
        form=[["open"], ["a"], ["b"], ["a", ""], ["b", "a"], ["close"]],
        open=dict(chords="G Cadd9 G Cadd9", thin=1, air=1, answer=["-:3|-:2 G5:1|-:3|-:1 D6:2", "-:3|-:3|-:1 D5:1 G5:1|-:3"]),
        a=dict(chords="G Em7 Cadd9 G G/B Em7 C Dsus", thin=1, air=1, tune=["cup>-:2 D5:1|G5:2 B5:1|G5:3|-:2 D5:1|G5:1 B5:1 D6:1|B5:3|G5:2 E5:1|A5:3", "whistle>-:2 D5:1|G5:2 B5:1|G5:3|-:2 D5:1|G5:2 D6:1|B5:3|G5:2 E5:1|D5:3"], answer=["-:3|-:3|-:1 E6:2|-:3|-:3|-:3|-:3|-:1 D6:2"]),
        b=dict(chords="C G/B Em7 G C G/B Dsus G", air=1, tune=["whistle>E5:1 G5:1 C6:1|B5:2 G5:1|G5:3|D5:3|E5:1 G5:1 C6:1|D6:2 B5:1|A5:2 G5:1|G5:3", "whistle>E5:1 G5:1 C6:1|B5:3|-:1 G5:1 E5:1|D5:3|E5:1 G5:1 C6:1|D6:3|A5:2 D5:1|G5:3"], answer=["-:3|-:3|-:3|-:1 G5:1 D6:1|-:3|-:3|-:3|-:1 B5:1 G6:1", "-:3|-:3|-:3|-:3|-:3|-:3|-:3|-:2 D6:1"]),
        close=dict(chords="Cadd9 G G5", thin=1, air=1, answer=["-:1 E6:2|D6:3|-:3", "-:3|-:1 G5:1 D6:1|-:3"])),

    "kettle_on": dict(band="strings", bpm=72, bar=3, where=HOME, light=["dusk"], keys=[0], loud=-22,
        form=[["open"], ["a"], ["b"], ["a"], ["b", ""], ["close"]],
        open=dict(chords="Am7 Em7 Fmaj7 Gsus", answer=["-:3|-:1 G5:2|-:3|-:3", "-:3|-:3|-:2 E6:1|D6:3"]),
        a=dict(chords="Am7 Em7 Fmaj7 C Am7 Em7 Fmaj7 Gsus", tune=["whistle>E5:1 A5:1 C6:1|B5:3|A5:1 C6:1 A5:1|G5:3|E5:1 A5:1 C6:1|D6:2 B5:1|C6:1 A5:2|G5:3", "tine>E5:1 A5:1 C6:1|B5:2 G5:1|A5:1 C6:1 A5:1|G5:3|E5:1 A5:1 C6:1|D6:2 B5:1|A5:1 G5:1 E5:1|D5:3", "cup>A5:3|G5:3|C6:2 A5:1|G5:3|A5:3|B5:2 D6:1|C6:3|-:3"], answer=["-:3|-:3|-:3|-:1 E6:1 C6:1|-:3|-:3|-:3|-:1 D6:1 G6:1", "-:3|-:1 D6:2|-:3|-:2 G6:1|-:3|-:3|-:3|-:3"]),
        b=dict(chords="Dm7 C/E Fmaj7 Gsus Am7 Em7 Fmaj7 C", air=1, tune=["whistle>F5:2 A5:1|G5:2 E5:1|A5:1 G5:1 E5:1|D5:3|E5:1 G5:1 A5:1|B5:2 G5:1|A5:1 G5:1 E5:1|C5:3", "whistle>A5:2 F5:1|G5:2 C6:1|A5:1 G5:1 E5:1|D5:3|C5:1 E5:1 A5:1|G5:2 D5:1|E5:1 G5:1 A5:1|G5:3", "tine>F5:2 A5:1|G5:2 E5:1|A5:3|D5:3|E5:1 G5:1 A5:1|B5:2 G5:1|A5:3|C5:3"], answer=["-:3|-:3|-:3|-:1 C6:1 D6:1|-:3|-:3|-:3|-:1 G5:1 E6:1", "-:3|-:3|-:3|-:3|-:3|-:3|-:3|-:2 C6:1"]),
        close=dict(chords="Am7 Fmaj7 Cadd9", thin=1, air=1, answer=["-:1 E5:1 A5:1|C6:3|G5:3", "-:3|-:2 E6:1|D6:3"])),

    "lamp_in_the_shell": dict(band="piano", bpm=56, bar=3, where=HOME, light=["night"], keys=[0], loud=-24, calm=1,
        form=[["open"], ["a"], ["b", ""], ["a"], ["close"]],
        open=dict(chords="Cadd9 Fmaj7 Am7 Gsus", thin=1, air=1, answer=["-:3|-:3|-:1 E5:2|-:3"]),
        a=dict(chords="Cadd9 Fmaj7 Dm7 Cmaj7 Am7 G6 Fmaj7 Cadd9", thin=1, air=1, tune=["cup>C5:1 E5:1 G5:1|C6:3|A5:3|G5:3|-:3|D5:1 E5:1 G5:1|A5:3|G5:2 E5:1", "tine>C5:1 E5:1 G5:1|C6:3|A5:3|G5:2 E5:1|-:3|D5:1 E5:1 G5:1|A5:3|G5:3", "cup>-:2 G5:1|C6:3|A5:3|G5:3|-:3|-:2 G5:1|A5:3|G5:1 E5:2"], answer=["-:3|-:3|-:3|-:3|-:1 E6:2|-:3|-:3|-:3"]),
        b=dict(chords="Am7 G Fmaj7 Dm7 F C/E Gsus C", air=1, thin=1, tune=["whistle>E5:2 G5:1|D5:3|C5:2 E5:1|A4:3|C5:2 A4:1|C5:2 E5:1|D5:3|C5:3", "whistle>C5:2 E5:1|D5:2 G5:1|E5:3|D5:2 A4:1|C5:3|E5:2 C5:1|D5:3|C5:3"], answer=["-:3|-:3|-:3|-:3|-:3|-:3|-:3|-:1 G5:1 C6:1", "-:3|-:3|-:1 C6:2|-:3|-:3|-:3|-:3|-:3"]),
        close=dict(chords="Fmaj7 Cadd9 C5", thin=1, air=1, answer=["-:1 C6:2|G5:3|-:3", "-:3|-:1 E6:2|-:3"])),

    "answering_lights": dict(bpm=50, bar=4, where=HOME, light=["night"], keys=[0], sway=.04, loud=-25, calm=1,
        form=[["a"], ["b", ""], ["a"], ["close"]],
        a=dict(chords="Flyd G6 Em7 Am7 Flyd G6 Cmaj7 Am7", still=1, air=1, tune=["far>-:1 E6:1 A5:2|D6:2 B5:2|G5:4|-:4|-:1 E6:1 B5:1 A5:1|B5:4|E5:2 G5:2|A5:4", "far>-:2 E6:2|D6:4|B5:2 G5:2|-:4|-:2 A5:2|B5:2 D6:2|G5:4|-:4", "cup>A5:2 B5:2|D6:4|-:4|E5:2 G5:2|A5:4|-:2 B5:2|E6:4|-:4"], answer=["-:4|-:4|-:4|-:2 E6:2|-:4|-:4|-:4|-:3 G6:1", "-:4|-:3 G6:1|-:4|-:4|-:4|-:4|-:4|-:4"]),
        b=dict(chords="Dm7 Em7 Flyd G6", still=1, air=1, tune=["tine>D5:2 A5:2|B5:4|A5:2 E5:2|D5:4", "far>-:1 F5:1 A5:2|G5:4|-:1 E5:1 B5:2|D6:4"]),
        close=dict(chords="Flyd Cadd9 C5", still=1, air=1, answer=["-:2 E6:2|G5:4|-:4", "-:1 A5:3|D6:4|-:4"])),

    "slow_feet": dict(band="story", bpm=196, bar=6, where=HOME, light=[], walking=True, keys=[0], loud=-21.5,
        form=[["open"], ["a"], ["b"], ["a"], ["b", "a", ""], ["close"]],
        open=dict(chords="C F C/E Gsus", answer=["-:6|-:6|-:3 G5:3|-:6"]),
        a=dict(chords="C F C/E Gsus Am7 Fmaj7 Gsus C", tune=["whistle>G5:3 E5:2 G5:1|A5:3 C6:3|G5:3 E5:2 C5:1|D5:6|E5:3 G5:2 A5:1|C6:3 A5:3|G5:2 A5:1 G5:2 D5:1|C5:6", "tine>G5:3 E5:2 G5:1|A5:3 C6:3|G5:3 E5:3|D5:6|E5:3 G5:2 A5:1|C6:3 A5:3|G5:3 D5:3|C5:6", "cup>G5:3 E5:3|A5:3 C6:3|G5:6|-:6|E5:3 G5:3|C6:3 A5:3|G5:6|-:6"], answer=["-:6|-:6|-:6|-:3 D6:2 G6:1|-:6|-:6|-:6|-:3 G5:2 E6:1", "-:6|-:6|-:6|-:2 C6:1 D6:3|-:6|-:6|-:6|-:6"]),
        b=dict(chords="Fmaj7 C/E Dm7 Am7 Fmaj7 C/E Gsus C", air=1, tune=["whistle>A5:3 C6:2 A5:1|G5:6|F5:3 A5:2 F5:1|E5:6|A5:3 C6:2 D6:1|E6:3 C6:3|D6:3 C6:2 A5:1|G5:6", "tine>A5:3 C6:3|G5:6|F5:3 A5:3|E5:6|A5:3 C6:3|E6:3 C6:3|D6:3 G5:3|C6:6"], answer=["-:6|-:3 E6:3|-:6|-:3 G6:3|-:6|-:6|-:6|-:3 E6:3", "-:6|-:6|-:6|-:2 A5:1 C6:3|-:6|-:6|-:6|-:6"]),
        close=dict(chords="C Fmaj7 Cadd9", thin=1, answer=["-:3 G5:3|-:6|-:6", "-:6|-:3 E6:3|D6:6"])),

    "long_sand": dict(band="strings", bpm=72, bar=4, where=["long_sand"], light=["dawn", "day"], keys=[0], loud=-22,
        form=[["open"], ["a"], ["b"], ["a", ""], ["b", "a"], ["close"]],
        open=dict(chords="G Cadd9 G Dsus", thin=1, answer=["-:4|-:2 E6:2|-:4|-:4", "-:4|-:4|-:1 D5:1 G5:2|-:4"]),
        a=dict(chords="G Cadd9 G Dsus Em7 Cadd9 G/B Dsus", thin=1, air=1, tune=["whistle>D5:1 G5:1 B5:2|G5:1 E5:3|D5:1 G5:1 B5:1 D6:1|A5:4|B5:1 G5:1 E5:2|G5:1 E5:1 D5:2|D5:1 G5:1 B5:2|A5:4", "whistle>D5:1 G5:1 B5:2|G5:1 E5:3|D5:1 G5:1 D6:2|A5:4|G5:1.5 B5:.5 E5:2|D5:1 E5:1 G5:2|B5:1 A5:1 G5:2|A5:4", "tine>D5:1 G5:1 B5:2|E5:4|D5:1 G5:1 D6:2|A5:4|B5:1 G5:1 E5:2|G5:1 E5:3|D5:1 G5:1 B5:2|A5:4"], answer=["-:4|-:4|-:4|-:2 D6:1 G6:1|-:4|-:4|-:4|-:2 D6:2", "-:4|-:2 G6:2|-:4|-:4|-:4|-:2 C6:1 E6:1|-:4|-:4"]),
        b=dict(chords="C G/B Am7 G C Em7 Am7 Dsus", air=1, tune=["whistle>E5:1.5 G5:.5 C6:2|B5:1.5 A5:.5 G5:2|A5:1 G5:1 E5:1 C5:1|D5:4|E5:1.5 G5:.5 C6:2|B5:1 D6:1 B5:2|A5:1 C6:1 B5:1 A5:1|A5:4", "tine>E5:1.5 G5:.5 C6:2|B5:1.5 A5:.5 G5:2|A5:2 E5:2|D5:4|E5:1.5 G5:.5 C6:2|D6:2 B5:2|A5:1 C6:1 A5:2|G5:4"], answer=["-:4|-:4|-:4|-:1 B5:1 D6:1 G6:1|-:4|-:4|-:4|-:4", "-:4|-:4|-:4|-:3 D6:1|-:4|-:4|-:4|-:2 G5:1 D6:1"]),
        close=dict(chords="Cadd9 G G5", thin=1, air=1, answer=["-:1 E6:1 D6:2|-:4|-:4", "-:4|-:2 D6:2|-:4"])),

    "river_mouth": dict(band="story", bpm=84, bar=5, where=["river_mouth"], light=["dawn", "day", "dusk"], keys=[0], sway=.03, loud=-22.5,
        form=[["open"], ["a"], ["b"], ["a"], ["b", ""], ["close"]],
        open=dict(chords="Am7 Am11 Fmaj7 G6", answer=["-:5|-:5|-:3 E6:2|-:5"]),
        a=dict(chords="Am7 Am11 Fmaj7 G6 Am7 C/E Fmaj7 Gsus", tune=["tine>E5:2 G5:1 A5:2|A5:1 G5:1 E5:3|C5:2 E5:1 A5:2|G5:5|E5:2 G5:1 A5:2|C6:2 G5:1 E5:2|A5:1 G5:1 E5:3|D5:5", "cup>-:2 G5:1 A5:2|E5:5|-:2 E5:1 A5:2|B5:5|-:2 G5:1 A5:2|C6:5|A5:2 G5:1 E5:2|D5:5", "tine>A5:3 G5:2|E5:5|A5:3 C6:2|B5:5|A5:3 G5:2|C6:3 G5:2|A5:3 E5:2|G5:5"], answer=["-:5|-:3 D6:1 E6:1|-:5|-:3 G6:2|-:5|-:5|-:5|-:3 C6:1 D6:1", "-:5|-:5|-:5|-:2 D6:1 B5:2|-:5|-:5|-:5|-:5"]),
        b=dict(chords="Dm7 Fmaj7 Am7 Em7 Dm7 Fmaj7 Gsus G6", air=1, tune=["tine>D5:2 F5:1 A5:2|A5:2 G5:1 E5:2|C6:3 A5:2|B5:5|D5:2 F5:1 A5:2|C6:2 A5:1 E5:2|G5:3 D5:2|E5:5", "cup>A5:5|C6:3 A5:2|G5:5|-:5|A5:5|E6:3 C6:2|D6:5|-:5"], answer=["-:5|-:5|-:5|-:2 D6:1 G6:2|-:5|-:5|-:5|-:2 B5:1 D6:2"]),
        close=dict(chords="Am7 Fmaj7 Cadd9", thin=1, answer=["-:5|-:2 C6:1 E6:2|G5:5", "-:3 E6:2|-:5|-:5"])),

    "green_pool": dict(bpm=58, bar=3, where=["green_pool"], light=[], keys=[0], sway=.04, loud=-23.5, calm=1,
        form=[["open"], ["a"], ["b"], ["a"], ["close"]],
        open=dict(chords="Flyd C/E Flyd G6", still=1, air=1, answer=["-:2 B5:1|-:3|-:1 E6:2|-:3", "-:3|-:2 G5:1|-:3|-:2 D6:1"]),
        a=dict(chords="Flyd C/E Flyd G6 Em7 Flyd Dm7 G6", thin=1, air=1, tune=["cup>B5:1 E6:2|G5:3|A5:1 B5:1 E6:1|D6:3|B5:2 G5:1|A5:1 B5:2|A5:1 D6:2|B5:3", "cup>-:1 B5:1 E6:1|G5:3|-:1 A5:1 B5:1|D6:3|G5:3|-:1 E6:1 B5:1|A5:3|G5:3", "far>E6:3|G5:2 C6:1|B5:3|D6:3|-:3|E6:2 B5:1|A5:2 F5:1|G5:3"], answer=["-:3|-:1 E6:1 G6:1|-:3|-:3|-:1 D6:2|-:3|-:3|-:1 G6:2", "-:3|-:3|-:3|-:1 B5:1 G6:1|-:3|-:3|-:3|-:3"]),
        b=dict(chords="Am7 Em7 Flyd C/E Dm7 Am7 Flyd G6", air=1, thin=1, tune=["whistle>A5:3|G5:2 E5:1|B5:3|G5:3|F5:2 A5:1|E5:3|A5:2 B5:1|D5:3", "whistle>C5:1 E5:1 A5:1|G5:3|E5:1 A5:1 B5:1|G5:3|D5:1 F5:1 A5:1|E5:3|B5:2 A5:1|G5:3"], answer=["-:3|-:1 D6:1 G6:1|-:3|-:1 E6:2|-:3|-:3|-:3|-:3", "-:3|-:3|-:3|-:2 C6:1|-:3|-:1 G6:2|-:3|-:3"]),
        close=dict(chords="Flyd C/E Cadd9", still=1, air=1, answer=["-:1 B5:1 E6:1|G5:3|-:3", "E6:3|-:1 G5:2|D6:3"])),

    "grass_shoulder": dict(band="strings", bpm=66, bar=3, where=["grass_shoulder"], light=["dawn", "day"], keys=[0], loud=-22,
        form=[["open"], ["a"], ["b"], ["a"], ["b", ""], ["close"]],
        open=dict(chords="G5 G5 F5 G5", thin=1, air=1, answer=["-:3|-:3|-:3|-:1 D6:2"]),
        a=dict(chords="G5 G5 C G5 F5 C F5 G5", thin=1, air=1, tune=["whistle>D5:1 E5:.5 G5:1.5|A5:2 B5:.5 A5:.5|G5:2 E5:1|D5:3|C5:1 D5:.5 F5:1.5|G5:2 A5:.5 G5:.5|F5:1 D5:1 C5:1|D5:3", "whistle>D5:1 G5:2|A5:1 B5:.5 A5:.5 G5:1|E5:3|D5:3|C5:1 F5:2|G5:1.5 A5:.5 E5:1|F5:1 D5:1 C5:1|D5:3", "tine>D5:1 E5:.5 G5:1.5|A5:2 G5:1|E5:3|D5:3|C5:1 D5:.5 F5:1.5|G5:3|F5:1 D5:1 C5:1|D5:3"], answer=["-:3|-:3|-:3|-:1 G5:1 D6:1|-:3|-:3|-:3|-:1 G6:2"]),
        b=dict(chords="C G/B Am7 G5 C G/B F5 G5", air=1, tune=["whistle>E5:1 G5:1 C6:1|D6:2 B5:1|C6:1 A5:2|G5:3|E5:1 G5:1 C6:1|B5:1 A5:1 G5:1|F5:2 A5:1|G5:3", "whistle>C6:2 G5:1|B5:1.5 A5:.5 G5:1|A5:1 E5:2|D5:3|C6:2 G5:1|D6:1.5 C6:.5 B5:1|A5:1 F5:2|G5:3"], answer=["-:3|-:3|-:3|-:1 D6:1 G6:1|-:3|-:3|-:3|-:3"]),
        close=dict(chords="F5 C G5", thin=1, air=1, answer=["-:3|-:1 E6:2|D6:3", "-:1 C6:2|G5:3|-:3"])),

    "sounding_caves": dict(bpm=50, bar=4, where=["sounding_caves"], light=[], keys=[0, 0, -5], sway=.04, loud=-24.5, calm=1,
        form=[["a"], ["b", "a"], ["", "b"], ["close"]],
        a=dict(chords="C5 C5 Am11 Am11 Fadd9 Fadd9 Gsus C5", still=1, air=1, tune=["far>C5:.5 E5:.5 G5:.5 C6:.5 A5:.5 G5:1.5|-:4|-:2 C5:.5 E5:.5 G5:1|-:4|C5:.5 E5:.5 G5:.5 C6:.5 A5:.5 G5:1.5|-:4|-:1 D5:1 G5:2|-:4", "far>-:2 G5:2|-:4|C5:.5 E5:.5 G5:.5 C6:.5 A5:.5 G5:1.5|-:4|-:4|A5:1 G5:3|-:2 D5:2|C5:4", "far>C5:1 E5:1 G5:2|-:4|-:1 E5:1 A5:2|-:4|C6:1 A5:1 G5:2|-:4|D5:1 G5:3|-:4"]),
        b=dict(chords="Am C/E Fadd9 G5", still=1, air=1, tune=["tine>-:1 A4:1 E5:2|G5:4|-:1 C5:1 A5:2|G5:4", "far>A5:4|-:2 G5:2|C6:4|-:1 D6:3"]),
        close=dict(chords="Fadd9 C5", still=1, air=1, answer=["-:1 G5:3|-:4", "-:2 C6:2|-:4"])),

    "washing_cove": dict(band="story", bpm=100, bar=3, where=["washing_cove"], light=["dawn", "day", "dusk"], keys=[0], loud=-21.5,
        form=[["open"], ["a"], ["a"], ["b"], ["a", ""], ["b"], ["a"], ["close"]],
        open=dict(chords="F C/E Dm7 C", answer=["-:3|-:3|-:1 A5:1 D6:1|C6:3"]),
        a=dict(chords="F C/E Dm7 Am7 F C Gsus C", tune=["whistle>C6:1 A5:1 F5:1|G5:2 E5:1|F5:1 A5:1 D6:1|C6:3|C6:1 A5:1 F5:1|G5:1 A5:1 G5:1|D5:1 G5:1 D5:1|C5:3", "cup>C6:1 A5:1 F5:1|G5:2 E5:1|F5:1 A5:1 D6:1|C6:3|A5:1 C6:1 A5:1|G5:2 E5:1|D5:1 G5:1 D5:1|C5:3", "tine>C6:1 A5:1 F5:1|G5:2 E5:1|F5:1 A5:1 D6:1|C6:2 A5:1|C6:1 A5:1 F5:1|G5:2 C6:1|D6:1 C6:1 G5:1|C6:3"], answer=["-:3|-:3|-:3|-:1 E6:1 G6:1|-:3|-:3|-:3|-:1 G5:1 E6:1", "-:3|-:3|-:3|-:2 G6:1|-:3|-:3|-:3|-:3"]),
        b=dict(chords="Dm7 Am7 Fmaj7 C Dm7 Am7 F Gsus", air=1, tune=["whistle>D5:2 F5:1|A5:2 E5:1|A5:1 C6:1 A5:1|G5:3|D5:2 F5:1|C6:2 A5:1|F5:1 A5:1 C6:1|D6:3", "tine>D5:1 F5:1 A5:1|E5:2 C5:1|A5:2 C6:1|G5:3|D5:1 F5:1 A5:1|C6:2 E5:1|A5:1 F5:1 A5:1|G5:3"], answer=["-:3|-:3|-:3|-:1 C6:1 E6:1|-:3|-:3|-:3|-:3"]),
        close=dict(chords="F C/E Cadd9", thin=1, answer=["C6:1 A5:2|G5:3|-:3", "-:3|-:1 C6:1 E6:1|-:3"])),

    "old_ice": dict(bpm=46, bar=4, where=["iceberg"], light=[], keys=[0], sway=.04, loud=-24.5, calm=1,
        form=[["a"], ["a", ""], ["close"]],
        a=dict(chords="Am Em7 Fmaj7 Fmaj7 Am G Fmaj7 Am", still=1, air=1, tune=["far>E6:4|B5:2 D6:2|C6:4|-:4|E6:2 C6:2|B5:4|C6:2 A5:2|-:4", "far>-:2 A5:2|G5:4|E6:4|-:2 C6:2|A5:4|-:2 D6:2|C6:4|-:4", "cup>-:4|B5:4|-:2 A5:2|C6:4|-:4|D6:4|-:2 E6:2|C6:4"], answer=["-:4|-:3 G6:1|-:4|-:4|-:4|-:4|-:4|-:2 E6:2", "-:4|-:4|-:4|-:3 G6:1|-:4|-:4|-:4|-:4"]),
        close=dict(chords="Fmaj7 Am", still=1, air=1, answer=["-:2 E6:2|-:4", "C6:4|-:4"])),

    "last_of_the_sun": dict(band="strings", bpm=64, bar=3, walking=None, where=["sea", "long_sand", "grass_shoulder"], light=["dusk"], keys=[0], loud=-22.5, calm=1,
        form=[["open"], ["a"], ["b"], ["a"], ["close"]],
        open=dict(chords="Dm7 Am7 Fmaj7 C", thin=1, air=1, answer=["-:3|-:3|-:1 C6:2|-:3"]),
        a=dict(chords="Dm7 Am7 F C Dm7 Am7 Fmaj7 Gsus", thin=1, air=1, tune=["whistle>D5:1 F5:1 A5:1|G5:2 E5:1|F5:1 E5:1 C5:1|E5:3|D5:1 F5:1 A5:1|C6:2 A5:1|A5:1 G5:1 E5:1|D5:3", "whistle>A5:2 F5:1|E5:3|A5:1 C6:1 A5:1|G5:3|A5:2 D6:1|C6:2 G5:1|A5:1 E5:2|D5:3", "tine>D5:1 F5:1 A5:1|E5:3|C5:1 E5:1 A5:1|G5:3|D5:1 F5:1 A5:1|C6:3|A5:1 E5:2|D5:3"], answer=["-:3|-:3|-:3|-:1 G5:1 C6:1|-:3|-:3|-:3|-:1 D6:2", "-:3|-:1 E6:2|-:3|-:3|-:3|-:3|-:3|-:2 G6:1"]),
        b=dict(chords="F C/E Gsus Am7 F C/E Gsus C", air=1, tune=["whistle>C6:2 A5:1|G5:1 E5:2|D5:1 G5:2|E5:3|C6:2 A5:1|G5:1 C6:2|D6:2 G5:1|C6:3", "tine>C6:2 A5:1|G5:3|D5:1 G5:1 D6:1|C6:3|A5:2 F5:1|E5:3|D5:1 G5:2|C5:3"], answer=["-:3|-:3|-:3|-:1 A5:1 E6:1|-:3|-:3|-:3|-:1 E6:1 G6:1"]),
        close=dict(chords="Dm7 Fmaj7 Cadd9", thin=1, air=1, answer=["-:3|A5:1 C6:2|-:3", "-:1 A5:2|G5:3|-:3"])),

    "shore_at_night": dict(band="piano", bpm=54, bar=3, where=SHORES, light=["night"], keys=[0, -5], sway=.04, loud=-24, calm=1,
        form=[["open"], ["a"], ["b", ""], ["a"], ["close"]],
        open=dict(chords="Am7 Fmaj7 Cadd9 Gsus", still=1, air=1, answer=["-:3|-:1 E6:2|-:3|-:3", "-:3|-:3|-:2 G5:1|-:3"]),
        a=dict(chords="Am7 Fmaj7 Cadd9 Gsus Am7 Fmaj7 Dm7 Gsus", thin=1, air=1, tune=["cup>E5:1 G5:1 A5:1|C6:3|G5:3|D5:3|E5:1 G5:1 A5:1|E6:3|D6:2 A5:1|G5:3", "tine>A5:3|C6:2 A5:1|G5:3|-:3|A5:3|E5:2 A5:1|F5:3|G5:3", "far>E6:3|C6:3|G5:3|-:3|E6:2 G5:1|A5:3|D6:3|-:3"], answer=["-:3|-:3|-:1 D6:2|-:3|-:3|-:3|-:3|-:1 C6:2", "-:3|-:3|-:3|-:2 G6:1|-:3|-:3|-:3|-:3"]),
        b=dict(chords="F C/E Dm7 Am7", thin=1, air=1, tune=["tine>A5:2 C6:1|G5:3|F5:2 A5:1|E5:3", "cup>C6:3|E5:2 G5:1|A5:3|G5:3"]),
        close=dict(chords="Fmaj7 Cadd9 C5", still=1, air=1, answer=["-:1 E6:2|-:3|-:3", "A5:3|G5:3|-:3"])),

    "rain_on_the_tarp": dict(band="piano", bpm=66, bar=4, where=[], light=[], rain=True, keys=[0, -5], sway=.04, loud=-23.5, calm=1,
        form=[["open"], ["a"], ["b"], ["a", ""], ["close"]],
        open=dict(chords="Fmaj7 Cmaj7 Fmaj7 Cmaj7", thin=1, answer=["-:4|-:2 G5:1 E5:1|-:4|-:4", "-:4|-:4|-:1 E6:1 C6:2|-:4"]),
        a=dict(chords="Fmaj7 Cmaj7 Am7 Em7 Fmaj7 Cmaj7 Dm7 Gsus", air=1, tune=["cup>E6:.5 C6:.5 A5:1 -:2|G5:.5 E5:.5 B5:1 -:2|-:1 C6:.5 A5:.5 E5:2|G5:4|E6:.5 C6:.5 A5:1 -:2|-:1 G5:1 E5:2|D5:.5 F5:.5 A5:1 C6:2|D6:4", "tine>A5:1 E5:1 C5:2|B5:1 G5:1 E5:2|C6:1 A5:1 E5:2|D5:4|A5:1 E5:1 C6:2|B5:1 G5:1 E5:2|A5:1 F5:1 D5:2|G5:4", "cup>-:1 A5:1 -:2|-:2 G5:2|-:1 E5:.5 A5:.5 C6:2|B5:4|-:1 C6:1 -:2|-:2 E6:1 B5:1|-:1 A5:1 F5:2|G5:4"], answer=["-:4|-:4|-:4|-:2 D6:1 G6:1|-:4|-:4|-:4|-:4", "-:4|-:3 G6:1|-:4|-:4|-:4|-:4|-:4|-:2 G5:1 C6:1"]),
        b=dict(chords="Am7 Em7 Fmaj7 C6 Am7 Em7 Fmaj7 Gsus", thin=1, air=1, tune=["tine>E5:2 A5:2|G5:4|A5:2 C6:2|G5:4|C6:2 A5:2|B5:3 G5:1|A5:2 E5:2|D5:4", "cup>A5:4|D6:2 B5:2|C6:4|-:4|E6:4|D6:2 G5:2|A5:4|-:4"], answer=["-:4|-:2 B5:1 D6:1|-:4|-:4|-:4|-:4|-:4|-:4"]),
        close=dict(chords="Fmaj7 Cmaj7 Cadd9", thin=1, air=1, answer=["-:1 E6:1 C6:2|-:4|G5:4", "-:4|B5:2 G5:2|-:4"])),
}

# The same tunes played by others, so that every place and time of day has at least three pieces to go round.
AGAIN = {
    "above_the_water": ["strings", "piano", "story"], "first_light": ["strings"], "kettle_on": ["piano"], "last_of_the_sun": ["piano"],
    "lamp_in_the_shell": ["strings"], "answering_lights": ["piano"], "shore_at_night": ["strings", "clay"], "long_sand": ["piano", "clay"],
    "river_mouth": ["strings", "piano"], "green_pool": ["piano", "strings"], "grass_shoulder": ["piano", "clay"], "washing_cove": ["strings", "piano"],
    "sounding_caves": ["piano", "strings"], "old_ice": ["piano"], "slow_feet": ["strings"],
}
PLAYED = {"clay": "on teacups", "strings": "on strings", "piano": "at the piano", "story": "with the band"}
for piece, bands in AGAIN.items():
    for band in bands:
        PIECES["%s_%s" % (piece, band)] = dict(PIECES[piece], band=band, name="%s, %s" % (piece.replace("_", " ").capitalize(), PLAYED[band]))
