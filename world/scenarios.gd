extends RefCounted
## Scenarios: the gap a round is played on, without a bridge. Designs are
## generated to fit each one.
##
## Units are the simulation's: one bay (one deck piece) is 50 long. x runs to
## the right, y runs DOWN, and the deck's left end is at (0, 0). The deck has
## `bays` pieces in a straight line from (0, 0) to (bays * 50, rise); a
## negative rise climbs.
##
## Banks: "rock" has a vertical face that pieces can be pinned to; "earth" is a
## soft slope that takes nothing but the road end. `bottom` is where the bank
## meets the river bed.
## Anchors: places a piece may be pinned. Rock banks also have one a bay back
## along the road, for towers and backstays. kind is "bank" (on the road),
## "face" (a cliff face below the road), "pier" (the top of a rock in the
## river) or "hook" (a rock face above the road).
## keep_clear: no piece may enter these rectangles. Earth banks take no pins.
## runs: three convoys of rising difficulty, each crossing in order. The
## scenario is played three times, once per run; later runs also draw
## designs that are harder to tell apart.

const BAY := 50.0

const HILLS := [
	{
		name = "Brook",
		idea = "A short hop over a brook. Nearly anything holds, if it is joined up.",
		bays = 4, rise = 0.0, water = 55.0,
		left = {kind = "rock", bottom = 80.0}, right = {kind = "rock", bottom = 80.0},
		anchors = [[-50, 0, "bank"], [250, 0, "bank"], [0, 0, "bank"], [200, 0, "bank"], [0, 40, "face"], [200, 40, "face"]],
		runs = [["pickup"], ["car", "tractor"], ["van", "truck stop"]],
	},
	{
		name = "Mill river",
		idea = "The standard crossing: banks to pin to, and cliff faces below for struts or an arch.",
		bays = 6, rise = 0.0, water = 105.0,
		left = {kind = "rock", bottom = 140.0}, right = {kind = "rock", bottom = 140.0},
		anchors = [[-50, 0, "bank"], [350, 0, "bank"], [0, 0, "bank"], [300, 0, "bank"], [0, 58, "face"], [300, 58, "face"]],
		runs = [["pickup", "van"], ["tractor stop"], ["truck", "bus"]],
	},
	{
		name = "Wide river",
		idea = "Twice the brook. A shallow bridge sags here: it needs depth, an arch or cables.",
		bays = 8, rise = 0.0, water = 115.0,
		left = {kind = "rock", bottom = 150.0}, right = {kind = "rock", bottom = 150.0},
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [0, 60, "face"], [400, 60, "face"]],
		runs = [["car", "van"], ["van", "tanker"], ["pickup", "truck stop", "bus"]],
	},
	{
		name = "Rock in the river",
		idea = "A rock mid-stream. Two short spans can beat one long one, if the bridge uses it.",
		bays = 8, rise = 0.0, water = 115.0,
		left = {kind = "rock", bottom = 150.0}, right = {kind = "rock", bottom = 150.0},
		piers = [{x = 200.0, top = 30.0, w = 46.0}],
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [0, 60, "face"], [400, 60, "face"], [200, 30, "pier"]],
		runs = [["pickup", "van"], ["tractor", "truck"], ["van stop", "tanker", "bus"]],
	},
	{
		name = "Up the valley",
		idea = "The road climbs one bay. The low end carries more of the load, and arches lean.",
		bays = 6, rise = -50.0, water = 110.0,
		left = {kind = "rock", bottom = 145.0}, right = {kind = "rock", bottom = 145.0},
		anchors = [[-50, 0, "bank"], [350, -50, "bank"], [0, 0, "bank"], [300, -50, "bank"], [0, 58, "face"], [300, 20, "face"]],
		runs = [["pickup"], ["van stop"], ["tractor", "truck"]],
	},
	{
		name = "Barge channel",
		idea = "Barges pass underneath: nothing may hang below the middle of the span.",
		bays = 7, rise = 0.0, water = 105.0,
		left = {kind = "rock", bottom = 140.0}, right = {kind = "rock", bottom = 140.0},
		anchors = [[-50, 0, "bank"], [400, 0, "bank"], [0, 0, "bank"], [350, 0, "bank"], [0, 58, "face"], [350, 58, "face"]],
		keep_clear = [{rect = Rect2(75, 8, 200, 97), label = "Barges"}],
		runs = [["car", "pickup"], ["van", "truck"], ["tanker stop", "bus"]],
	},
	{
		name = "Under the power line",
		idea = "A power line runs low over the road: the bridge has to work from below.",
		bays = 6, rise = 0.0, water = 130.0,
		left = {kind = "rock", bottom = 165.0}, right = {kind = "rock", bottom = 165.0},
		anchors = [[-50, 0, "bank"], [350, 0, "bank"], [0, 0, "bank"], [300, 0, "bank"], [0, 55, "face"], [0, 105, "face"],
			[300, 55, "face"], [300, 105, "face"]],
		keep_clear = [{rect = Rect2(-70, -95, 440, 67), label = "Power line"}],
		power_line = -60.0,
		runs = [["pickup", "van"], ["tractor", "tanker"], ["car", "truck stop", "bus"]],
	},
	{
		name = "Crag and meadow",
		idea = "The road leaves a tunnel in a crag and lands on soft meadow. Only the rock side can carry much.",
		bays = 6, rise = 0.0, water = 105.0,
		left = {kind = "rock", bottom = 140.0}, right = {kind = "earth", bottom = 140.0},
		crag = {face = -40.0, top = -150.0},
		anchors = [[-50, 0, "bank"], [0, 0, "bank"], [300, 0, "bank"], [0, 58, "face"], [-40, -70, "hook"], [-40, -120, "hook"]],
		runs = [["pickup"], ["car", "tractor stop"], ["van", "tanker"]],
	},
	{
		name = "Soft banks",
		idea = "Earth banks crumble: only the road ends can be pinned, nothing below them.",
		bays = 6, rise = 0.0, water = 90.0,
		left = {kind = "earth", bottom = 120.0}, right = {kind = "earth", bottom = 120.0},
		anchors = [[0, 0, "bank"], [300, 0, "bank"]],
		runs = [["car"], ["pickup", "van stop"], ["van", "truck"]],
	},
	{
		name = "Gorge",
		idea = "A deep gorge: room for a tall arch, or long struts from far below. A full convoy crosses.",
		bays = 7, rise = 0.0, water = 260.0,
		left = {kind = "rock", bottom = 290.0}, right = {kind = "rock", bottom = 290.0},
		anchors = [[-50, 0, "bank"], [400, 0, "bank"], [0, 0, "bank"], [350, 0, "bank"], [0, 60, "face"], [0, 140, "face"], [0, 220, "face"],
			[350, 60, "face"], [350, 140, "face"], [350, 220, "face"]],
		runs = [["pickup", "van"], ["van", "tanker"], ["truck stop", "bus", "tanker"]],
	},
]


## A convoy entry as players read it: "truck stop" is "Truck (stops halfway)".
static func vehicle_text(entry: String) -> String:
	var parts := entry.split(" ")
	var text := parts[0].capitalize()
	if parts.size() > 1 and parts[1] == "stop":
		text += " (stops halfway)"
	return text


static func convoy_text(convoy: Array) -> String:
	return ", ".join(convoy.map(func(v): return vehicle_text(v)))
