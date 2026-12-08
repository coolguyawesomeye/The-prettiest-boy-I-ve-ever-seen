extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var box :=Game.make_screen(self, "Select Level")
	
	var first: Button = null
	for i in Game.levels.size():
		var lvl:Dictionary = Game.levels[i]
		var text := "%s - %s" % [lvl.name, lvl.desc]
		if Game.best.has(i):
			text += "    (Best: %d %s)" % [Game.best[i], Game.star_text(Game.stars.get(i, 0))]
		var btn := Game.make_button(text, Game.start_level.bind(i))
		btn.custom_minimum_size.x = 640
		box.add_child(btn)
		if first == null:
			first = btn
	
	box.add_child(Game.make_button("Record a chart", Game.start_recording))
	box.add_child(Game.make_button("Back", func(): Game.goto("res://menu.tscn")))
	first.grab_focus()
	
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Game.goto("res://menu.tscn")
