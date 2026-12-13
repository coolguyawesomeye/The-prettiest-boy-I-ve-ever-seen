extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := Game.make_screen(self, "Credits", 48)
	
	box.add_child(Game.make_label("Made by unc, for J", 30, Color("ffd166")))
	box.add_child(Game.make_label(
		"This is truly one of the games.\nDecember 27th",
		22, Color(1, 1, 1, 0.88)))
		
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	box.add_child(spacer)
	
	box.add_child(Game.make_label(
		"Built with Godot",
		18, Color(1, 1, 1, 0.55)))
		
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
