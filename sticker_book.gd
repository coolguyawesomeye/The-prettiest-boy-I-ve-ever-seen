extends Control

const STICKERS := preload("res://stickers.gd")

class StickerBadge extends Control:
	var sticker_id := ""
	var unlocked := false
	var t := 0.0
	
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		
	func _draw() -> void:
		STICKERS.draw_sticker(self, sticker_id, size * 0.5, minf(size.x, size.y) * 0.45, unlocked, t)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := Game.make_screen(self, "Sticker Book", 42)
	box.add_theme_constant_override("separation", 10)
	var count: int = Game.unlocked_stickers.size()
	box.add_child(Game.make_label("%d / %d collected" % [count, STICKERS.ORDER.size()], 22, Game.CREAM))
	
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	box.add_child(grid)
	
	for id in STICKERS.ORDER:
		var info: Dictionary = STICKERS.INFO[id]
		var unlocked: bool = Game.unlocked_stickers.has(id)
		
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(210, 134)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.14, 0.07, 0.24, 0.85) if unlocked else Color(0.08, 0.04, 0.14, 0.7)
		sb.border_color = Color("ffd166") if unlocked else Color(1, 1, 1, 0.2)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(16)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", sb)
		grid.add_child(card)
		
		var inner := VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 6)
		card.add_child(inner)
		
		var badge := StickerBadge.new()
		badge.sticker_id = id
		badge.unlocked = unlocked
		badge.custom_minimum_size = Vector2(70, 70)
		inner.add_child(badge)
		
		var title: String = str(info["name"]) if unlocked else "???"
		var title_lbl := Game.make_label(title, 18, Color("ffd166") if unlocked else Color(1, 1, 1, 0.45))
		inner.add_child(title_lbl)
		
		var hint := Game.make_label(info["hint"], 13, Color(1, 1, 1, 0.72) if unlocked else Color(1, 1, 1, 0.4))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size = Vector2(180, 0)
		inner.add_child(hint)
		
	var back := Game.make_button("Back", func(): Game.goto("res://menu.tscn"))
	box.add_child(back)
	if not Game.mobile_mode:
		back.grab_focus()
	
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		Game.goto("res://menu.tscn")
	
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Game.goto("res://menu.tscn")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
