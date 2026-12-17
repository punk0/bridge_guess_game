extends RefCounted
## Test loads: three vehicles crossing one after another, heavier each time.
## Stars are how many get across. A level draws one load at random each time
## it is played, then four designs that get 0, 1, 2 and 3 stars under it.
##
## A step is a vehicle key (sim/bridge_sim.gd VEHICLES), optionally followed by
## " stop": that vehicle stops halfway across for 2 s. Keys joined by "+" are a
## pair crossing together ("car+car": 26).
## tier: the first level tier (1 easy, 2, 3 hard) that may draw the load.
## Weights: car 13, pickup 15, van 19, tractor 22, truck 28, tanker 30, bus 32;
## steam_car 13, steam_bus 19, steam_wagon 22, traction_engine 28;
## toy_car 13, toy_van 19, toy_loader 22, toy_truck 28; toy_engine 18, toy_coach 10,
## toy_wagon 15 (a train is one group: "toy_engine+toy_wagon+toy_wagon", 48);
## tuktuk 13, jeep 19, jungle_bus 22, log_truck 28; jungle_engine 18,
## jungle_coach 10, jungle_wagon 15.

const Scenarios := preload("res://world/scenarios.gd")
const Sim := preload("res://sim/bridge_sim.gd")

## Each step must be heavy enough over the one before that the level's margin
## (see world/round_draw.gd) can tell them apart: at least x1.35 for tier 1 (a
## result that holds 15% either way) and x1.17 for tier 2 (8%).
const ALL := [
	{steps = ["car", "van", "truck"], tier = 1},
	{steps = ["car", "tractor", "bus"], tier = 1},
	{steps = ["pickup", "tractor", "bus"], tier = 1},
	{steps = ["car", "van", "tanker"], tier = 1},
	{steps = ["pickup", "van stop", "truck"], tier = 2},
	{steps = ["car", "tractor stop", "tanker"], tier = 2},
	{steps = ["pickup", "van", "truck"], tier = 2},
	{steps = ["car stop", "van", "truck"], tier = 2},
	{steps = ["van", "truck", "bus"], tier = 3},
	{steps = ["car stop", "van stop", "truck stop"], tier = 3},
	{steps = ["van stop", "truck", "bus"], tier = 3},
	{steps = ["pickup", "van", "tractor"], tier = 3},
	# Pairs: heavier tests from the same few vehicles, so a vehicle always
	# weighs the same. Only scenarios with `pairs` draw these.
	{steps = ["car", "van", "car+car"], tier = 1, pairs = true},
	{steps = ["car", "car+car", "van+van"], tier = 1, pairs = true},
	{steps = ["pickup", "car+car", "van+van"], tier = 1, pairs = true},
	{steps = ["car", "tractor", "van+van"], tier = 1, pairs = true},
	{steps = ["van", "car+van", "van+van"], tier = 2, pairs = true},
	{steps = ["car", "car+car stop", "van+van"], tier = 2, pairs = true},
	{steps = ["van", "car+car", "van+tractor"], tier = 2, pairs = true},
	{steps = ["car+car", "van+van", "truck+van"], tier = 3, pairs = true},
	{steps = ["van stop", "van+van", "truck+truck"], tier = 3, pairs = true},
	{steps = ["car+car stop", "van+van stop", "tractor+tractor"], tier = 3, pairs = true},
	# For scenarios with a short vehicle list (car, van, tractor, truck): the
	# loads above that used the pickup, tanker or bus, remade from those four.
	# Appended, never inserted: pool files keep loads by index.
	{steps = ["car", "tractor", "car+van"], tier = 1, pairs = true},
	{steps = ["car", "van", "car+van"], tier = 1, pairs = true},
	{steps = ["car", "van stop", "truck"], tier = 2, pairs = true},
	{steps = ["car", "tractor stop", "car+van"], tier = 2, pairs = true},
	{steps = ["van", "truck", "van+van"], tier = 3, pairs = true},
	{steps = ["van stop", "truck", "van+van"], tier = 3, pairs = true},
	{steps = ["car", "van", "tractor"], tier = 3, pairs = true},
	# Industrial: the loads above that use only the car, van, tractor and truck,
	# with the steam vehicles of the same weights.
	{steps = ["steam_car", "steam_bus", "traction_engine"], tier = 1},
	{steps = ["steam_car stop", "steam_bus", "traction_engine"], tier = 2},
	{steps = ["steam_car stop", "steam_bus stop", "traction_engine stop"], tier = 3},
	{steps = ["steam_car", "steam_bus", "steam_car+steam_car"], tier = 1, pairs = true},
	{steps = ["steam_car", "steam_car+steam_car", "steam_bus+steam_bus"], tier = 1, pairs = true},
	{steps = ["steam_car", "steam_wagon", "steam_bus+steam_bus"], tier = 1, pairs = true},
	{steps = ["steam_bus", "steam_car+steam_bus", "steam_bus+steam_bus"], tier = 2, pairs = true},
	{steps = ["steam_car", "steam_car+steam_car stop", "steam_bus+steam_bus"], tier = 2, pairs = true},
	{steps = ["steam_bus", "steam_car+steam_car", "steam_bus+steam_wagon"], tier = 2, pairs = true},
	{steps = ["steam_car+steam_car", "steam_bus+steam_bus", "traction_engine+steam_bus"], tier = 3, pairs = true},
	{steps = ["steam_bus stop", "steam_bus+steam_bus", "traction_engine+traction_engine"], tier = 3, pairs = true},
	{steps = ["steam_car+steam_car stop", "steam_bus+steam_bus stop", "steam_wagon+steam_wagon"], tier = 3, pairs = true},
	{steps = ["steam_car", "steam_wagon", "steam_car+steam_bus"], tier = 1, pairs = true},
	{steps = ["steam_car", "steam_bus", "steam_car+steam_bus"], tier = 1, pairs = true},
	{steps = ["steam_car", "steam_bus stop", "traction_engine"], tier = 2, pairs = true},
	{steps = ["steam_car", "steam_wagon stop", "steam_car+steam_bus"], tier = 2, pairs = true},
	{steps = ["steam_bus", "traction_engine", "steam_bus+steam_bus"], tier = 3, pairs = true},
	{steps = ["steam_bus stop", "traction_engine", "steam_bus+steam_bus"], tier = 3, pairs = true},
	{steps = ["steam_car", "steam_bus", "steam_wagon"], tier = 3, pairs = true},
	# Toy room: the same with the toys, again of the same weights.
	{steps = ["toy_car", "toy_van", "toy_truck"], tier = 1},
	{steps = ["toy_car stop", "toy_van", "toy_truck"], tier = 2},
	{steps = ["toy_car stop", "toy_van stop", "toy_truck stop"], tier = 3},
	{steps = ["toy_car", "toy_van", "toy_car+toy_car"], tier = 1, pairs = true},
	{steps = ["toy_car", "toy_car+toy_car", "toy_van+toy_van"], tier = 1, pairs = true},
	{steps = ["toy_car", "toy_loader", "toy_van+toy_van"], tier = 1, pairs = true},
	{steps = ["toy_van", "toy_car+toy_van", "toy_van+toy_van"], tier = 2, pairs = true},
	{steps = ["toy_car", "toy_car+toy_car stop", "toy_van+toy_van"], tier = 2, pairs = true},
	{steps = ["toy_van", "toy_car+toy_car", "toy_van+toy_loader"], tier = 2, pairs = true},
	{steps = ["toy_car+toy_car", "toy_van+toy_van", "toy_truck+toy_van"], tier = 3, pairs = true},
	{steps = ["toy_van stop", "toy_van+toy_van", "toy_truck+toy_truck"], tier = 3, pairs = true},
	{steps = ["toy_car+toy_car stop", "toy_van+toy_van stop", "toy_loader+toy_loader"], tier = 3, pairs = true},
	{steps = ["toy_car", "toy_loader", "toy_car+toy_van"], tier = 1, pairs = true},
	{steps = ["toy_car", "toy_van", "toy_car+toy_van"], tier = 1, pairs = true},
	{steps = ["toy_car", "toy_van stop", "toy_truck"], tier = 2, pairs = true},
	{steps = ["toy_car", "toy_loader stop", "toy_car+toy_van"], tier = 2, pairs = true},
	{steps = ["toy_van", "toy_truck", "toy_van+toy_van"], tier = 3, pairs = true},
	{steps = ["toy_van stop", "toy_truck", "toy_van+toy_van"], tier = 3, pairs = true},
	{steps = ["toy_car", "toy_van", "toy_loader"], tier = 3, pairs = true},
	# The Toy room's trains: an engine (18) pulling coaches (10) and brick wagons (15).
	{steps = ["toy_engine", "toy_engine+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 1, pairs = true},
	{steps = ["toy_engine", "toy_engine+toy_coach", "toy_engine+toy_wagon+toy_wagon"], tier = 1, pairs = true},
	{steps = ["toy_engine", "toy_engine+toy_coach+toy_coach", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 1, pairs = true},
	{steps = ["toy_engine", "toy_engine+toy_wagon", "toy_engine+toy_wagon+toy_wagon"], tier = 1, pairs = true},
	{steps = ["toy_engine", "toy_engine+toy_coach", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 1, pairs = true},
	{steps = ["toy_engine", "toy_engine+toy_coach+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 1, pairs = true},
	{steps = ["toy_engine+toy_coach", "toy_engine+toy_wagon", "toy_engine+toy_wagon+toy_wagon"], tier = 2, pairs = true},
	{steps = ["toy_engine+toy_coach", "toy_engine+toy_wagon+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 2, pairs = true},
	{steps = ["toy_engine stop", "toy_engine+toy_wagon", "toy_engine+toy_wagon+toy_wagon"], tier = 2, pairs = true},
	{steps = ["toy_engine", "toy_engine+toy_coach stop", "toy_engine+toy_wagon+toy_wagon"], tier = 2, pairs = true},
	{steps = ["toy_engine", "toy_engine+toy_wagon stop", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 2, pairs = true},
	{steps = ["toy_engine+toy_coach stop", "toy_engine+toy_wagon+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 2, pairs = true},
	{steps = ["toy_engine+toy_coach", "toy_engine+toy_coach+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 3, pairs = true},
	{steps = ["toy_engine+toy_wagon", "toy_engine+toy_wagon+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 3, pairs = true},
	{steps = ["toy_engine stop", "toy_engine+toy_coach stop", "toy_engine+toy_wagon+toy_wagon stop"], tier = 3, pairs = true},
	{steps = ["toy_engine+toy_coach+toy_coach", "toy_engine+toy_wagon+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 3, pairs = true},
	{steps = ["toy_engine+toy_wagon stop", "toy_engine+toy_wagon+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 3, pairs = true},
	{steps = ["toy_engine", "toy_engine+toy_coach", "toy_engine+toy_wagon"], tier = 3, pairs = true},
	{steps = ["toy_engine+toy_coach stop", "toy_engine+toy_wagon stop", "toy_engine+toy_wagon+toy_wagon stop"], tier = 3, pairs = true},
	# The double deckers (`decks`): cars on top, trains below ("low:"), and tests
	# with one on each ("&"). Every load uses both decks at least once (user, 2026-12-16).
	{steps = ["toy_car", "low:toy_engine", "toy_car&low:toy_engine+toy_wagon"], tier = 1, decks = "road"},
	{steps = ["toy_car", "low:toy_engine+toy_coach", "toy_van&low:toy_engine+toy_wagon"], tier = 1, decks = "road"},
	{steps = ["low:toy_engine", "toy_car&low:toy_engine", "toy_van&low:toy_engine+toy_wagon"], tier = 1, decks = "road"},
	{steps = ["toy_car", "toy_car&low:toy_engine", "toy_van&low:toy_engine+toy_wagon+toy_wagon"], tier = 1, decks = "road"},
	{steps = ["low:toy_engine", "low:toy_engine+toy_wagon", "toy_car+toy_car&low:toy_engine+toy_wagon"], tier = 1, decks = "road"},
	{steps = ["toy_car", "low:toy_engine+toy_wagon", "toy_truck&low:toy_engine+toy_wagon"], tier = 1, decks = "road"},
	{steps = ["toy_van", "low:toy_engine+toy_coach", "toy_van&low:toy_engine+toy_coach"], tier = 2, decks = "road"},
	{steps = ["toy_van", "toy_car+toy_car", "toy_car+toy_van&low:toy_engine"], tier = 2, decks = "road"},
	{steps = ["toy_car", "toy_car&low:toy_engine stop", "toy_van&low:toy_engine+toy_coach"], tier = 2, decks = "road"},
	{steps = ["low:toy_engine+toy_coach", "toy_van&low:toy_engine", "toy_truck&low:toy_engine+toy_wagon"], tier = 2, decks = "road"},
	{steps = ["low:toy_engine stop", "toy_truck", "toy_car&low:toy_engine+toy_wagon+toy_wagon"], tier = 2, decks = "road"},
	{steps = ["toy_van", "toy_van&low:toy_engine", "toy_car+toy_van&low:toy_engine+toy_wagon"], tier = 2, decks = "road"},
	{steps = ["toy_loader", "low:toy_engine+toy_wagon", "toy_loader&low:toy_engine+toy_coach"], tier = 2, decks = "road"},
	{steps = ["toy_truck", "low:toy_engine+toy_wagon", "toy_truck&low:toy_engine+toy_coach"], tier = 3, decks = "road"},
	{steps = ["toy_van&low:toy_engine", "toy_loader&low:toy_engine+toy_coach", "toy_truck&low:toy_engine+toy_wagon"], tier = 3, decks = "road"},
	{steps = ["toy_van stop", "toy_van&low:toy_engine stop", "toy_truck&low:toy_engine+toy_coach stop"], tier = 3, decks = "road"},
	{steps = ["toy_van+toy_van", "low:toy_engine+toy_wagon+toy_wagon", "toy_van+toy_van&low:toy_engine+toy_wagon"], tier = 3, decks = "road"},
	{steps = ["toy_car&low:toy_engine", "toy_van&low:toy_engine", "toy_van&low:toy_engine+toy_coach"], tier = 3, decks = "road"},
	{steps = ["low:toy_engine+toy_wagon", "toy_truck+toy_van", "toy_truck&low:toy_engine+toy_wagon+toy_wagon"], tier = 3, decks = "road"},
	{steps = ["toy_car&low:toy_engine", "toy_loader&low:toy_engine+toy_coach", "toy_van+toy_van&low:toy_engine+toy_wagon+toy_wagon"], tier = 3, decks = "road"},
	# The same the other way up (Grand junction): trains on top, cars below.
	{steps = ["low:toy_car", "toy_engine", "toy_engine+toy_wagon&low:toy_car"], tier = 1, decks = "rail"},
	{steps = ["low:toy_car", "toy_engine+toy_coach", "toy_engine+toy_wagon&low:toy_van"], tier = 1, decks = "rail"},
	{steps = ["toy_engine", "toy_engine&low:toy_car", "toy_engine+toy_wagon&low:toy_van"], tier = 1, decks = "rail"},
	{steps = ["low:toy_van", "toy_engine+toy_wagon", "toy_engine+toy_wagon&low:toy_truck"], tier = 1, decks = "rail"},
	{steps = ["low:toy_car", "toy_engine&low:toy_car", "toy_engine+toy_wagon+toy_wagon&low:toy_van"], tier = 1, decks = "rail"},
	{steps = ["toy_engine", "low:toy_truck", "toy_engine+toy_wagon+toy_wagon&low:toy_car"], tier = 1, decks = "rail"},
	{steps = ["low:toy_car", "low:toy_car+toy_car", "toy_engine+toy_wagon&low:toy_van+toy_van"], tier = 1, decks = "rail"},
	{steps = ["low:toy_van", "toy_engine+toy_coach", "toy_engine+toy_coach&low:toy_van"], tier = 2, decks = "rail"},
	{steps = ["low:toy_van", "low:toy_car+toy_car", "toy_engine&low:toy_car+toy_van"], tier = 2, decks = "rail"},
	{steps = ["low:toy_car", "toy_engine&low:toy_car stop", "toy_engine+toy_coach&low:toy_van"], tier = 2, decks = "rail"},
	{steps = ["toy_engine+toy_coach", "toy_engine&low:toy_van", "toy_engine+toy_wagon&low:toy_truck"], tier = 2, decks = "rail"},
	{steps = ["toy_engine stop", "low:toy_truck", "toy_engine+toy_wagon+toy_wagon&low:toy_car"], tier = 2, decks = "rail"},
	{steps = ["low:toy_van", "toy_engine&low:toy_van", "toy_engine+toy_wagon&low:toy_car+toy_van"], tier = 2, decks = "rail"},
	{steps = ["low:toy_loader", "toy_engine+toy_wagon", "toy_engine+toy_coach&low:toy_loader"], tier = 2, decks = "rail"},
	{steps = ["low:toy_truck", "toy_engine+toy_wagon", "toy_engine+toy_coach&low:toy_truck"], tier = 3, decks = "rail"},
	{steps = ["toy_engine&low:toy_van", "toy_engine+toy_coach&low:toy_loader", "toy_engine+toy_wagon&low:toy_truck"], tier = 3, decks = "rail"},
	{steps = ["low:toy_van stop", "toy_engine&low:toy_van stop", "toy_engine+toy_coach&low:toy_truck stop"], tier = 3, decks = "rail"},
	{steps = ["low:toy_van+toy_van", "toy_engine+toy_wagon+toy_wagon", "toy_engine+toy_wagon&low:toy_van+toy_van"], tier = 3, decks = "rail"},
	{steps = ["toy_engine&low:toy_car", "toy_engine&low:toy_van", "toy_engine+toy_coach&low:toy_van"], tier = 3, decks = "rail"},
	{steps = ["toy_engine+toy_wagon", "low:toy_truck+toy_van", "toy_engine+toy_wagon+toy_wagon&low:toy_truck"], tier = 3, decks = "rail"},
	{steps = ["toy_engine&low:toy_car", "toy_engine+toy_coach&low:toy_loader", "toy_engine+toy_wagon+toy_wagon&low:toy_van+toy_van"], tier = 3, decks = "rail"},
	# One deck takes the heavy load (user, 2026-12-16: one deck may hold more than the other, so the
	# answer hangs on which one it is). In pairs: the top deck decides, then the bottom one.
	{steps = ["low:toy_engine", "toy_van", "toy_van+toy_van"], tier = 1, decks = "road"},
	{steps = ["toy_car", "low:toy_engine", "low:toy_engine+toy_wagon+toy_wagon"], tier = 1, decks = "road"},
	{steps = ["low:toy_engine", "toy_truck", "toy_truck+toy_van"], tier = 1, decks = "road"},
	{steps = ["toy_van", "low:toy_engine+toy_wagon", "low:toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 1, decks = "road"},
	{steps = ["toy_car", "toy_car+toy_car", "toy_van+toy_van&low:toy_engine"], tier = 1, decks = "road"},
	{steps = ["low:toy_engine", "low:toy_engine+toy_wagon", "toy_car&low:toy_engine+toy_wagon+toy_wagon"], tier = 1, decks = "road"},
	{steps = ["low:toy_engine+toy_coach", "toy_truck", "toy_truck+toy_truck"], tier = 2, decks = "road"},
	{steps = ["toy_van", "low:toy_engine+toy_wagon", "toy_car&low:toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 2, decks = "road"},
	{steps = ["toy_truck", "low:toy_engine+toy_wagon", "toy_truck+toy_van&low:toy_engine"], tier = 2, decks = "road"},
	{steps = ["low:toy_engine", "toy_van stop", "low:toy_engine+toy_wagon+toy_wagon stop"], tier = 2, decks = "road"},
	{steps = ["toy_car&low:toy_engine", "toy_van+toy_van", "low:toy_engine+toy_wagon+toy_wagon"], tier = 2, decks = "road"},
	{steps = ["toy_car&low:toy_engine", "low:toy_engine+toy_wagon", "toy_truck+toy_van"], tier = 2, decks = "road"},
	{steps = ["low:toy_engine+toy_wagon", "toy_van+toy_van", "toy_truck+toy_truck&low:toy_engine"], tier = 3, decks = "road"},
	{steps = ["toy_truck", "low:toy_engine+toy_wagon+toy_wagon", "toy_car&low:toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 3, decks = "road"},
	{steps = ["toy_van+toy_van", "low:toy_engine+toy_wagon+toy_wagon", "toy_truck+toy_truck"], tier = 3, decks = "road"},
	{steps = ["low:toy_engine+toy_wagon", "toy_truck+toy_van", "low:toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 3, decks = "road"},
	{steps = ["low:toy_engine+toy_coach stop", "toy_truck stop", "toy_van+toy_van stop"], tier = 3, decks = "road"},
	{steps = ["toy_van stop", "low:toy_engine+toy_wagon stop", "low:toy_engine+toy_wagon+toy_wagon stop"], tier = 3, decks = "road"},
	{steps = ["toy_engine", "low:toy_van", "low:toy_van+toy_van"], tier = 1, decks = "rail"},
	{steps = ["low:toy_car", "toy_engine", "toy_engine+toy_wagon+toy_wagon"], tier = 1, decks = "rail"},
	{steps = ["toy_engine", "low:toy_truck", "low:toy_truck+toy_van"], tier = 1, decks = "rail"},
	{steps = ["low:toy_van", "toy_engine+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 1, decks = "rail"},
	{steps = ["low:toy_car", "low:toy_car+toy_car", "toy_engine&low:toy_van+toy_van"], tier = 1, decks = "rail"},
	{steps = ["toy_engine", "toy_engine+toy_wagon", "toy_engine+toy_wagon+toy_wagon&low:toy_car"], tier = 1, decks = "rail"},
	{steps = ["toy_engine+toy_coach", "low:toy_truck", "low:toy_truck+toy_truck"], tier = 2, decks = "rail"},
	{steps = ["low:toy_van", "toy_engine+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon&low:toy_car"], tier = 2, decks = "rail"},
	{steps = ["low:toy_truck", "toy_engine+toy_wagon", "toy_engine&low:toy_truck+toy_van"], tier = 2, decks = "rail"},
	{steps = ["toy_engine", "low:toy_van stop", "toy_engine+toy_wagon+toy_wagon stop"], tier = 2, decks = "rail"},
	{steps = ["toy_engine&low:toy_car", "low:toy_van+toy_van", "toy_engine+toy_wagon+toy_wagon"], tier = 2, decks = "rail"},
	{steps = ["toy_engine&low:toy_car", "toy_engine+toy_wagon", "low:toy_truck+toy_van"], tier = 2, decks = "rail"},
	{steps = ["toy_engine+toy_wagon", "low:toy_van+toy_van", "toy_engine&low:toy_truck+toy_truck"], tier = 3, decks = "rail"},
	{steps = ["low:toy_truck", "toy_engine+toy_wagon+toy_wagon", "toy_engine+toy_wagon+toy_wagon+toy_wagon&low:toy_car"], tier = 3, decks = "rail"},
	{steps = ["low:toy_van+toy_van", "toy_engine+toy_wagon+toy_wagon", "low:toy_truck+toy_truck"], tier = 3, decks = "rail"},
	{steps = ["toy_engine+toy_wagon", "low:toy_truck+toy_van", "toy_engine+toy_wagon+toy_wagon+toy_wagon"], tier = 3, decks = "rail"},
	{steps = ["toy_engine+toy_coach stop", "low:toy_truck stop", "low:toy_van+toy_van stop"], tier = 3, decks = "rail"},
	{steps = ["low:toy_van stop", "toy_engine+toy_wagon stop", "toy_engine+toy_wagon+toy_wagon stop"], tier = 3, decks = "rail"},
	# Mountain jungle: the same again, of the same weights (appended: pools keep loads by index).
	{steps = ["tuktuk", "jeep", "log_truck"], tier = 1},
	{steps = ["tuktuk stop", "jeep", "log_truck"], tier = 2},
	{steps = ["tuktuk stop", "jeep stop", "log_truck stop"], tier = 3},
	{steps = ["tuktuk", "jeep", "tuktuk+tuktuk"], tier = 1, pairs = true},
	{steps = ["tuktuk", "tuktuk+tuktuk", "jeep+jeep"], tier = 1, pairs = true},
	{steps = ["tuktuk", "jungle_bus", "jeep+jeep"], tier = 1, pairs = true},
	{steps = ["jeep", "tuktuk+jeep", "jeep+jeep"], tier = 2, pairs = true},
	{steps = ["tuktuk", "tuktuk+tuktuk stop", "jeep+jeep"], tier = 2, pairs = true},
	{steps = ["jeep", "tuktuk+tuktuk", "jeep+jungle_bus"], tier = 2, pairs = true},
	{steps = ["tuktuk+tuktuk", "jeep+jeep", "log_truck+jeep"], tier = 3, pairs = true},
	{steps = ["jeep stop", "jeep+jeep", "log_truck+log_truck"], tier = 3, pairs = true},
	{steps = ["tuktuk+tuktuk stop", "jeep+jeep stop", "jungle_bus+jungle_bus"], tier = 3, pairs = true},
	{steps = ["tuktuk", "jungle_bus", "tuktuk+jeep"], tier = 1, pairs = true},
	{steps = ["tuktuk", "jeep", "tuktuk+jeep"], tier = 1, pairs = true},
	{steps = ["tuktuk", "jeep stop", "log_truck"], tier = 2, pairs = true},
	{steps = ["tuktuk", "jungle_bus stop", "tuktuk+jeep"], tier = 2, pairs = true},
	{steps = ["jeep", "log_truck", "jeep+jeep"], tier = 3, pairs = true},
	{steps = ["jeep stop", "log_truck", "jeep+jeep"], tier = 3, pairs = true},
	{steps = ["tuktuk", "jeep", "jungle_bus"], tier = 3, pairs = true},
	# Tunnel railway, the jungle's double decker: the Two shelves loads with its own vehicles.
	{steps = ["tuktuk", "low:jungle_engine", "tuktuk&low:jungle_engine+jungle_wagon"], tier = 1, decks = "road"},
	{steps = ["tuktuk", "low:jungle_engine+jungle_coach", "jeep&low:jungle_engine+jungle_wagon"], tier = 1, decks = "road"},
	{steps = ["low:jungle_engine", "tuktuk&low:jungle_engine", "jeep&low:jungle_engine+jungle_wagon"], tier = 1, decks = "road"},
	{steps = ["tuktuk", "tuktuk&low:jungle_engine", "jeep&low:jungle_engine+jungle_wagon+jungle_wagon"], tier = 1, decks = "road"},
	{steps = ["low:jungle_engine", "low:jungle_engine+jungle_wagon", "tuktuk+tuktuk&low:jungle_engine+jungle_wagon"], tier = 1, decks = "road"},
	{steps = ["tuktuk", "low:jungle_engine+jungle_wagon", "log_truck&low:jungle_engine+jungle_wagon"], tier = 1, decks = "road"},
	{steps = ["jeep", "low:jungle_engine+jungle_coach", "jeep&low:jungle_engine+jungle_coach"], tier = 2, decks = "road"},
	{steps = ["jeep", "tuktuk+tuktuk", "tuktuk+jeep&low:jungle_engine"], tier = 2, decks = "road"},
	{steps = ["tuktuk", "tuktuk&low:jungle_engine stop", "jeep&low:jungle_engine+jungle_coach"], tier = 2, decks = "road"},
	{steps = ["low:jungle_engine+jungle_coach", "jeep&low:jungle_engine", "log_truck&low:jungle_engine+jungle_wagon"], tier = 2, decks = "road"},
	{steps = ["low:jungle_engine stop", "log_truck", "tuktuk&low:jungle_engine+jungle_wagon+jungle_wagon"], tier = 2, decks = "road"},
	{steps = ["jeep", "jeep&low:jungle_engine", "tuktuk+jeep&low:jungle_engine+jungle_wagon"], tier = 2, decks = "road"},
	{steps = ["jungle_bus", "low:jungle_engine+jungle_wagon", "jungle_bus&low:jungle_engine+jungle_coach"], tier = 2, decks = "road"},
	{steps = ["log_truck", "low:jungle_engine+jungle_wagon", "log_truck&low:jungle_engine+jungle_coach"], tier = 3, decks = "road"},
	{steps = ["jeep&low:jungle_engine", "jungle_bus&low:jungle_engine+jungle_coach", "log_truck&low:jungle_engine+jungle_wagon"], tier = 3, decks = "road"},
	{steps = ["jeep stop", "jeep&low:jungle_engine stop", "log_truck&low:jungle_engine+jungle_coach stop"], tier = 3, decks = "road"},
	{steps = ["jeep+jeep", "low:jungle_engine+jungle_wagon+jungle_wagon", "jeep+jeep&low:jungle_engine+jungle_wagon"], tier = 3, decks = "road"},
	{steps = ["tuktuk&low:jungle_engine", "jeep&low:jungle_engine", "jeep&low:jungle_engine+jungle_coach"], tier = 3, decks = "road"},
	{steps = ["low:jungle_engine+jungle_wagon", "log_truck+jeep", "log_truck&low:jungle_engine+jungle_wagon+jungle_wagon"], tier = 3, decks = "road"},
	{steps = ["tuktuk&low:jungle_engine", "jungle_bus&low:jungle_engine+jungle_coach", "jeep+jeep&low:jungle_engine+jungle_wagon+jungle_wagon"], tier = 3, decks = "road"},
	{steps = ["low:jungle_engine", "jeep", "jeep+jeep"], tier = 1, decks = "road"},
	{steps = ["tuktuk", "low:jungle_engine", "low:jungle_engine+jungle_wagon+jungle_wagon"], tier = 1, decks = "road"},
	{steps = ["low:jungle_engine", "log_truck", "log_truck+jeep"], tier = 1, decks = "road"},
	{steps = ["jeep", "low:jungle_engine+jungle_wagon", "low:jungle_engine+jungle_wagon+jungle_wagon+jungle_wagon"], tier = 1, decks = "road"},
	{steps = ["tuktuk", "tuktuk+tuktuk", "jeep+jeep&low:jungle_engine"], tier = 1, decks = "road"},
	{steps = ["low:jungle_engine", "low:jungle_engine+jungle_wagon", "tuktuk&low:jungle_engine+jungle_wagon+jungle_wagon"], tier = 1, decks = "road"},
	{steps = ["low:jungle_engine+jungle_coach", "log_truck", "log_truck+log_truck"], tier = 2, decks = "road"},
	{steps = ["jeep", "low:jungle_engine+jungle_wagon", "tuktuk&low:jungle_engine+jungle_wagon+jungle_wagon+jungle_wagon"], tier = 2, decks = "road"},
	{steps = ["log_truck", "low:jungle_engine+jungle_wagon", "log_truck+jeep&low:jungle_engine"], tier = 2, decks = "road"},
	{steps = ["low:jungle_engine", "jeep stop", "low:jungle_engine+jungle_wagon+jungle_wagon stop"], tier = 2, decks = "road"},
	{steps = ["tuktuk&low:jungle_engine", "jeep+jeep", "low:jungle_engine+jungle_wagon+jungle_wagon"], tier = 2, decks = "road"},
	{steps = ["tuktuk&low:jungle_engine", "low:jungle_engine+jungle_wagon", "log_truck+jeep"], tier = 2, decks = "road"},
	{steps = ["low:jungle_engine+jungle_wagon", "jeep+jeep", "log_truck+log_truck&low:jungle_engine"], tier = 3, decks = "road"},
	{steps = ["log_truck", "low:jungle_engine+jungle_wagon+jungle_wagon", "tuktuk&low:jungle_engine+jungle_wagon+jungle_wagon+jungle_wagon"], tier = 3, decks = "road"},
	{steps = ["jeep+jeep", "low:jungle_engine+jungle_wagon+jungle_wagon", "log_truck+log_truck"], tier = 3, decks = "road"},
	{steps = ["low:jungle_engine+jungle_wagon", "log_truck+jeep", "low:jungle_engine+jungle_wagon+jungle_wagon+jungle_wagon"], tier = 3, decks = "road"},
	{steps = ["low:jungle_engine+jungle_coach stop", "log_truck stop", "jeep+jeep stop"], tier = 3, decks = "road"},
	{steps = ["jeep stop", "low:jungle_engine+jungle_wagon stop", "low:jungle_engine+jungle_wagon+jungle_wagon stop"], tier = 3, decks = "road"},
]


## The loads a scenario uses: its own list of indices, or all of them.
static func for_scenario(sc: Dictionary) -> Array:
	var out := []
	for i in ALL.size():
		# Double deckers: "road" or "rail", whichever runs on top.
		if String(ALL[i].get("decks", "")) != (String(sc.deck) if sc.has("deck2") else ""):
			continue
		if ALL[i].get("pairs", false) and not sc.get("pairs", false):
			continue
		if sc.has("vehicles") and not vehicles(i).all(func(v): return v in sc.vehicles):
			continue
		if not sc.has("loads") or i in sc.loads:
			out.append(i)
	return out


## The vehicle keys a load uses ("car+van stop" gives car and van).
static func vehicles(i: int) -> Array:
	var out := []
	for step: String in ALL[i].steps:
		for k in Sim.keys_of(step):
			if not k in out:
				out.append(k)
	return out


static func text(i: int) -> String:
	return Scenarios.convoy_text(ALL[i].steps)
