extends Control

var record_mode := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	record_mode = Game.record_mode
	Game.record_mode = false
	
	var title := "Select Song"
	if record_mode:
		title = "Record a chart for..."
	var box := Game.make_screen(self, title)
	
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	
	var first: Button = null
	for song in Game.all_songs():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		
		row.add_child(Game.make_cover(song, 64))
		
		var text: String = song.title
		if song.get("artist", "") != "":
			text += "  -  " + song.artist
		if song.custom:
			text += "   [custom]"
		var btn := Game.make_button(text, _pick.bind(song))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(btn)
		if first == null:
			first = btn
			
	box.add_child(Game.make_button("Add your own song", _add_song))
	box.add_child(Game.make_button("Back", _back))
	if first != null:
		first.grab_focus()
		
func _pick(song: Dictionary) -> void:
	Game.current_song = song
	if record_mode:
		Game.start_recording(song)
	else:
		Game.goto("res://chart_select.tscn")
		
func _add_song() -> void:
	Game.pick_file(self, "*.mp3, *.ogg ; Audio files", _on_file_picked)
	
func _on_file_picked(path: String) -> void:
	Game. pending_import = path
	Game.goto("res://add_song.tscn")

func _back() -> void:
	Game.goto("res://menu.tscn")
	
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
