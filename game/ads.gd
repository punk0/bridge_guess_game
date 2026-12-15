extends RefCounted
## Rewarded ads for replays (docs/rules.md, sections 5 and 6). No ad network
## is built in yet, so a stand-in plays instead: a full-screen card that
## counts down 5 seconds like a real rewarded ad, then a close button; the
## reward is granted when it closes after the count (closing early gives
## nothing, as a real ad would). The replay code only asks whether the reward
## was confirmed, so a purchase that stands in for the ad can be added here
## later, and a network's real ad can replace `_StandIn`.

const UI := preload("res://game/ui_kit.gd")
const LENGTH := 5.0


## Whether an ad can be shown now.
static func available() -> bool:
	return true


## Shows a rewarded ad, then calls `done` with whether the reward was
## confirmed.
static func show_rewarded(done: Callable) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		done.call(false)
		return
	var ad := _StandIn.new()
	ad.done = done
	tree.root.add_child(ad)


## The stand-in ad: a dark screen, a "sponsored" card, a countdown, then ✕.
class _StandIn extends CanvasLayer:
	var done: Callable
	var _left := LENGTH
	var _count: Label
	var _close: Button
	var _bar: ColorRect
	var _bar_back: ColorRect

	func _ready() -> void:
		layer = 100
		var dim := ColorRect.new()
		dim.color = Color("101418")
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(dim)
		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_CENTER)
		box.grow_horizontal = Control.GROW_DIRECTION_BOTH
		box.grow_vertical = Control.GROW_DIRECTION_BOTH
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 18)
		dim.add_child(box)
		var tag := UI.label("AD", 22, UI.GOLD, true)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(tag)
		var t := UI.label("Your ad here", 44, Color.WHITE, true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(t)
		var sub := UI.label("A stand-in until the ad network is in. Watch to the end for your replay.", 18, UI.PAPER_SOFT)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.custom_minimum_size = Vector2(300, 0)
		box.add_child(sub)
		_bar_back = ColorRect.new()
		_bar_back.color = Color(1, 1, 1, 0.15)
		_bar_back.custom_minimum_size = Vector2(280, 8)
		_bar_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(_bar_back)
		_bar = ColorRect.new()
		_bar.color = UI.GOLD
		_bar.size = Vector2(0, 8)
		_bar_back.add_child(_bar)
		# Top right: the seconds left, then the close button.
		_count = UI.label("", 24, Color.WHITE, true)
		_count.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_count.position = Vector2(-150, 60)
		_count.size = Vector2(120, 40)
		_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		dim.add_child(_count)
		_close = Button.new()
		_close.text = "✕"
		_close.flat = true
		_close.add_theme_font_size_override("font_size", 40)
		_close.add_theme_color_override("font_color", Color.WHITE)
		_close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_close.position = Vector2(-110, 40)
		_close.size = Vector2(80, 80)
		_close.pressed.connect(_finish.bind(true))
		_close.visible = false
		dim.add_child(_close)

	func _process(delta: float) -> void:
		if _left <= 0.0:
			return
		_left = maxf(0.0, _left - delta)
		_count.text = "%d" % ceili(_left)
		_bar.size.x = _bar_back.size.x * (1.0 - _left / LENGTH)
		if _left <= 0.0:
			_count.visible = false
			_close.visible = true

	func _finish(granted: bool) -> void:
		queue_free()
		done.call(granted)
