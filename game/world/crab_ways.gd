class_name CrabWays
extends RefCounted
## What makes one kind of small crab move unlike another: a few small traits for each, in one table. Where they go and what
## they do there is in SmallCrabs.HABITS.

## pace: how fast it walks. sleepy: how far its lids hang. perky: how high it carries itself. bouncy: how much its walk
## bobs. sidle: how far it turns from the way it goes, as crabs do. shy: 1 hides from what it doesn't know, -1 walks up to
## anybody. does: the small things it does while nothing is going on. often: seconds between them, more or less.
const KINDS := {
	"biscuit": {"pace": 1.15, "shy": -1, "bouncy": 1.3, "perky": 0.5, "does": ["sniff", "snip", "look_out"], "often": 5.0},
	"pebble": {"pace": 0.75, "shy": 1, "sleepy": 0.1, "bouncy": 0.5, "does": ["startle", "listen"], "often": 9.0},
	"dapple": {"pace": 0.70, "sleepy": 0.6, "bouncy": 0.7, "does": ["yawn", "stretch", "wipe"], "often": 7.0},
	"button": {"pace": 0.95, "perky": 0.2, "bouncy": 0.6, "does": ["wipe", "polish", "tap"], "often": 5.0},
	"reed": {"pace": 0.90, "perky": 0.9, "sidle": 0.5, "does": ["look_out", "stretch"], "often": 6.0},
	"mudpie": {"pace": 1.10, "shy": -1, "bouncy": 1.6, "does": ["wiggle", "drum", "shake"], "often": 5.0},
	"moss": {"pace": 0.85, "sleepy": 0.25, "bouncy": 0.8, "does": ["sniff", "nod"], "often": 7.0},
	"straw": {"pace": 0.95, "sleepy": 0.2, "sidle": 0.8, "does": ["listen", "wiggle"], "often": 7.0},
	"barnacle": {"pace": 0.60, "sleepy": 0.35, "bouncy": 0.4, "does": ["shrug", "nod", "tap"], "often": 8.0},
	"teacup": {"pace": 0.90, "perky": 0.6, "bouncy": 0.6, "does": ["bow", "polish", "wipe"], "often": 6.0},
	"berry": {"pace": 0.80, "shy": 1, "sleepy": 0.45, "does": ["yawn", "sniff"], "often": 8.0},
	"bottle": {"pace": 0.95, "perky": 0.4, "does": ["polish", "look_out"], "often": 6.0},
	"thimble": {"pace": 1.00, "perky": 1.0, "bouncy": 0.5, "does": ["polish", "tap", "bow"], "often": 5.0},
	"fernlet": {"pace": 0.85, "shy": 1, "bouncy": 1.1, "does": ["listen", "stretch"], "often": 7.0},
	"thistle": {"pace": 0.85, "bouncy": 1.0, "sidle": -0.6, "does": ["wiggle", "shrug", "wave"], "often": 6.0},
	"bell": {"pace": 1.00, "shy": -1, "bouncy": 1.4, "perky": 0.4, "does": ["shake", "nod", "listen"], "often": 6.0},
	"garden": {"pace": 0.70, "sleepy": 0.15, "bouncy": 0.5, "does": ["sniff", "polish", "nod"], "often": 7.0},
	"ember": {"pace": 0.75, "sleepy": 0.5, "bouncy": 0.7, "does": ["yawn", "shrug"], "often": 8.0},
	"frost": {"pace": 0.80, "shy": 1, "perky": 0.3, "does": ["shake", "look_out"], "often": 7.0},
	"musicbox": {"pace": 1.00, "bouncy": 1.5, "does": ["drum", "tap", "nod"], "often": 5.0},
	"moonmilk": {"pace": 0.70, "shy": 1, "sleepy": 0.3, "does": ["listen", "wave"], "often": 8.0},
	"stargazer": {"pace": 0.80, "perky": 0.7, "does": ["look_out", "wipe", "nod"], "often": 7.0},
	"lantern_keeper": {"pace": 0.90, "shy": -1, "perky": 0.9, "bouncy": 0.4, "does": ["look_out", "wipe", "polish"], "often": 6.0},
	"little_giant": {"pace": 0.55, "shy": -1, "sleepy": 0.2, "bouncy": 1.8, "does": ["stretch", "nod", "yawn"], "often": 8.0},
}


static func of(kind: String, what: String) -> float:
	return KINDS.get(kind, {}).get(what, 1.0 if what in ["pace", "bouncy"] else 0.0)


static func small_habit(kind: String) -> String:
	return (KINDS.get(kind, {}).get("does", ["wipe"]) as Array).pick_random()


## How long until the next one.
static func pause(kind: String) -> float:
	return KINDS.get(kind, {}).get("often", 7.0) * randf_range(0.6, 1.5)


## How at ease one is with the player: 0 hides, 1 peeps out, 2 leans into a finger, 3 climbs on a foot. `close` is how well
## they know each other, 0 to 3. In the end every kind gets there.
static func ease(kind: String, close: int) -> int:
	return clampi(close - int(of(kind, "shy")), 0, 3) if close < 3 else 3
