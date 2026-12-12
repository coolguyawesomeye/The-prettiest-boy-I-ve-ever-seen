extends Control

var ask_dialog: ConfirmationDialog

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not Game.mode_chosen:
		_show_device_picker()
	else:
		_build_menu()
		
func _show_device_picker() -> void:
	var box := Game.make_screen(self, ProjectSettings.get_setting("application/config/name"), 44)
	box.add_child(Game.make_label("Choose your device", 24, Color(1, 1, 1, 0.85)))
	
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	
	var pc_btn := Game.make_button("Computer\n(Keyboard)", _pick_device.bind(false))
	pc_btn.custom_minimum_size = Vector2(240, 110)
	row.add_child(pc_btn)
	
	var mob_btn := Game.make_button("Mobile\n(Touchscreen)", _pick_device.bind(true))
	mob_btn.custom_minimum_size = Vector2(240, 110)
	row.add_child(mob_btn)
	
	if Game.mobile_mode:
		mob_btn.grab_focus()
	else:
		pc_btn.grab_focus()
		
func _pick_device(mobile: bool) -> void:
	Game.mobile_mode = mobile
	Game.mode_chosen = true
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_build_menu()

func _build_menu() -> void:
	var box := Game.make_screen(self, ProjectSettings.get_setting("application/config/name"), 48)
	
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14 if Game.mobile_mode else 30)
	box.add_child(spacer)
	
	var play := Game.make_button("Play", func(): Game.goto("res://song_select.tscn"))
	box.add_child(play)
	box.add_child(Game.make_button("Create a chart", _ask_custom))
	box.add_child(Game.make_button("Stickers", func(): Game.goto("res://sticker_book.tscn")))
	box.add_child(Game.make_button("Settings", func(): Game.goto("res://settings.tscn")))
	box.add_child(Game.make_button("Credits", func(): Game.goto("res://credits.tscn")))
	box.add_child(Game.make_button("Quit", func(): get_tree().quit()))
	box.add_child(Game.make_label("made by unc, for J", 15, Color(1, 1, 1, 0.38)))
	if not Game.mobile_mode:
		play.grab_focus()
	
	ask_dialog = ConfirmationDialog.new()
	ask_dialog.title = "Create a chart"
	ask_dialog.dialog_text = "Is this chart for a custom song\n(one that isnt in the game yet)?"
	ask_dialog.ok_button_text = "Yes, import a song"
	ask_dialog.cancel_button_text = "Cancel"
	ask_dialog.add_button("No, pick from the library", false, "library")
	ask_dialog.confirmed.connect(_import_song)
	ask_dialog.custom_action.connect(_on_dialog_action)
	add_child(ask_dialog)

func _ask_custom() -> void:
	ask_dialog.popup_centered(Vector2i(520, 170))

func _import_song() -> void:
	Game.pick_file(self, "*.mp3, *.ogg, *.flac ; Audio files", _on_file_picked)
	
func _on_file_picked(path: String) -> void:
	Game.pending_import = path
	Game.goto("res://add_song.tscn")
	
func _on_dialog_action(action: StringName) -> void:
	if action == "library":
		Game.record_mode = true
		Game.goto("res://song_select.tscn")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
