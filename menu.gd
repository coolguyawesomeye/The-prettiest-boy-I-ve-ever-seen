extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var box := Game.make_screen(self, ProjectSettings.get_setting("application/config/name"), 48)
	
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	box.add_child(spacer)
	
	var play := Game.make_button("Play", func(): Game.goto("res://level_select.tscn"))
	box.add_child(play)
	box.add_child(Game.make_button("Settings", func(): Game.goto("res://settings.tscn")))
	box.add_child(Game.make_button("Quit", func(): get_tree().quit()))
	play.grab_focus()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
