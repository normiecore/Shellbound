"""Makes privacy.html and support.html, the two public pages the App Store asks for, in a folder of their own.

    python3 scripts/public_pages.py OUT_FOLDER

The policy's words are the game's own privacy page (game/data/privacy.json), so the two always agree. Only what is switched
on for players goes in: the switches are read from game/project.godot. pages.yml puts them online when they change on main.
"""
import html
import json
import re
import sys
from pathlib import Path

OUT = Path(sys.argv[1])
GAME = Path(__file__).parent.parent / "game"
EMAIL = "hello@dataaustralia.org"

HEAD = """<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title}</title>
<style>
:root{{color-scheme:light dark;--paper:#fdf6e6;--ink:#143040;--link:#1f5a4c}}
@media(prefers-color-scheme:dark){{:root{{--paper:#143040;--ink:#fdf6e6;--link:#f2c46b}}}}
body{{margin:0;background:var(--paper);color:var(--ink);font:1.0625rem/1.6 Georgia,serif}}
main{{max-width:38rem;margin:0 auto;padding:2rem 1.25rem 4rem}}
h1{{font-size:1.9rem;line-height:1.2;margin:0 0 .5rem}}h2{{font-size:1.2rem;margin:2rem 0 .25rem}}p{{margin:.5rem 0}}
a{{color:var(--link)}}footer{{margin-top:3rem}}
</style></head><body><main>
"""

SUPPORT = [
    ("How do I open Settings?", "Touch the cog at the top right. Settings is also in the satchel, at the bottom right."),
    ("I don't know what to do next.", "Touch Nipper, the small blue crab, for an idea. If the ideas have gone quiet, turn on Ideas in Settings."),
    ("Can I steer the crab?", "Yes. Touch its eyes to sit up front, then touch a place on the coast, or Where to? for the list. The crab takes you there."),
    ("Will anything go wrong if I stay away?", "No. Plants keep growing, nothing withers, and your crabs are happy to wait."),
    ("The words are too small, or there is too much movement.", "Settings has larger text and less movement. Both follow your iPhone's own settings until you change them."),
    ("Can I play without sound?", "Yes. Turn off Sound or Music in Settings."),
    ("Where are the postcards and the crab book?", "In the satchel. They turn up there once you have made your first thing."),
    ("How do I move my home to a new iPhone?", "On the old phone, open Settings, then Homes, and choose Keep copies in iCloud. Then put the game away while you have signal. "
     "On the new phone, sign in to the same Apple Account and open the game. In Settings, under Homes, turn on copies there too. It can take a few minutes for your home to arrive."),
    ("How do I start again?", "Settings, then Start again. The home you had is kept in Settings, under Homes, in case you change your mind."),
    ("What happens if I delete the game?", "The homes on that phone go with it. If you want to keep one, turn on copies in iCloud first."),
    ("What does it cost?", "Nothing. There are no ads and nothing to buy."),
]


def switches():
    text = (GAME / "project.godot").read_text()
    on = {k: f"\n{k}=true" in text for k in ("friends", "visits")}
    # Settings > Homes is on every iPhone, whether or not copies are on from the start. The testers' pages are not in the store.
    return {**on, "no_visits": not on["visits"], "homes": True, "testing": False}


def words(text):
    text = html.escape(text.replace("{game}", "Teacup Tide"), quote=False)
    text = text.replace(EMAIL, f'<a href="mailto:{EMAIL}">{EMAIL}</a>')
    return text.replace("apple.com/legal/privacy", '<a href="https://www.apple.com/legal/privacy/">apple.com/legal/privacy</a>')


def privacy():
    data, on = json.loads((GAME / "data/privacy.json").read_text()), switches()
    out = [HEAD.format(title="Teacup Tide privacy policy"), "<h1>Teacup Tide privacy policy</h1>", f"<p>Last updated {data['updated']}</p>",
           "<p>This is for the iPhone game Teacup Tide, made by the developer named on its App Store page. The same words are in the game, in Settings, under Privacy.</p>"]
    for part in data["parts"]:
        if on.get(part.get("when", ""), True):
            if "title" in part:
                out.append(f"<h2>{html.escape(part['title'])}</h2>")
            out.append(f"<p>{words(part['text'])}</p>")
    out += ["<h2>This web page</h2>", "<p>This page has no cookies and no tracking of ours. GitHub hosts it, and may record the internet address of anyone who "
            'visits, for security. See <a href="https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement">GitHub\'s privacy statement</a>.</p>',
            '<footer><a href="support.html">Help with Teacup Tide</a></footer>', "</main></body></html>\n"]
    return "\n".join(out)


def support():
    out = [HEAD.format(title="Help with Teacup Tide"), "<h1>Help with Teacup Tide</h1>",
           f'<p>Write to <a href="mailto:{EMAIL}">{EMAIL}</a>. Tell us which iPhone you have and the version shown at the bottom of Settings, and we will write back.</p>']
    for asked, answer in SUPPORT:
        out += [f"<h2>{html.escape(asked, quote=False)}</h2>", f"<p>{words(answer)}</p>"]
    out += ['<footer><a href="privacy.html">Privacy policy</a></footer>', "</main></body></html>\n"]
    return "\n".join(out)


OUT.mkdir(parents=True, exist_ok=True)
for name, page in {"privacy": privacy(), "support": support()}.items():
    if re.search(r"shellbound|\{\w+\}|\[", page.split("</style>")[1], re.I):
        sys.exit(f"{name}: the old name or an unfilled gap is in it")
    (OUT / f"{name}.html").write_text(page)
    print(f"{name}.html written")
