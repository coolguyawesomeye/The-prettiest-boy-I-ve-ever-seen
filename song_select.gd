extends Control

var record_mode := false
var list: VBoxContainer
var search: LineEdit
var count_label: Label

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	record_mode = Game.record_mode
	Game.record_mode = false
	
	var title := "Select Song"
	if record_mode:
		title = "Record a chart for..."
	var box := Game.make_screen(self, title)
	
	search = LineEdit.new()
	search.placeholder_text = "Search songs..."
	search.clear_button_enabled = true
	search.custom_minimum_size = Vector2(760, 44)
	search.text_changed.connect(_on_search_changed)
	box.add_child(search)
	
	count_label = Game.make_label("", 20, Game.CREAM)
	box.add_child(count_label)
	
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	
	#var first: Button = null
	#for song in Game.all_songs():
	#	var row := HBoxContainer.new()
	#	row.add_theme_constant_override("separation", 12)
	#	list.add_child(row)
	#	
	#	row.add_child(Game.make_cover(song, 64))
	#	
	#	var text: String = song.title
	#	if song.get("artist", "") != "":
	#		text += "  -  " + song.artist
	#	if song.custom:
	#		text += "   [custom]"
	#	var btn := Game.make_button(text, _pick.bind(song))
	#	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#	row.add_child(btn)
	#	if first == null:
	#		first = btn
	var first := _fill_list("")
			
	box.add_child(Game.make_button("Add your own song", _add_song))
	box.add_child(Game.make_button("Back", _back))
	if first != null and not Game.mobile_mode:
		first.grab_focus()
		
func _on_search_changed(text: String) -> void:
	_fill_list(text)
	
func _fill_list(filter: String) -> Button:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var f := filter.strip_edges().to_lower()
	var first: Button = null
	var shown := 0
	for song in Game.all_songs():
		var hay: String = (str(song.title) + " " + str(song.get("artist", ""))).to_lower()
		if f != "" and not hay.contains(f):
			continue
		shown += 1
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
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(btn)
		if first == null:
			first = btn
	if shown == 0:
		list.add_child(Game.make_label("No songs match that.", 24, Game.CREAM))
	count_label.text = "%d song%s" % [shown, "" if shown == 1 else "s"]
	return first
		
func _pick(song: Dictionary) -> void:
	Game.current_song = song
	if record_mode:
		Game.start_recording(song)
	else:
		Game.goto("res://chart_select.tscn")
		
func _add_song() -> void:
	Game.pick_file(self, "*.mp3, *.ogg, *.flac ; Audio files", _on_file_picked)
	
func _on_file_picked(path: String) -> void:
	Game.pending_import = path
	Game.goto("res://add_song.tscn")

func _back() -> void:
	Game.goto("res://menu.tscn")
	
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
