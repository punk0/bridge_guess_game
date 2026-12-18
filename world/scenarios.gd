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
## picture (optional): the 3D view (world/level_view.gd) draws it as the world
## picture's valley (world/hills_faceted.gd), fitted to its gap; it needs rock
## banks and a level road. Others get plain ground built from their shapes.
## pairs (optional): may also draw world/loads.gd's loads with pairs of vehicles.
## vehicles (optional): the only vehicles its loads may use. A world keeps few
## vehicles, so players learn each one's weight; pairs give heavier tests.
## loads (optional): indices into world/loads.gd HILLS that this scenario may
## draw; all of them when left out. Each scenario is three levels (tiers 1 to
## 3); every play draws a load and four designs from the scenario's pool.
## entry: how far before the gap each test's vehicle starts (its front wheel):
## beyond what the 3D cards show of the road on the widest cards (the Sony's,
## 2.9:1, with the pool's tallest bridge; tools/road_view.gd), plus 12.

## Names are for the data files and tools (designs/hills/<name>.json); players
## only see level numbers.

## The Green hills sky, the same blue in every valley (asked 14 December
## 2026; each valley had its own pale haze): the horizon and fog colour, and
## the colour high overhead. Each valley keeps its own sun and shade.
const Sim := preload("res://sim/bridge_sim.gd")

const SKY_HORIZON := Color("B4D8F4")
const SKY_TOP := Color("4F92E0")

## The Industrial sky: smoke haze, grey-gold low down, a duller blue above.
const SMOKE_HORIZON := Color("CFC8BA")
const SMOKE_TOP := Color("8C9DAE")

const BAY := 50.0

const HILLS := [
	{
		name = "Brook", more = true,
		entry = 170,
		idea = "A short hop over a brook. Nearly anything holds, if it is joined up.",
		bays = 4, rise = 0.0, water = 55.0, picture = true, pairs = true,
		vehicles = ["car", "van", "tractor", "truck"],
		left = {kind = "rock", bottom = 80.0}, right = {kind = "rock", bottom = 80.0},
		anchors = [[-50, 0, "bank"], [250, 0, "bank"], [0, 0, "bank"], [200, 0, "bank"], [0, 40, "face"], [200, 40, "face"]],
	},
	{
		name = "Mill river",
		entry = 210,
		idea = "The standard crossing: banks to pin to, and cliff faces below for struts or an arch.",
		bays = 6, rise = 0.0, water = 105.0, picture = true, pairs = true,
		# Its own valley (world/hills_mill.gd), the river turning left upstream.
		look = "mill", bend = -0.2,
		# Late afternoon: a lower, warmer sun, longer shadows, a golden haze.
		light = {sun_color = Color("FFC48A"), sun = 1.5, sun_dir = Vector3(-0.72, -0.55, -0.3),
			ambient_color = Color("B8B6E2"), bg = SKY_HORIZON, sky_top = SKY_TOP},
		vehicles = ["car", "van", "tractor", "truck"],
		left = {kind = "rock", bottom = 140.0}, right = {kind = "rock", bottom = 140.0},
		anchors = [[-50, 0, "bank"], [350, 0, "bank"], [0, 0, "bank"], [300, 0, "bank"], [0, 58, "face"], [300, 58, "face"]],
	},
	{
		name = "Wide river", more = true,
		entry = 175,
		idea = "Twice the brook. A shallow bridge sags here: it needs depth, an arch or cables.",
		bays = 8, rise = 0.0, water = 115.0, picture = true, pairs = true,
		# Its own valley (world/hills_farm.gd): a farm on a water meadow.
		look = "farm", bend = 0.15,
		# A spring morning: the sun lower, from the left, a fresh cool haze.
		light = {sun_color = Color("FFF0D4"), sun = 1.4, sun_dir = Vector3(0.62, -0.62, -0.48),
			ambient_color = Color("C2D6F2"), bg = SKY_HORIZON, sky_top = SKY_TOP},
		vehicles = ["car", "van", "tractor", "truck"],
		left = {kind = "rock", bottom = 150.0}, right = {kind = "rock", bottom = 150.0},
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [0, 60, "face"], [400, 60, "face"]],
	},
	{
		name = "Rock in the river",
		entry = 175,
		idea = "A rock mid-stream. Two short spans can beat one long one, if the bridge uses it.",
		bays = 8, rise = 0.0, water = 115.0, picture = true, pairs = true,
		vehicles = ["car", "van", "tractor", "truck"],
		left = {kind = "rock", bottom = 150.0}, right = {kind = "rock", bottom = 150.0},
		# A low rock just out of the water: bridges build a pillar up from it.
		piers = [{x = 200.0, top = 100.0, w = 60.0}],
		# Its own valley (world/hills_rock.gd): a Highland glen.
		look = "rock", bend = -0.25,
		# Cool and misty: a high soft sun, more light from the sky, closer haze.
		light = {sun_color = Color("F2F4FF"), sun = 1.2, sun_dir = Vector3(-0.35, -0.9, -0.3), ambient = 0.65,
			ambient_color = Color("C4CEDE"), bg = SKY_HORIZON, sky_top = SKY_TOP, fog_begin = 12.0, fog_end = 31.0},
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [0, 60, "face"], [400, 60, "face"], [200, 100, "pier"]],
	},
	{
		name = "Up the valley",
		entry = 280,
		idea = "The road climbs one bay. The low end carries more of the load, and arches lean.",
		bays = 6, rise = -50.0, water = 110.0, picture = true, pairs = true,
		vehicles = ["car", "van", "tractor", "truck"],
		left = {kind = "rock", bottom = 145.0}, right = {kind = "rock", bottom = 145.0},
		# Its own valley (world/hills_dales.gd): a Dales village in autumn.
		look = "dales", bend = 0.12,
		# Crisp autumn morning: a low warm sun from the left, a clear sky.
		light = {sun_color = Color("FFDDA8"), sun = 1.45, sun_dir = Vector3(0.5, -0.52, -0.69),
			ambient_color = Color("C8C6DA"), bg = SKY_HORIZON, sky_top = SKY_TOP},
		anchors = [[-50, 0, "bank"], [350, -50, "bank"], [0, 0, "bank"], [300, -50, "bank"], [0, 58, "face"], [300, 20, "face"]],
	},
	{
		name = "Barge channel", more = true,
		entry = 185,
		idea = "Barges pass underneath: nothing may hang below the middle of the span.",
		bays = 7, rise = 0.0, water = 105.0, picture = true, pairs = true,
		vehicles = ["car", "van", "tractor", "truck"],
		# Its own valley (world/hills_canal.gd): a canal town in summer.
		look = "canal", bend = -0.08,
		# Bright midsummer: a high warm sun from the left, a deep blue sky.
		light = {sun_color = Color("FFF2D8"), sun = 1.45, sun_dir = Vector3(0.32, -0.76, -0.56), ambient = 0.62,
			ambient_color = Color("D2D4EA"), bg = SKY_HORIZON, sky_top = SKY_TOP},
		left = {kind = "rock", bottom = 140.0}, right = {kind = "rock", bottom = 140.0},
		anchors = [[-50, 0, "bank"], [400, 0, "bank"], [0, 0, "bank"], [350, 0, "bank"], [0, 58, "face"], [350, 58, "face"]],
		keep_clear = [{rect = Rect2(75, 8, 200, 97), label = "Barges"}],
	},
	{
		name = "Under the power line", more = true,
		entry = 225,
		idea = "A power line runs low over the road: the bridge has to work from below.",
		bays = 6, rise = 0.0, water = 130.0, picture = true, pairs = true,
		vehicles = ["car", "van", "tractor", "truck"],
		# Its own valley (world/hills_power.gd): a hydro valley on a spring evening.
		look = "power", bend = 0.15,
		# A spring evening: a low rose-gold sun from the right, a lavender sky.
		light = {sun_color = Color("FFBE8E"), sun = 1.5, sun_dir = Vector3(-0.66, -0.48, -0.58), ambient = 0.6,
			ambient_color = Color("C9BEDF"), bg = SKY_HORIZON, sky_top = SKY_TOP},
		left = {kind = "rock", bottom = 165.0}, right = {kind = "rock", bottom = 165.0},
		anchors = [[-50, 0, "bank"], [350, 0, "bank"], [0, 0, "bank"], [300, 0, "bank"], [0, 55, "face"], [0, 105, "face"],
			[300, 55, "face"], [300, 105, "face"]],
		keep_clear = [{rect = Rect2(-70, -95, 440, 67), label = "Power line"}],
		power_line = -60.0,
	},
	{
		name = "Crag and meadow", more = true,
		entry = 165,
		idea = "The road leaves a tunnel in a crag and lands on soft meadow. Only the rock side can carry much.",
		bays = 6, rise = 0.0, water = 105.0, picture = true, pairs = true,
		vehicles = ["car", "van", "tractor", "truck"],
		# Its own valley (world/hills_crag.gd): a fell valley in June, the
		# tunnel in a grey crag on the left, a hay meadow on the right.
		look = "crag", bend = -0.15,
		# A fresh June morning: a high sun from the right (the crag's face in
		# light), the shared blue sky.
		light = {sun_color = Color("FFF1D6"), sun = 1.45, sun_dir = Vector3(-0.45, -0.64, -0.62), ambient = 0.6,
			ambient_color = Color("CFD8E8"), bg = SKY_HORIZON, sky_top = SKY_TOP},
		left = {kind = "rock", bottom = 140.0}, right = {kind = "earth", bottom = 140.0},
		crag = {face = -40.0, top = -150.0},
		anchors = [[-50, 0, "bank"], [0, 0, "bank"], [300, 0, "bank"], [0, 58, "face"], [-40, -70, "hook"], [-40, -120, "hook"]],
	},
	{
		name = "Soft banks", more = true,
		entry = 140,
		idea = "Earth banks crumble: only the road ends can be pinned, nothing below them.",
		bays = 6, rise = 0.0, water = 90.0, picture = true, pairs = true,
		vehicles = ["car", "van", "tractor", "truck"],
		# Its own valley (world/hills_soft.gd): a lowland river in October,
		# red earth banks slumping into it, orchards being picked, an oast house.
		look = "soft", bend = 0.12,
		# A golden October afternoon: a lower sun from the left, warm shade.
		light = {sun_color = Color("FFD49A"), sun = 1.4, sun_dir = Vector3(0.55, -0.52, -0.65), ambient = 0.62,
			ambient_color = Color("D6CCBC"), bg = SKY_HORIZON, sky_top = SKY_TOP},
		left = {kind = "earth", bottom = 120.0}, right = {kind = "earth", bottom = 120.0},
		anchors = [[0, 0, "bank"], [300, 0, "bank"]],
	},
	{
		name = "Gorge",
		entry = 235,
		idea = "A deep gorge: room for a tall arch, or long struts from far below. A full convoy crosses.",
		bays = 7, rise = 0.0, water = 260.0, picture = true, pairs = true,
		vehicles = ["car", "van", "tractor", "truck"],
		# Its own valley (world/hills_gorge.gd): a limestone gorge on a frosty
		# December morning, a waterfall, a ruined tower on the rim.
		look = "gorge", bend = -0.12,
		# A clear frosty morning: a low pale-gold sun from the right, cool
		# blue shade.
		light = {sun_color = Color("FFE2B8"), sun = 1.45, sun_dir = Vector3(-0.62, -0.45, -0.64), ambient = 0.62,
			ambient_color = Color("C4D2E6"), bg = SKY_HORIZON, sky_top = SKY_TOP},
		left = {kind = "rock", bottom = 290.0}, right = {kind = "rock", bottom = 290.0},
		anchors = [[-50, 0, "bank"], [400, 0, "bank"], [0, 0, "bank"], [350, 0, "bank"], [0, 60, "face"], [0, 140, "face"], [0, 220, "face"],
			[350, 60, "face"], [350, 140, "face"], [350, 220, "face"]],
	},
]


## World 2, Industrial: the places (approved 2026-12-15). Those marked `picture`
## are built (their 3D place, pool and levels); the others are only 2D
## schematics so far (style_test/scenario_card.gd).
## wall "brick": the rock banks are brick walls (the same to the simulation).
## dry: no water; `water` is then the floor, as low as a bridge may reach.
## crag_right: as crag, on the right bank ({face, top}); the crags here are mill
## buildings the road passes through, solid above its archways.
## towers: stone towers standing on the banks ({x, top}), drawn only; their
## tops are "hook" anchors. gantry: a crane rail over the road, at this height.
const INDUSTRIAL := [
	{
		name = "Mill race", more = true, world = "industrial",
		entry = 175,
		idea = "A short hop over the fast channel that turns the mill wheel. Brick walls to pin to on both sides.",
		bays = 5, rise = 0.0, water = 65.0, wall = "brick", picture = true, pairs = true,
		# Its own place (world/ind_race.gd): a mill yard, the race straight.
		look = "race", bend = 0.0,
		# A hazy grey-gold morning: a low sun through the smoke, on the mill's
		# river wall and its wheel.
		light = {sun_color = Color("FFE6C6"), sun = 1.35, sun_dir = Vector3(-0.6, -0.66, -0.5),
			ambient = 0.72, ambient_color = Color("CFCBD0"), bg = SMOKE_HORIZON, sky_top = SMOKE_TOP, fog_begin = 8.5, fog_end = 25.0},
		vehicles = ["steam_car", "steam_bus", "steam_wagon", "traction_engine"],
		left = {kind = "rock", bottom = 90.0}, right = {kind = "rock", bottom = 90.0},
		anchors = [[-50, 0, "bank"], [300, 0, "bank"], [0, 0, "bank"], [250, 0, "bank"], [0, 45, "face"], [250, 45, "face"]],
	},
	{
		name = "Canal wharf", more = true, world = "industrial",
		entry = 202,
		idea = "Narrowboats moor on the left, so nothing may hang there. All the help from below is on the right.",
		bays = 6, rise = 0.0, water = 100.0, wall = "brick", picture = true, pairs = true,
		# world/ind_wharf.gd: a canal company's wharf.
		look = "wharf", bend = 0.0,
		# Past noon: a warm sun from the left, over the moored boats.
		light = {sun_color = Color("FFF0D2"), sun = 1.4, sun_dir = Vector3(0.6, -0.72, -0.42),
			ambient = 0.72, ambient_color = Color("C8CCD6"), bg = SMOKE_HORIZON, sky_top = SMOKE_TOP, fog_begin = 9.0, fog_end = 26.0},
		vehicles = ["steam_car", "steam_bus", "steam_wagon", "traction_engine"],
		left = {kind = "rock", bottom = 130.0}, right = {kind = "rock", bottom = 130.0},
		anchors = [[-50, 0, "bank"], [350, 0, "bank"], [0, 0, "bank"], [300, 0, "bank"], [300, 45, "face"], [300, 85, "face"]],
		keep_clear = [{rect = Rect2(4, 10, 171, 90), label = "Narrowboats"}],
	},
	{
		name = "Old piers", world = "industrial",
		entry = 160,
		idea = "Two stumps left from a bridge that fell. Short spans at the ends, a wider one between.",
		bays = 8, rise = 0.0, water = 115.0, wall = "brick", picture = true, pairs = true,
		# world/ind_piers.gd: an ironworks on a tidal river.
		look = "piers", bend = 0.0,
		# Toward evening: a low orange sun from the right.
		light = {sun_color = Color("FFCE98"), sun = 1.45, sun_dir = Vector3(-0.72, -0.52, -0.42),
			ambient = 0.72, ambient_color = Color("BDB9CE"), bg = SMOKE_HORIZON, sky_top = SMOKE_TOP, fog_begin = 10.0, fog_end = 28.0},
		vehicles = ["steam_car", "steam_bus", "steam_wagon", "traction_engine"],
		left = {kind = "rock", bottom = 150.0}, right = {kind = "rock", bottom = 150.0},
		piers = [{x = 100.0, top = 100.0, w = 44.0}, {x = 300.0, top = 100.0, w = 44.0}],
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [0, 60, "face"], [400, 60, "face"],
			[100, 100, "pier"], [300, 100, "pier"]],
	},
	{
		name = "Full dock", more = true, world = "industrial",
		entry = 76,
		idea = "The water stands just under the road: no room for an arch or struts. The bridge has to work from above.",
		bays = 7, rise = 0.0, water = 24.0, wall = "brick", picture = true, pairs = true,
		# world/ind_dock.gd: ships in a tidal dock, filled to the brim.
		look = "dock", bend = 0.0,
		# A clear morning off the sea: a cool bright sun from the left.
		light = {sun_color = Color("FFF6E4"), sun = 1.4, sun_dir = Vector3(0.52, -0.74, -0.46),
			ambient = 0.72, ambient_color = Color("C2CEDC"), bg = SMOKE_HORIZON, sky_top = SMOKE_TOP, fog_begin = 10.0, fog_end = 28.0},
		vehicles = ["steam_car", "steam_bus", "steam_wagon", "traction_engine"],
		left = {kind = "rock", bottom = 90.0}, right = {kind = "rock", bottom = 90.0},
		anchors = [[-50, 0, "bank"], [400, 0, "bank"], [0, 0, "bank"], [350, 0, "bank"]],
	},
	{
		name = "Lock flight", more = true, world = "industrial",
		entry = 222,
		idea = "The road drops one bay beside the locks. Vehicles roll down onto the low end.",
		bays = 7, rise = 50.0, water = 140.0, wall = "brick", picture = true, pairs = true,
		# world/ind_locks.gd: locks climbing a hill among the potteries.
		look = "locks", bend = 0.0,
		# An early sun from the right, soft through the kilns' smoke.
		light = {sun_color = Color("FFE2B8"), sun = 1.4, sun_dir = Vector3(-0.58, -0.64, -0.5),
			ambient = 0.74, ambient_color = Color("C6C6D4"), bg = SMOKE_HORIZON, sky_top = SMOKE_TOP, fog_begin = 10.0, fog_end = 28.0},
		vehicles = ["steam_car", "steam_bus", "steam_wagon", "traction_engine"],
		left = {kind = "rock", bottom = 175.0}, right = {kind = "rock", bottom = 175.0},
		anchors = [[-50, 0, "bank"], [400, 50, "bank"], [0, 0, "bank"], [350, 50, "bank"], [0, 60, "face"], [350, 108, "face"]],
	},
	{
		name = "Between the mills", more = true, world = "industrial",
		# Inside the left mill: the vehicles come out of its archway.
		entry = 90,
		idea = "The road runs out of one mill and into another. Chains can hang from both walls; the old footings below take no pins.",
		bays = 7, rise = 0.0, water = 95.0, wall = "brick", picture = true, pairs = true,
		# world/ind_mills.gd: a lane of water between two cotton mills.
		look = "mills", bend = 0.0,
		# A pale noon through the smoke, falling into the lane from the front right.
		light = {sun_color = Color("F6ECDC"), sun = 1.35, sun_dir = Vector3(-0.46, -0.64, -0.62),
			ambient = 0.78, ambient_color = Color("C4C8D4"), bg = SMOKE_HORIZON, sky_top = SMOKE_TOP, fog_begin = 9.0, fog_end = 26.0},
		vehicles = ["steam_car", "steam_bus", "steam_wagon", "traction_engine"],
		left = {kind = "rock", bottom = 130.0}, right = {kind = "rock", bottom = 130.0},
		crag = {face = -40.0, top = -150.0}, crag_right = {face = 390.0, top = -150.0},
		anchors = [[0, 0, "bank"], [350, 0, "bank"], [-40, -70, "hook"], [-40, -120, "hook"],
			[390, -70, "hook"], [390, -120, "hook"]],
	},
	{
		name = "Under the gantry", more = true, world = "industrial",
		entry = 207,
		idea = "A crane runs low over the middle. Towers fit at the ends, but nothing tall in between.",
		bays = 7, rise = 0.0, water = 120.0, wall = "brick", picture = true, pairs = true,
		# world/ind_gantry.gd: a stone and timber yard under its travelling crane.
		look = "gantry", bend = 0.0,
		# A bright afternoon, the sun from the right.
		light = {sun_color = Color("FFEBC4"), sun = 1.45, sun_dir = Vector3(-0.5, -0.74, -0.45),
			ambient = 0.72, ambient_color = Color("C4CAD8"), bg = SMOKE_HORIZON, sky_top = SMOKE_TOP, fog_begin = 9.5, fog_end = 27.0},
		vehicles = ["steam_car", "steam_bus", "steam_wagon", "traction_engine"],
		left = {kind = "rock", bottom = 155.0}, right = {kind = "rock", bottom = 155.0},
		anchors = [[-50, 0, "bank"], [400, 0, "bank"], [0, 0, "bank"], [350, 0, "bank"], [0, 60, "face"], [350, 60, "face"]],
		keep_clear = [{rect = Rect2(90, -110, 170, 82), label = "Crane"}], gantry = -88.0,
	},
	{
		name = "Slag bank", world = "industrial",
		entry = 167,
		idea = "Firm brick on the left, loose slag on the right. One stump stands nearer the weak side.",
		bays = 8, rise = 0.0, water = 110.0, wall = "brick", picture = true, pairs = true,
		# world/ind_slag.gd: copper works and their tips.
		look = "slag", bend = 0.0,
		# Dusk: a red sun low on the left, the hot slag glowing.
		light = {sun_color = Color("FFB98A"), sun = 1.4, sun_dir = Vector3(0.7, -0.5, -0.5),
			ambient = 0.9, ambient_color = Color("B4AECA"), bg = SMOKE_HORIZON, sky_top = SMOKE_TOP, fog_begin = 10.0, fog_end = 28.0},
		vehicles = ["steam_car", "steam_bus", "steam_wagon", "traction_engine"],
		left = {kind = "rock", bottom = 145.0}, right = {kind = "earth", bottom = 145.0},
		piers = [{x = 250.0, top = 95.0, w = 44.0}],
		anchors = [[-50, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [0, 60, "face"], [250, 95, "pier"]],
	},
	{
		name = "Railway cutting", more = true, world = "industrial",
		entry = 192,
		idea = "Trains run underneath between loose slopes. Nothing to pin to below: towers and chains, or a truss above the road.",
		bays = 7, rise = 0.0, water = 110.0, dry = true, wall = "brick", picture = true, pairs = true,
		# world/ind_cutting.gd: a main line in a cutting, a station behind.
		look = "cutting", bend = 0.0,
		# A fresh morning after rain, the sun from the right.
		light = {sun_color = Color("FFF2D8"), sun = 1.42, sun_dir = Vector3(-0.5, -0.74, -0.45),
			ambient = 0.72, ambient_color = Color("C8CEDA"), bg = SMOKE_HORIZON, sky_top = SMOKE_TOP, fog_begin = 10.0, fog_end = 28.0},
		vehicles = ["steam_car", "steam_bus", "steam_wagon", "traction_engine"],
		# The floor is the bottom: what falls lies on the ballast.
		left = {kind = "earth", bottom = 110.0}, right = {kind = "earth", bottom = 110.0},
		anchors = [[-50, 0, "bank"], [400, 0, "bank"], [0, 0, "bank"], [350, 0, "bank"]],
		keep_clear = [{rect = Rect2(55, 12, 240, 98), label = "Trains"}],
	},
	{
		name = "Chain gorge", more = true, world = "industrial",
		entry = 187,
		idea = "The longest gap so far, and deep. Two stone towers stand ready for chains; the walls can take an arch.",
		bays = 9, rise = 0.0, water = 230.0, wall = "brick", picture = true, pairs = true,
		# world/ind_chains.gd: a slate gorge, the first great chain bridge's towers.
		look = "chains", bend = 0.0,
		# A clear evening, a warm sun from the right on the rock.
		light = {sun_color = Color("FFE0B0"), sun = 1.45, sun_dir = Vector3(-0.56, -0.64, -0.52),
			ambient = 0.72, ambient_color = Color("BEC6DA"), bg = SMOKE_HORIZON, sky_top = SMOKE_TOP, fog_begin = 11.0, fog_end = 30.0},
		vehicles = ["steam_car", "steam_bus", "steam_wagon", "traction_engine"],
		left = {kind = "rock", bottom = 265.0}, right = {kind = "rock", bottom = 265.0},
		towers = [{x = 0.0, top = -90.0}, {x = 450.0, top = -90.0}],
		anchors = [[-50, 0, "bank"], [500, 0, "bank"], [0, 0, "bank"], [450, 0, "bank"], [0, -90, "hook"], [450, -90, "hook"],
			[0, 60, "face"], [0, 140, "face"], [450, 60, "face"], [450, 140, "face"]],
	},
]


## World 3, Toy room: the places, 2D schematics only so far (2026-12-15). Drawn
## by style_test/scenario_card.gd; a sheet of them all: tools/schematics.gd.
## `look` of a bank or pier is what it is in the room: books, blocks, shelf, box
## (firm: pieces pin to it, kind "rock") or cushion (soft, kind "earth").
## All dry: `water` is the floor. floor: "wood", or "rug" for the blue one.
## deck: what runs across, "road" or "rail". Rails take a train, an engine with
## more wagons each test, and are always level.
## deck2: a second deck {y, deck} below the first, its ends on the banks. A test
## may use one deck or both at once.
## ceiling: something solid over the whole place, its underside at this height.
## clear_floor: no piece, and no unbroken part of the bridge as it sags, may come
## closer to the floor than this, except at its anchors (asked 2026-12-15: bridge
## elements must not touch the ground). It also makes the floor solid to the
## simulation: what falls lies on it (sim/design_builder.gd).
## post: a wooden post beside the left road end, hooks up it ({x, top}).
## tests: the idea of an easy level's three tests, for the sheet; the weights
## come with the simulation. "top"/"low" say the deck, "&" both at once.
const TOYS := [
	{
		name = "Rug river", more = true, world = "toy", deck = "road", floor = "rug", entry = 175, pairs = true,
		picture = true, look = "rug", bend = 0.0,
		vehicles = ["toy_car", "toy_van", "toy_loader", "toy_truck"],
		# Morning: the sun in through a window behind the camera, on the right. The
		# far side of the room pales a little, so the bridge stands out from it.
		light = {sun_color = Color("FFEFD2"), sun = 1.12, sun_dir = Vector3(-0.5, -0.8, -0.42),
			ambient = 0.62, ambient_color = Color("D2D6E8"), bg = Color("DCE4E0"), sky_top = Color("DCE4E0"),
			fog_begin = 8.0, fog_end = 34.0},
		idea = "Books on both sides of the blue rug. Short and firm: a gentle start with the new materials.",
		bays = 5, rise = 0.0, water = 70.0, dry = true, clear_floor = 8.0,
		left = {kind = "rock", bottom = 70.0, look = "books"}, right = {kind = "rock", bottom = 70.0, look = "books"},
		anchors = [[-50, 0, "bank"], [300, 0, "bank"], [0, 0, "bank"], [250, 0, "bank"], [0, 45, "face"], [250, 45, "face"]],
		tests = ["toy_car", "toy_van", "toy_truck"],
	},
	{
		name = "Cushion landing", world = "toy", deck = "road", floor = "wood", entry = 202, pairs = true,
		picture = true, look = "landing", bend = 0.0,
		vehicles = ["toy_car", "toy_van", "toy_loader", "toy_truck"],
		# Late afternoon: a low, warm sun from the left.
		light = {sun_color = Color("FFEACB"), sun = 1.08, sun_dir = Vector3(0.55, -0.72, -0.4),
			ambient = 0.62, ambient_color = Color("CFD2EA"), bg = Color("E6DFD8"), sky_top = Color("E6DFD8"),
			fog_begin = 8.5, fog_end = 36.0},
		idea = "Firm books on the left, a soft cushion on the right. All the help comes from one side.",
		bays = 6, rise = 0.0, water = 105.0, dry = true, clear_floor = 8.0,
		left = {kind = "rock", bottom = 105.0, look = "books"}, right = {kind = "earth", bottom = 105.0, look = "cushion"},
		anchors = [[-50, 0, "bank"], [0, 0, "bank"], [300, 0, "bank"], [0, 45, "face"], [0, 85, "face"]],
		tests = ["toy_car", "toy_van", "toy_car+toy_car"],
	},
	{
		name = "Block viaduct", world = "toy", deck = "rail", floor = "wood", entry = 190, pairs = true,
		picture = true, look = "viaduct", bend = 0.0,
		vehicles = ["toy_engine", "toy_coach", "toy_wagon"],
		# Midday: a high, clear light.
		light = {sun_color = Color("FFF4E2"), sun = 0.9, sun_dir = Vector3(-0.4, -0.85, -0.42),
			ambient = 0.58, ambient_color = Color("CDD6EC"), bg = Color("D3DEE2"), sky_top = Color("D3DEE2"),
			fog_begin = 11.0, fog_end = 44.0},
		idea = "Two low block footings, close together, to build pillars on. The end spans are the long ones.",
		bays = 8, rise = 0.0, water = 120.0, dry = true, clear_floor = 8.0,
		left = {kind = "rock", bottom = 120.0, look = "blocks"}, right = {kind = "rock", bottom = 120.0, look = "blocks"},
		# One row of blocks each: bridges build their pillars up from them.
		piers = [{x = 150.0, top = 98.0, w = 44.0, look = "blocks"}, {x = 250.0, top = 98.0, w = 44.0, look = "blocks"}],
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [150, 98, "pier"], [250, 98, "pier"]],
		tests = ["train0", "train2", "train3"],
	},
	{
		name = "Book stairs", more = true, world = "toy", deck = "road", floor = "wood", entry = 265, pairs = true,
		picture = true, look = "stairs", bend = 0.0,
		vehicles = ["toy_car", "toy_van", "toy_loader", "toy_truck"],
		# Evening: a low golden sun from the right, long soft shadows.
		light = {sun_color = Color("FFEBD0"), sun = 0.98, sun_dir = Vector3(-0.6, -0.68, -0.42),
			ambient = 0.58, ambient_color = Color("C6CEEC"), bg = Color("D9D8DA"), sky_top = Color("D9D8DA"),
			fog_begin = 16.0, fog_end = 60.0},
		idea = "The road climbs one bay, from a low pile of books to a tall one.",
		bays = 7, rise = -50.0, water = 115.0, dry = true, clear_floor = 8.0,
		left = {kind = "rock", bottom = 115.0, look = "books"}, right = {kind = "rock", bottom = 115.0, look = "books"},
		anchors = [[-50, 0, "bank"], [400, -50, "bank"], [0, 0, "bank"], [350, -50, "bank"], [0, 60, "face"], [350, 10, "face"], [350, 70, "face"]],
		tests = ["toy_car", "toy_van", "toy_truck"],
	},
	{
		name = "Two shelves", world = "toy", deck = "road", floor = "wood",
		idea = "The first double decker, between two bookcases: cars on top, the train on the shelf below. The space between the decks can be the truss.",
		bays = 6, rise = 0.0, water = 185.0, dry = true, clear_floor = 8.0, deck2 = {y = 60.0, deck = "rail"},
		left = {kind = "rock", bottom = 185.0, look = "shelf"}, right = {kind = "rock", bottom = 185.0, look = "shelf"},
		anchors = [[-50, 0, "bank"], [350, 0, "bank"], [0, 0, "bank"], [300, 0, "bank"], [0, 60, "bank"], [300, 60, "bank"],
			[0, 120, "face"], [300, 120, "face"]],
		pairs = true, entry = 158, frame_bottom = 132.0, picture = true, look = "shelves", bend = 0.0,
		# Midday, clear and cool: bright on the lower shelf too.
		light = {sun_color = Color("FFF6E6"), sun = 0.95, sun_dir = Vector3(0.42, -0.62, -0.66),
			ambient = 0.6, ambient_color = Color("D3DDF0"), bg = Color("DCE4E6"), sky_top = Color("DCE4E6"),
			fog_begin = 16.0, fog_end = 60.0},
		vehicles = ["toy_car", "toy_van", "toy_loader", "toy_truck", "toy_engine", "toy_coach", "toy_wagon"],
		tests = ["top toy_car", "low train1", "top toy_van & low train1"],
	},
	{
		name = "Under the bed", world = "toy", deck = "rail", floor = "wood",
		idea = "The bed is low over the whole track: no towers, no tall arch. The bridge has to work from below.",
		pairs = true, entry = 115, picture = true, look = "bed", bend = 0.0,
		vehicles = ["toy_engine", "toy_coach", "toy_wagon"],
		# Morning light coming in low under the bed from the near side.
		light = {sun_color = Color("FFF0D8"), sun = 1.02, sun_dir = Vector3(-0.36, -0.5, -0.78),
			ambient = 0.66, ambient_color = Color("D0D4EA"), bg = Color("D9DCE6"), sky_top = Color("D9DCE6"),
			fog_begin = 13.0, fog_end = 52.0},
		bays = 7, rise = 0.0, water = 110.0, dry = true, clear_floor = 8.0, ceiling = -44.0,
		left = {kind = "rock", bottom = 110.0, look = "box"}, right = {kind = "rock", bottom = 110.0, look = "box"},
		anchors = [[0, 0, "bank"], [350, 0, "bank"], [0, 40, "face"], [350, 40, "face"], [0, 80, "face"], [350, 80, "face"]],
		keep_clear = [{rect = Rect2(-70, -400, 490, 372), label = ""}],
		tests = ["train0", "train1", "train3"],
	},
	{
		name = "Sleeping cat", world = "toy", deck = "road", floor = "rug",
		idea = "The cat sleeps under the middle: nothing may hang over it. Struts fit at the ends only.",
		pairs = true, entry = 158, picture = true, look = "cat", bend = 0.0,
		vehicles = ["toy_car", "toy_van", "toy_loader", "toy_truck"],
		# A slow, warm afternoon.
		light = {sun_color = Color("FFE9C8"), sun = 1.05, sun_dir = Vector3(-0.5, -0.74, -0.46),
			ambient = 0.62, ambient_color = Color("D2D2E8"), bg = Color("E7E0D4"), sky_top = Color("E7E0D4"),
			fog_begin = 12.0, fog_end = 46.0},
		bays = 8, rise = 0.0, water = 110.0, dry = true, clear_floor = 8.0, cat = [200.0, 96.0],
		left = {kind = "rock", bottom = 110.0, look = "books"}, right = {kind = "rock", bottom = 110.0, look = "box"},
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [0, 60, "face"], [400, 60, "face"]],
		keep_clear = [{rect = Rect2(102, 12, 196, 98), label = "Cat"}],
		tests = ["toy_car", "toy_van", "toy_van+toy_van"],
	},
	{
		# Two bays up, not one: on a gentler ramp a car drives over the fallen
		# road, which lies on the floor right under it, and still gets across
		# (28 of 160 sample bridges). Leave out designs that do it here too.
		name = "Up from the floor", world = "toy", deck = "road", floor = "wood",
		idea = "A ramp from the floor to the top of the toy box, the steepest road. No room below at the start, more and more towards the top.",
		pairs = true, entry = 184, picture = true, look = "ramp", bend = 0.0,
		vehicles = ["toy_car", "toy_van", "toy_loader", "toy_truck"],
		# Mid morning, clear.
		light = {sun_color = Color("FFF3DE"), sun = 1.0, sun_dir = Vector3(-0.52, -0.76, -0.4),
			ambient = 0.62, ambient_color = Color("CDD6EC"), bg = Color("DBE4E0"), sky_top = Color("DBE4E0"),
			fog_begin = 14.0, fog_end = 54.0},
		bays = 7, rise = -100.0, water = 8.0, dry = true, clear_floor = 8.0,
		left = {kind = "rock", bottom = 8.0, look = "mat"}, right = {kind = "rock", bottom = 8.0, look = "box"},
		piers = [{x = 250.0, top = -14.0, w = 44.0, look = "blocks"}],
		anchors = [[-50, 0, "bank"], [400, -100, "bank"], [0, 0, "bank"], [350, -100, "bank"], [350, -55, "face"], [350, -15, "face"],
			[250, -14, "pier"]],
		tests = ["toy_car", "toy_van", "toy_van+toy_van"],
	},
	{
		name = "Bunk bed", world = "toy", deck = "rail", floor = "wood",
		idea = "The bed's post stands beside the track on the left, with hooks for yarn. On the right only a soft pillow pile.",
		pairs = true, entry = 275, picture = true, look = "bunk", bend = 0.0,
		vehicles = ["toy_engine", "toy_coach", "toy_wagon"],
		# Early evening, soft and a little rosy; never dark.
		light = {sun_color = Color("FFE6CC"), sun = 1.0, sun_dir = Vector3(-0.46, -0.66, -0.58),
			ambient = 0.64, ambient_color = Color("CFCFEC"), bg = Color("DCDCEA"), sky_top = Color("DCDCEA"),
			fog_begin = 14.0, fog_end = 54.0},
		bays = 7, rise = 0.0, water = 140.0, dry = true, clear_floor = 8.0, post = {x = 0.0, top = -135.0},
		left = {kind = "rock", bottom = 140.0, look = "bunk"}, right = {kind = "earth", bottom = 140.0, look = "cushion"},
		anchors = [[0, 0, "bank"], [350, 0, "bank"], [0, -60, "hook"], [0, -120, "hook"], [0, 60, "face"]],
		tests = ["train0", "train2", "train3"],
	},
	{
		name = "Grand junction", world = "toy", deck = "rail", floor = "wood",
		idea = "The last and biggest: a double decker the other way up, trains on top and cars below, with one block footing in the middle.",
		pairs = true, entry = 175, frame_bottom = 176.0, picture = true, look = "junction", bend = 0.0,
		# Midday, bright: the last place.
		light = {sun_color = Color("FFF4E0"), sun = 1.0, sun_dir = Vector3(-0.44, -0.7, -0.54),
			ambient = 0.62, ambient_color = Color("D0DAF0"), bg = Color("DAE4EA"), sky_top = Color("DAE4EA"),
			fog_begin = 16.0, fog_end = 60.0},
		vehicles = ["toy_car", "toy_van", "toy_loader", "toy_truck", "toy_engine", "toy_coach", "toy_wagon"],
		bays = 8, rise = 0.0, water = 190.0, dry = true, clear_floor = 8.0, deck2 = {y = 60.0, deck = "road"},
		left = {kind = "rock", bottom = 190.0, look = "blocks"}, right = {kind = "rock", bottom = 190.0, look = "shelf"},
		piers = [{x = 200.0, top = 168.0, w = 66.0, look = "blocks"}],
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [0, 60, "bank"], [400, 60, "bank"],
			[0, 120, "face"], [400, 120, "face"], [200, 168, "pier"]],
		tests = ["low toy_truck", "top train2", "top train2 & low toy_truck"],
	},
]


## World 4, Mountain jungle: 2D schematics only so far (2026-12-16, not yet
## approved, not yet tried in the simulation). Drawn by
## style_test/scenario_card.gd; a sheet of them all: tools/schematics.gd -- world=jungle.
## trees: a great tree on a bank ({x, top, side}), ropes tie to the hooks on it.
## ledges: a step of the bank, firm ground part way down ({x0, x1, top, look}:
## "paddy" a rice terrace, "ruin" old masonry); its lip is a "face" anchor.
## falls: a waterfall through the gap ({x0, x1}). leaning: a tree that leans out
## over the road ({x0, x1, y}: its bough's underside).
## ruins: a standing temple tower beside a road end ({x, top}), tops are hooks.
const JUNGLE := [
	{
		name = "Jungle stream", more = true, world = "jungle", deck = "road", entry = 175, pairs = true,
		picture = true, look = "stream", bend = 0.12,
		vehicles = ["tuktuk", "jeep", "jungle_bus", "log_truck"],
		# Late morning under the canopy: a high sun through the gap over the
		# stream, green shade, mist between the trees.
		light = {sun_color = Color("FFF0C8"), sun = 1.0, sun_dir = Vector3(-0.42, -0.8, -0.44),
			ambient = 0.5, ambient_color = Color("A3C9BC"), bg = Color("9CC4A6"), sky_top = Color("7FB093"),
			fog_begin = 5.6, fog_end = 17.0},
		idea = "Mossy rock on both sides of a quick stream. Short and firm: a gentle start with bamboo, logs, rope and dry stone.",
		bays = 5, rise = 0.0, water = 70.0,
		left = {kind = "rock", bottom = 95.0}, right = {kind = "rock", bottom = 95.0},
		anchors = [[-50, 0, "bank"], [300, 0, "bank"], [0, 0, "bank"], [250, 0, "bank"], [0, 45, "face"], [250, 45, "face"]],
		tests = ["tuktuk", "jeep", "log_truck"],
	},
	{
		name = "Great fig tree", more = true, world = "jungle", deck = "road", entry = 230, pairs = true,
		picture = true, look = "fig", bend = 0.0,
		vehicles = ["tuktuk", "jeep", "jungle_bus", "log_truck"],
		# Late afternoon by a slow river: a low, golden sun from the left front.
		light = {sun_color = Color("FFE9C6"), sun = 1.04, sun_dir = Vector3(-0.56, -0.62, -0.55),
			ambient = 0.6, ambient_color = Color("BCCBC0"), bg = Color("D3D9B4"), sky_top = Color("B4CDAE"),
			fog_begin = 12.5, fog_end = 36.0},
		idea = "The left bank is soft mud, but a great fig stands on it: ropes can tie to its trunk. The right bank is rock and takes struts.",
		bays = 6, rise = 0.0, water = 100.0,
		left = {kind = "earth", bottom = 125.0}, right = {kind = "rock", bottom = 125.0},
		trees = [{x = 0.0, top = -135.0, side = -1}],
		anchors = [[0, 0, "bank"], [350, 0, "bank"], [300, 0, "bank"], [0, -55, "hook"], [0, -110, "hook"], [300, 45, "face"], [300, 82, "face"]],
		tests = ["tuktuk", "jungle_bus", "tuktuk+tuktuk"],
	},
	{
		name = "Three boulders", world = "jungle", deck = "road", entry = 142, pairs = true,
		picture = true, look = "boulders", bend = 0.0,
		vehicles = ["tuktuk", "jeep", "jungle_bus", "log_truck"],
		# Noon among limestone towers: a clear, bright light, blue in the distance.
		light = {sun_color = Color("FFF6E0"), sun = 1.1, sun_dir = Vector3(-0.38, -0.78, -0.5),
			ambient = 0.54, ambient_color = Color("B4CCD2"), bg = Color("BFDDDC"), sky_top = Color("9FCBD2"),
			fog_begin = 13.5, fog_end = 46.0},
		idea = "Three low boulders at uneven distances. Four spans, and the second is the long one: a bridge even all along is weakest there.",
		bays = 9, rise = 0.0, water = 112.0,
		left = {kind = "rock", bottom = 145.0}, right = {kind = "rock", bottom = 145.0},
		piers = [{x = 100.0, top = 98.0, w = 46.0, boulder = true}, {x = 250.0, top = 98.0, w = 46.0, boulder = true},
			{x = 350.0, top = 98.0, w = 46.0, boulder = true}],
		anchors = [[-50, 0, "bank"], [500, 0, "bank"], [0, 0, "bank"], [450, 0, "bank"], [100, 98, "pier"], [250, 98, "pier"], [350, 98, "pier"]],
		tests = ["jeep", "jungle_bus", "log_truck"],
	},
	{
		name = "Rice terraces", more = true, world = "jungle", deck = "road", entry = 288, pairs = true,
		picture = true, look = "paddies", bend = 0.0,
		vehicles = ["tuktuk", "jeep", "jungle_bus", "log_truck"],
		# Early morning in the hills: a soft, warm sun, mist low in the valley.
		light = {sun_color = Color("FFEBC4"), sun = 1.08, sun_dir = Vector3(0.3, -0.68, -0.67),
			ambient = 0.78, ambient_color = Color("BFCBD6"), bg = Color("DDE3D6"), sky_top = Color("BCD3DC"),
			fog_begin = 13.0, fog_end = 42.0},
		idea = "The road climbs one bay to a hillside cut in steps. Struts can stand on the terraces' stone walls, all of them on the right.",
		bays = 7, rise = -50.0, water = 125.0,
		left = {kind = "rock", bottom = 150.0}, right = {kind = "rock", bottom = 150.0},
		ledges = [{x0 = 300.0, x1 = 350.0, top = 25.0, look = "paddy"}, {x0 = 250.0, x1 = 300.0, top = 80.0, look = "paddy"}],
		anchors = [[-50, 0, "bank"], [400, -50, "bank"], [0, 0, "bank"], [350, -50, "bank"], [0, 60, "face"], [300, 25, "face"], [250, 80, "face"]],
		tests = ["tuktuk", "jungle_bus", "jeep+jeep"],
	},
	{
		name = "Waterfall", more = true, world = "jungle", deck = "road", entry = 214, pairs = true,
		picture = true, look = "falls", bend = 0.0,
		vehicles = ["tuktuk", "jeep", "jungle_bus", "log_truck"],
		# Mid morning after rain: a clear sun from the left, spray hanging in the
		# air under the cliff.
		light = {sun_color = Color("FFF3D6"), sun = 1.06, sun_dir = Vector3(-0.5, -0.72, -0.48),
			ambient = 0.6, ambient_color = Color("B2D0CC"), bg = Color("CFE6DC"), sky_top = Color("A9D0CC"),
			fog_begin = 13.0, fog_end = 42.0},
		idea = "A waterfall pours down right of the middle: nothing may hang in it. Struts reach far from the left, hardly at all from the right.",
		bays = 8, rise = 0.0, water = 140.0,
		left = {kind = "rock", bottom = 170.0}, right = {kind = "rock", bottom = 170.0},
		falls = {x0 = 225.0, x1 = 325.0},
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [0, 60, "face"], [0, 115, "face"], [400, 60, "face"]],
		keep_clear = [{rect = Rect2(217, 12, 116, 128), label = "Waterfall"}],
		tests = ["tuktuk", "jeep", "log_truck"],
	},
	{
		name = "Down to the river", world = "jungle", deck = "road",
		more = true, entry = 234, pairs = true, picture = true, look = "river_landing", bend = 0.0,
		# Morning by the great brown river: a clear, warm sun on the rock.
		light = {sun_color = Color("FFF0CE"), sun = 1.06, sun_dir = Vector3(-0.46, -0.68, -0.58),
			ambient = 0.62, ambient_color = Color("C2CFC8"), bg = Color("DCE6D2"), sky_top = Color("B9D4D2"),
			fog_begin = 13.0, fog_end = 44.0},
		vehicles = ["tuktuk", "jeep", "jungle_bus", "log_truck"],
		idea = "The steepest way down: two bays, from a high rock to a muddy shore. Vehicles arrive fast at the low end, which has nothing firm below.",
		bays = 7, rise = 100.0, water = 150.0,
		left = {kind = "rock", bottom = 175.0}, right = {kind = "earth", bottom = 175.0},
		anchors = [[-50, 0, "bank"], [0, 0, "bank"], [350, 100, "bank"], [0, 60, "face"], [0, 120, "face"]],
		tests = ["tuktuk", "jeep", "jungle_bus"],
	},
	{
		name = "Leaning giant", world = "jungle", deck = "road",
		more = true, entry = 197, pairs = true, picture = true, look = "leaning", bend = 0.0,
		# Late morning under the old forest: green shade, sun through the leaves.
		light = {sun_color = Color("FFF2CC"), sun = 1.04, sun_dir = Vector3(-0.4, -0.78, -0.48),
			ambient = 0.56, ambient_color = Color("A9CDB8"), bg = Color("B4D2AC"), sky_top = Color("97C2A4"),
			fog_begin = 11.0, fog_end = 38.0},
		vehicles = ["tuktuk", "jeep", "jungle_bus", "log_truck"],
		idea = "A huge old tree leans low over the first half of the road. Towers and arches above only fit on the right.",
		bays = 7, rise = 0.0, water = 115.0,
		left = {kind = "rock", bottom = 145.0}, right = {kind = "rock", bottom = 145.0},
		leaning = {x0 = -60.0, x1 = 178.0, y = -46.0},
		anchors = [[0, 0, "bank"], [400, 0, "bank"], [350, 0, "bank"], [0, 60, "face"], [350, 60, "face"]],
		keep_clear = [{rect = Rect2(-70, -118, 260, 80), label = ""}],
		tests = ["tuktuk", "jungle_bus", "log_truck"],
	},
	{
		name = "Temple steps", world = "jungle", deck = "road",
		more = true, entry = 187, pairs = true, picture = true, look = "temple", bend = 0.0,
		# Early afternoon on pale stone: a high golden sun.
		light = {sun_color = Color("FFF0D2"), sun = 1.0, sun_dir = Vector3(-0.46, -0.72, -0.52),
			ambient = 0.54, ambient_color = Color("BCCDC4"), bg = Color("CADCC6"), sky_top = Color("A9CCBC"),
			fog_begin = 13.0, fog_end = 44.0},
		vehicles = ["tuktuk", "jeep", "jungle_bus", "log_truck"],
		idea = "Ruined stairs stand out from both banks, so struts start a bay nearer to the middle. Good for a short arch between two struts.",
		bays = 8, rise = 0.0, water = 125.0,
		left = {kind = "rock", bottom = 155.0, masonry = true}, right = {kind = "rock", bottom = 155.0, masonry = true},
		ledges = [{x0 = 0.0, x1 = 50.0, top = 75.0, look = "ruin"}, {x0 = 350.0, x1 = 400.0, top = 75.0, look = "ruin"}],
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [50, 75, "face"], [350, 75, "face"]],
		tests = ["jeep", "jungle_bus", "log_truck"],
	},
	{
		name = "Tunnel railway", world = "jungle", deck = "road",
		entry = 187, pairs = true, frame_bottom = 140.0, picture = true, look = "railway", bend = 0.0,
		# A bright morning after rain in the hills.
		light = {sun_color = Color("FFF4DA"), sun = 1.06, sun_dir = Vector3(-0.36, -0.7, -0.6),
			ambient = 0.62, ambient_color = Color("BBD0D2"), bg = Color("CFE2DE"), sky_top = Color("A8CCD6"),
			fog_begin = 13.0, fog_end = 42.0},
		vehicles = ["tuktuk", "jeep", "jungle_bus", "log_truck", "jungle_engine", "jungle_coach", "jungle_wagon"],
		idea = "A double decker: the road on top, and below it a little mountain train that comes out of a tunnel and into another. Ropes can tie to the tree on the right.",
		bays = 8, rise = 0.0, water = 165.0, deck2 = {y = 60.0, deck = "rail"},
		left = {kind = "rock", bottom = 190.0}, right = {kind = "rock", bottom = 190.0},
		trees = [{x = 400.0, top = -105.0, side = 1}],
		anchors = [[-50, 0, "bank"], [450, 0, "bank"], [0, 0, "bank"], [400, 0, "bank"], [0, 60, "bank"], [400, 60, "bank"],
			[400, -85, "hook"], [0, 125, "face"], [400, 125, "face"]],
		tests = ["top tuktuk", "low jtrain1", "top log_truck & low jtrain2"],
	},
	{
		name = "Lost city gorge", world = "jungle", deck = "road",
		more = true, entry = 198, pairs = true, frame_bottom = 165.0, picture = true, look = "lost_city", bend = 0.0,
		# Sunrise over the lost city: low gold light, mist filling the gorge.
		light = {sun_color = Color("FFE2B4"), sun = 1.1, sun_dir = Vector3(-0.52, -0.56, -0.64),
			ambient = 0.66, ambient_color = Color("C6C8D0"), bg = Color("EBDDBE"), sky_top = Color("C9CFC8"),
			fog_begin = 15.0, fog_end = 46.0},
		vehicles = ["tuktuk", "jeep", "jungle_bus", "log_truck"],
		idea = "The last and longest, over a deep misty gorge. A temple tower on the left, a great tree on the right, rock walls far down: every way of building fits.",
		bays = 10, rise = 0.0, water = 235.0,
		left = {kind = "rock", bottom = 265.0}, right = {kind = "rock", bottom = 265.0},
		ruins = [{x = 0.0, top = -110.0}], trees = [{x = 500.0, top = -130.0, side = 1}],
		anchors = [[-50, 0, "bank"], [550, 0, "bank"], [0, 0, "bank"], [500, 0, "bank"], [0, -100, "hook"], [500, -100, "hook"],
			[0, 70, "face"], [0, 150, "face"], [500, 70, "face"], [500, 150, "face"]],
		tests = ["jeep", "jungle_bus", "log_truck+tuktuk"],
	},
]


## --- By world -------------------------------------------------------------
## A world's places that can be played, in order (world: a key of
## game/worlds.gd; a world with nothing built has none).
static func of(world: String) -> Array:
	match world:
		"hills": return HILLS
		"industrial": return INDUSTRIAL.filter(func(s): return s.get("picture", false))
		"toy": return TOYS.filter(func(s): return s.get("picture", false))
		"jungle": return JUNGLE.filter(func(s): return s.get("picture", false))
	return []


## Every place that can be played, in every world.
static func all() -> Array:
	return of("hills") + of("industrial") + of("toy") + of("jungle")


## A place by the number the tools take: 0 on for Green hills, 100 on for
## Industrial, 200 on for the Toy room, 300 on for the Mountain jungle.
static func by_index(i: int) -> Dictionary:
	if i >= 300:
		return JUNGLE[i - 300]
	if i >= 200:
		return TOYS[i - 200]
	return INDUSTRIAL[i - 100] if i >= 100 else HILLS[i]


## Worlds whose bridges have the simulation's stiff joints (bridge_sim.gd BEND,
## 2026-12-17). A world joins when all its places are labelled again with them.
const STIFF_WORLDS := ["hills", "industrial", "toy", "jungle"]


static func stiff(sc: Dictionary) -> bool:
	return sc.get("world", "hills") in STIFF_WORLDS


static func slug(sc: Dictionary) -> String:
	return String(sc.name).to_lower().replace(" ", "_")


## Its designs: every candidate with its labels, and the pool the game ships.
static func designs_path(sc: Dictionary) -> String:
	return "res://designs/%s/%s.json" % [sc.get("world", "hills"), slug(sc)]


static func pool_path(sc: Dictionary) -> String:
	return "res://designs/%s/%s_pool.json" % [sc.get("world", "hills"), slug(sc)]


static func load_pool(sc: Dictionary) -> Dictionary:
	var pool: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pool_path(sc)))
	# The draw is set per world (RoundDraw.READS_RIGHT).
	pool.world = sc.get("world", "hills")
	return pool


## A convoy entry (see world/loads.gd) as players read it: "truck stop" is "Truck (stops halfway)".
static func vehicle_text(entry: String) -> String:
	var decks := []
	for l in Sim.lanes(entry):
		decks.append(" + ".join(l.keys.map(func(k): return k.capitalize())) + (" below" if l.low else ""))
	var text := ", ".join(decks)
	if entry.ends_with(" stop"):
		text += " (stops halfway)"
	return text


static func convoy_text(convoy: Array) -> String:
	return ", ".join(convoy.map(func(v): return vehicle_text(v)))
