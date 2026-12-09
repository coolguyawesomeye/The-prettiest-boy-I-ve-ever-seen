extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var box := Game.make_screen(self, "Select Song")
	
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 340)
	box.add_child(scroll)
	
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	
	var first: Button = null
	for song in Game.all_songs():
		var text: String = song.title
		if song.get("artist", "") != "":
			text += "  -  " + song.artist
		if song.custom:
			text += "   [custom]"
		var btn := Game.make_button(text, _pick.bind(song))
		btn.custom_minimum_size.x = 660
		list.add_child(btn)
		if first == null:
			first = btn
			
	box.add_child(Game.make_button("Back", func(): Game.goto("res://menu.tscn")))
	if first != null:
		first.grab_focus()
		
func _pick(song: Dictionary) -> void:
	Game.current_song = song
	Game.goto("res://chart_select.tscn")
	
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Game.goto("res://menu.tscn")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
