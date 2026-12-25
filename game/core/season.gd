class_name Season
extends RefCounted
## The time of year on the island, which lies in the south: warmest in January, wettest in August. It is the same for
## everybody wherever they live, because the sky, the animals and the whales are southern too, and because friends in one
## world have to see the same.
## All of it comes from the date alone and is worked out afresh each time. Nothing is saved, so a phone with the wrong date
## changes the look and nothing else. Nothing is given or taken by a season either: it makes things more or less likely,
## never impossible. What is seen in one is still to be had in the others, and comes back each year.

const YEAR := 365.2425 * 86400.0
const NEW_YEAR := 1767225600.0  ## The start of 2026, in seconds since 1970.
const HOTTEST := 20.0  ## Days into the year.
const GREENEST := 237.0  ## Late August, after the winter's rain.
const WHALES := [238.0, 88.0]  ## They go by from June to November: the middle, and days to either side.
const CALVES := 262.0  ## From then on they come back the other way, with their young.
const WATTLE := [240.0, 48.0]

static var want := -1.0  ## A day of the year that it must be, for tests and pictures.


## Days since the first of January, 0 to 365.
static func day(utc: float) -> float:
	if want >= 0.0:
		return want
	return fposmod(utc - NEW_YEAR, YEAR) / 86400.0


## 1 in the middle of summer, -1 in the middle of winter.
static func warmth(utc: float) -> float:
	return cos((day(utc) - HOTTEST) / 365.2425 * TAU)


## 1 when the wild grass is at its greenest, -1 when it is dry and golden.
static func green(utc: float) -> float:
	return cos((day(utc) - GREENEST) / 365.2425 * TAU)


## How far into a stretch of the year: 0 outside it, 1 for most of it. `when` is its middle and half its length, in days.
static func within(utc: float, when: Array) -> float:
	var off := absf(fposmod(day(utc) - float(when[0]) + 182.62, 365.2425) - 182.62)
	return smoothstep(1.0, 0.75, off / float(when[1]))


static func has_calves(utc: float) -> bool:
	return day(utc) >= CALVES and within(utc, WHALES) > 0.0


## How much likelier an animal is just now. `peak` in data/wildlife.json is the first and last month it is mostly seen in.
static func favours(utc: float, animal: Dictionary) -> float:
	if not animal.has("peak"):
		return 1.0
	var from := (float(animal.peak[0]) - 1.0) * 30.44
	var long := fposmod(float(animal.peak[1]) - float(animal.peak[0]), 12.0) * 30.44 + 30.44
	return lerpf(0.5, 2.0, within(utc, [from + long * 0.5, long * 0.5 + 12.0]))


## The hour the light goes by when the clock says `hour`: summer evenings are long, and winter nights come early.
## Every light still has its hours on every day of the year, and dusk never begins later than five, because some animals wait
## for it.
static func light_hour(hour: float, utc: float) -> float:
	var w := warmth(utc)
	var late := w * 1.25
	var early := w * 0.5
	var clock := [0.0, 5.0 - early, 8.0 - early, 12.5, 17.0 + minf(late, 0.0), 20.0 + late, 24.0]
	var light := [0.0, 5.0, 8.0, 12.5, 17.0, 20.0, 24.0]
	for i in 6:
		if hour < clock[i + 1]:
			return remap(hour, clock[i], clock[i + 1], light[i], light[i + 1])
	return hour
