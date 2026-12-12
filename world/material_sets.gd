extends RefCounted
## Every world's four bridge materials, one per role. Each entry is the
## material's name and the style keys that draw it with world/real_bridge.gd.
## Used by the material showcase and the Materials strips.

const ROLES := [
	["Light", "Cheap and light, weak"],
	["Strong", "Strong when pushed and pulled, costly"],
	["Pull only", "Holds only when pulled"],
	["Push only", "Holds only when pushed: arches"],
]

## key: the world's style key. faceted: round parts are cut to flat faces, as
## in the world's ground. scene: the world has a scene built for it yet.
## Light and strong are drawn as a truss, pull only as a string bridge on
## strong towers, push only as an arch.
const WORLDS := [
	{name = "Lab", key = "lab", faceted = false, scene = true, sets = [
		["Balsa", {member = "balsa", design = "truss"}],
		["Copper pipe", {member = "copper", design = "truss"}],
		["Red thread", {member = "copper", pull = "thread", design = "string"}],
		["Plaster", {push = "plaster", deck = "plaster", design = "arch"}],
	]},
	{name = "Green hills", key = "hills", faceted = true, scene = true, sets = [
		["Timber", {member = "timber", design = "truss"}],
		["Steel", {member = "steel", design = "truss"}],
		["Steel cable", {member = "steel", pull = "cable", design = "string"}],
		["Stone", {push = "stone", deck = "stone", design = "arch"}],
	]},
	{name = "Urban", key = "urban", faceted = true, scene = false, sets = [
		["Aluminium", {member = "aluminium", design = "truss"}],
		["Steel box girder", {member = "box_steel", design = "truss"}],
		["Stay cable", {member = "box_steel", pull = "stay", design = "string"}],
		["Precast concrete", {push = "precast", deck = "precast", design = "arch"}],
	]},
	{name = "Industrial", key = "industrial", faceted = true, scene = false, sets = [
		["Creosoted timber", {member = "creosote", design = "truss"}],
		["Wrought iron", {member = "wrought", design = "truss"}],
		["Eyebar chain", {member = "wrought", pull = "eyebar", design = "string"}],
		["Brick", {push = "soot_brick", deck = "soot_brick", design = "arch"}],
	]},
	{name = "Mountain jungle", key = "jungle", faceted = true, scene = false, sets = [
		["Bamboo", {member = "bamboo", design = "truss"}],
		["Hardwood logs", {member = "logs", design = "truss"}],
		["Rope", {member = "logs", pull = "rope", design = "string"}],
		["Dry stone", {push = "dry_stone", deck = "dry_stone", design = "arch"}],
	]},
	{name = "Wasteland", key = "wasteland", faceted = true, scene = true, sets = [
		["Scrap wood", {member = "scrap_wood", design = "truss"}],
		["Scrap steel", {member = "scrap_steel", design = "truss"}],
		["Chain", {member = "scrap_steel", pull = "chain", design = "string"}],
		["Aged concrete", {push = "old_concrete", deck = "old_concrete", design = "arch"}],
	]},
	{name = "Space", key = "space", faceted = false, scene = true, sets = [
		["Carbon fibre", {member = "carbon", design = "truss"}],
		["Alloy", {member = "alloy", design = "truss"}],
		["Tether", {member = "alloy", pull = "tether", design = "string"}],
		["Printed regolith", {push = "regolith", deck = "regolith", design = "arch"}],
	]},
	{name = "Toy room", key = "toy", faceted = false, scene = true, sets = [
		["Lolly sticks", {member = "lolly", design = "truss"}],
		["Plastic beams", {member = "plastic", design = "truss"}],
		["Yarn", {member = "plastic", pull = "yarn", design = "string"}],
		["Toy blocks", {push = "blocks", deck = "blocks", design = "arch"}],
	]},
]
