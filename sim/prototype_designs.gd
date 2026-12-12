extends RefCounted
## The 14 prototype designs from docs/prototype_physics.js, kept to check the
## port. Each builds its bridge into a fresh simulation. d = the deck joint ids
## 0..6 (0 and 6 are fixed on the banks).

const Sim := preload("res://sim/bridge_sim.gd")

const KEYS := ["warren", "warrenGap", "archBraced", "archPosts", "cableStay", "cableHalf",
	"strutBraced", "strutShort", "trussShort", "kingPost", "strutOne", "cableOne",
	"trussSparse", "underTruss"]

const ARCH_Y := [0.0, 128.0, 112.0, 107.0, 112.0, 128.0, 0.0]


static func build(key: String) -> RefCounted:
	var b = Sim.new()
	var d: Array = b.add_deck()
	var L := Sim.LEFT
	var R := Sim.RIGHT
	var DY := Sim.DECK_Y
	var AY := Sim.ANCHOR_Y
	match key:
		"warren":
			# Full triangulated truss above the deck.
			var t := []
			for i in 6:
				t.append(b.add_node(L + 25 + i * 50, DY - 44))
			b.chain(t)
			for i in 6:
				b.add_beam(d[i], t[i])
				b.add_beam(t[i], d[i + 1])
		"warrenGap":
			# Same truss with the top chord left open in the middle.
			var t := []
			for i in 6:
				t.append(b.add_node(L + 25 + i * 50, DY - 44))
			b.chain([t[0], t[1], t[2]])
			b.chain([t[3], t[4], t[5]])
			for i in 6:
				b.add_beam(d[i], t[i])
				b.add_beam(t[i], d[i + 1])
		"archBraced", "archPosts":
			# Arch under the deck, springing from the cliff faces; braced or
			# with posts only.
			var a := [b.add_node(L, AY, true)]
			var aR: int = b.add_node(R, AY, true)
			for i in range(1, 6):
				a.append(b.add_node(L + i * 50, ARCH_Y[i]))
			a.append(aR)
			b.chain(a)
			for i in range(1, 6):
				b.add_beam(d[i], a[i])
			if key == "archBraced":
				b.add_beam(d[0], a[1])
				b.add_beam(d[1], a[2])
				b.add_beam(d[2], a[3])
				b.add_beam(d[6], a[5])
				b.add_beam(d[5], a[4])
				b.add_beam(d[4], a[3])
		"cableStay":
			# Two towers on the banks, cables fanning to every deck joint.
			var tL: int = b.add_node(L, DY - 70, true)
			var tR: int = b.add_node(R, DY - 70, true)
			b.add_beam(d[0], tL)
			b.add_beam(d[6], tR)
			b.add_beam(tL, d[1], Sim.CABLE)
			b.add_beam(tL, d[2], Sim.CABLE)
			b.add_beam(tL, d[3], Sim.CABLE)
			b.add_beam(tR, d[5], Sim.CABLE)
			b.add_beam(tR, d[4], Sim.CABLE)
			b.add_beam(tR, d[3], Sim.CABLE)
		"cableHalf":
			# One tower only: the far half hangs from nothing.
			var tL: int = b.add_node(L, DY - 70, true)
			b.add_beam(d[0], tL)
			b.add_beam(tL, d[1], Sim.CABLE)
			b.add_beam(tL, d[2], Sim.CABLE)
			b.add_beam(tL, d[3], Sim.CABLE)
		"strutBraced":
			# Angled struts from the cliff faces, plus a braced centre.
			var aL: int = b.add_node(L, AY, true)
			var aR: int = b.add_node(R, AY, true)
			var m: int = b.add_node(L + 150, DY + 34)
			b.add_beam(aL, d[1])
			b.add_beam(aL, d[2])
			b.add_beam(aR, d[5])
			b.add_beam(aR, d[4])
			b.add_beam(d[2], m)
			b.add_beam(d[4], m)
			b.add_beam(d[3], m)
		"strutShort":
			# Struts only near the banks; the centre is a bare plank run.
			var aL: int = b.add_node(L, AY, true)
			var aR: int = b.add_node(R, AY, true)
			b.add_beam(aL, d[1])
			b.add_beam(aL, d[2])
			b.add_beam(aR, d[5])
			b.add_beam(aR, d[4])
		"trussShort":
			# Truss above, but only over the middle four bays.
			var t := []
			for i in range(1, 5):
				t.append(b.add_node(L + 25 + i * 50, DY - 44))
			b.chain(t)
			for i in 4:
				b.add_beam(d[i + 1], t[i])
				b.add_beam(t[i], d[i + 2])
		"kingPost":
			# A single king post triangle over the middle bays only.
			var t: int = b.add_node(L + 150, DY - 48)
			b.add_beam(t, d[2])
			b.add_beam(t, d[3])
			b.add_beam(t, d[4])
		"strutOne":
			# Struts on the left bank only.
			var aL: int = b.add_node(L, AY, true)
			b.add_beam(aL, d[1])
			b.add_beam(aL, d[2])
			b.add_beam(aL, d[3])
		"cableOne":
			# One tower, one cable to the middle.
			var tL: int = b.add_node(L, DY - 70, true)
			b.add_beam(d[0], tL)
			b.add_beam(tL, d[3], Sim.CABLE)
		"trussSparse":
			# Truss above with every other diagonal left out.
			var t := []
			for i in 6:
				t.append(b.add_node(L + 25 + i * 50, DY - 44))
			b.chain(t)
			for i in 6:
				b.add_beam(d[i], t[i])
			b.add_beam(t[5], d[6])
		"underTruss":
			# Deep truss under the deck.
			var u := []
			for i in 6:
				u.append(b.add_node(L + 25 + i * 50, DY + 40))
			b.chain(u)
			for i in 6:
				b.add_beam(d[i], u[i])
				b.add_beam(u[i], d[i + 1])
		_:
			push_error("Unknown design: " + key)
	return b
