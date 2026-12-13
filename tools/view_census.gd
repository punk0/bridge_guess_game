extends SceneTree
## What one 3D bridge card draws: its meshes by kind, and the draw calls its
## viewport makes (with shadows and the reflection), for a level's first deal.
## Run: godot --path . [--rendering-method gl_compatibility] --script res://tools/view_census.gd -- [scenario index] [design index]

const View3D := preload("res://world/level_view.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")

var _view: Control
var _frames := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var si := int(args[0]) if args.size() > 0 else 0
	var di := int(args[1]) if args.size() > 1 else 0
	var sc: Dictionary = Scenarios.HILLS[si]
	var slug: String = sc.name.to_lower().replace(" ", "_")
	var pool: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://designs/hills/%s_pool.json" % slug))
	var d: Dictionary = pool.designs[di]
	var s = Builder.build(sc, d)
	s.sync = true
	s.start(["car", "van", "truck"], false, 1.0)
	_view = View3D.new()
	_view.size = Vector2(370, 160)
	root.add_child(_view)
	_view.data = sc
	_view.design = d
	_sim = s
	if "off" in args:
		View3D.merge_static = false
	for a in args:
		if a.begins_with("cell="):
			View3D.merge_cell = float(a.substr(5))


var _sim: RefCounted


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		_view.sim = _sim
	if _view.has_method("_redraw"):
		_view._redraw()
	if _frames < 40:
		return false
	var counts := {}
	var shadows := 0
	var total := 0
	var mats := {}
	for n in _view.find_children("*", "GeometryInstance3D", true, false):
		total += 1
		var kind := n.get_class()
		var inside := "bridge" if _in_bridge(n) else "scene"
		var key := "%s %s" % [inside, kind]
		counts[key] = counts.get(key, 0) + 1
		if n is GeometryInstance3D and n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadows += 1
		if n is MeshInstance3D and inside == "scene":
			var m = n.material_override if n.material_override else (n.mesh.surface_get_material(0) if n.mesh else null)
			mats[m] = true
	print("geometry nodes: %d (%d cast shadows); scene materials: %d" % [total, shadows, mats.size()])
	var bm: Array = _view._bridge.find_children("*", "MeshInstance3D", true, false)
	var bmats := {}
	var plain := 0
	for mi: MeshInstance3D in bm:
		bmats[mi.get_active_material(0)] = true
		if _view._plain_look(mi.get_active_material(0)) != "":
			plain += 1
	print("bridge: %d parts (pieces, joints, vehicles), %d meshes (%d plain), %d materials" % [
		_view._bridge.get_child_count(), bm.size(), plain, bmats.size()])
	for k in counts:
		print("  %s: %d" % [k, counts[k]])
	for vp in _view.find_children("*", "SubViewport", true, false):
		var rid: RID = vp.get_viewport_rid()
		var info := []
		for t in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			for what in [RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]:
				info.append(RenderingServer.viewport_get_render_info(rid, t, what))
		print("  viewport %s %s: visible %d draws %dk triangles, shadow %d draws %dk triangles" % [vp.name, vp.size, info[0], info[1] / 1000, info[2], info[3] / 1000])
	return true


func _in_bridge(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p == _view._bridge:
			return true
		p = p.get_parent()
	return false
