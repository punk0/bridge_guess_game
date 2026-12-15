extends RefCounted
## Still pictures of each world's 3D set, shared by the world select tiles and
## the world intro. A picture is rendered once in a hidden SubViewport at the
## exact pixel size it is shown at, copied to a texture, and the viewport is
## freed, so no 3D keeps running on those screens. Pictures are cached for the
## session under a name chosen by the caller (for example "tile:hills").

const SceneView := preload("res://world/scene_view.gd")

## Worlds whose pictures get the menu light (_relight). Their pictures are
## shown without the extra colour boost the others get: lit this brightly, the
## boost turned the grass neon and the canyon hot orange.
const RELIT := ["hills", "wasteland"]
## Worlds whose picture is a still of one of their own places, large enough for
## the world's intro too (tools/render_industrial_tile.gd).
const STILLS := {industrial = "res://assets/worlds/tile_industrial.webp"}

static var cache := {}   # name -> {size: Vector2i, tex: ImageTexture}


## The 3D style for a world's picture, with the camera `distance`, or {} if
## the world has no 3D set yet. The bridge is the style test's own design,
## not one from the levels, so it gives nothing away. Each world shows a
## different kind of bridge, and no kind is shown much more than the others,
## so the pictures do not hint that one kind is the strongest:
##   Green hills steel truss, Industrial a brick arch (STILLS), Toy room plastic-beam
##   camelback truss, Mountain jungle rope suspension, Workbench arch, Urban
##   cable-stayed, Wasteland cable-stayed, Space carbon fibre truss (the 2D
##   ones are drawn in world_art.gd).
static func style(key: String, distance: float) -> Dictionary:
	var s := {}
	match key:
		"hills": s = SceneView.hills({design = "truss"})
		"lab":
			s = SceneView.LAB.duplicate()
			s.merge({bridge = "real", push = "plaster", deck = "plaster", design = "arch"}, true)
		"toy":
			s = SceneView.TOY.duplicate()
			for k in ["stick", "stick_palette", "piece_colors"]:
				s.erase(k)
			s.merge({bridge = "real", member = "plastic", deck = "plastic", design = "bow"}, true)
		"wasteland": s = SceneView.wasteland({member = "scrap_steel", pull = "chain", design = "string"})
		"space":
			s = SceneView.MOON.duplicate()
			s.erase("piece_colors")
			s.merge({bridge = "real", member = "carbon", deck = "carbon", design = "truss"}, true)
			# Carbon fibre is nearly black: seen from higher up, the bridge is
			# against lit ground instead of the black sky, with more fill light.
			s.merge({pitch = 30.0, ambient = 0.6, sun_dir = Vector3(-0.3, -0.8, -0.5)}, true)
			# And the tubes a little lighter than the real carbon colour.
			s.piece_colors = {"33373D": Color("5C6570")}
	if not s.is_empty():
		s.distance = distance
	if key in RELIT and not "oldlight" in OS.get_cmdline_user_args():
		_relight(s, key)
	if key == "lab" and not "oldlight" in OS.get_cmdline_user_args():
		# The cutting mat and steel blocks are dark and fill much of the
		# picture: a lighter mat and lighter steel, and a little more fill.
		s.piece_colors = {mat = Color("3C9480"), grid = Color("6CB5A5"), block = Color("8798A8")}
		s.ambient = 0.75
		s.shadow_opacity = 0.8
	return s


## The outdoor light for the menu pictures: the sun high and from the front
## right, so the slopes that face the camera (gorge walls, banks) are lit
## rather than in shadow; a cool sky fill and softer shadows. Green hills
## also gets the cool fill colour; the wasteland keeps its own warmer fill.
static func _relight(s: Dictionary, key: String) -> void:
	s.sun_dir = Vector3(-0.5, -0.85, -0.45)
	s.sun = 1.4
	s.ambient = 0.6
	s.shadow_opacity = 0.8
	if key == "hills":
		s.ambient_color = Color("C9D6EE")


## The cached picture `name`, or null.
static func cached(name: String) -> ImageTexture:
	return cache[name].tex if cache.has(name) else null


## Renders `style` at `px` (await it). `studio` is a hidden Control in the
## tree that holds the viewport while it renders. Returns null if the screen
## went away meanwhile.
static func render(studio: Control, name: String, style: Dictionary, px: Vector2i) -> ImageTexture:
	if cache.has(name) and cache[name].size == px:
		return cache[name].tex
	var tree := studio.get_tree()
	var view := SceneView.make(style, studio, "truss")
	view.vp.size = px
	for f in 4:
		await tree.process_frame
	await RenderingServer.frame_post_draw
	if not is_instance_valid(view.vp):
		return null
	var tex := ImageTexture.create_from_image(view.vp.get_texture().get_image())
	view.vp.queue_free()
	view.rect.queue_free()
	cache[name] = {size = px, tex = tex}
	return tex
