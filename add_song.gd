extends Control

const AudioTags := preload("res://audio_tags.gd")

var path := ""
var cover: Image = null
var new_song := {}
var title_edit: LineEdit
var artist_edit: LineEdit
var bpm_edit: SpinBox
var cover_holder: CenterContainer
var stage_option: OptionButton
var cover_status: Label
var error_label: Label
var ask_dialog: ConfirmationDialog

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	path = Game.pending_import
	if path == "":
		Game.goto("res://menu.tscn")
		return
		
	var tags : Dictionary = AudioTags.read_tags(path)
		
	var title: String = tags["title"]
	if title == "":
		title = path.get_file().get_basename()
	cover = tags["cover"]
	
	var box := Game.make_screen(self, "Add a song", 44)
	box.add_child(Game.make_label(path.get_file(), 18, Color(1, 1, 1, 0.6)))
	
	title_edit = _make_edit(title)
	box.add_child(_row("Title", title_edit))
	
	artist_edit = _make_edit(tags["artist"])
	box.add_child(_row("Artist", artist_edit))
	
	bpm_edit = SpinBox.new()
	bpm_edit.min_value = 40
	bpm_edit.max_value = 300
	bpm_edit.step = 0.1
	bpm_edit.value = tags["bpm"] if tags["bpm"] > 0.0 else 120.0
	box.add_child(_row("BPM", bpm_edit))
	
	stage_option = OptionButton.new()
	for s in Game.STAGES_LIST:
		stage_option.add_item(Game.STAGE_NAMES[s])
	stage_option.item_selected.connect(_on_stage_selected)
	box.add_child(_row("Theme", stage_option))
	
	var cover_row := HBoxContainer.new()
	cover_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cover_row.add_theme_constant_override("separation", 16)
	box.add_child(cover_row)
	
	cover_holder = CenterContainer.new()
	cover_row.add_child(cover_holder)
	
	var cover_side := VBoxContainer.new()
	cover_side.alignment = BoxContainer.ALIGNMENT_CENTER
	cover_row.add_child(cover_side)
	var choose := Game.make_button("Choose cover image", _pick_cover)
	choose.custom_minimum_size.x = 280
	cover_side.add_child(choose)
	cover_status = Game.make_label("", 18, Color(1, 1, 1, 0.6))
	cover_side.add_child(cover_status)
	_refresh_cover()
	
	error_label = Game.make_label("", 18, Color("ff4d6d"))
	box.add_child(error_label)
	
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	var add := Game.make_button("Add song", _add)
	add.custom_minimum_size.x = 250
	buttons.add_child(add)
	var cancel := Game.make_button("Cancel", _cancel)
	cancel.custom_minimum_size.x = 250
	buttons.add_child(cancel)
	
	ask_dialog = ConfirmationDialog.new()
	ask_dialog.title = "Song added"
	ask_dialog.ok_button_text = "Make a chart"
	ask_dialog.cancel_button_text = "Not now"
	ask_dialog.confirmed.connect(_make_chart)
	ask_dialog.canceled.connect(_not_now)
	add_child(ask_dialog)
	
	if not Game.mobile_mode:
		title_edit.grab_focus()
		title_edit.select_all()
	
func _make_edit(text: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = text
	edit.add_theme_font_size_override("font_size", 22)
	return edit
	
func _row(label_text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var label := Game.make_label(label_text, 22, Color(1, 1, 1, 0.8))
	label.custom_minimum_size = Vector2(90, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(label)
	control.custom_minimum_size = Vector2(380, 44)
	row.add_child(control)
	return row
	
func _refresh_cover() -> void:
	for c in cover_holder.get_children():
		c.queue_free()
	if cover != null:
		var rect := TextureRect.new()
		rect.texture = ImageTexture.create_from_image(cover)
		rect.custom_minimum_size = Vector2(100, 100)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		cover_holder.add_child(rect)
		cover_status.text = "Cover ready"
	else:
		var blank := ColorRect.new()
		blank.color = Color("2b2f8f")
		blank.custom_minimum_size = Vector2(100, 100)
		cover_holder.add_child(blank)
		cover_status.text = "No cover found in this file"
		
func _pick_cover() -> void:
	Game.pick_file(self, "*.png, *.jpg, *.jpeg, *.webp ; Images", _on_cover_picked)
	
func _on_cover_picked(p: String) -> void:
	var img := Image.load_from_file(p)
	if img == null:
		error_label.text = "Could not read that image."
		return
	error_label.text=""
	cover = img
	_refresh_cover()
	
func _add() -> void:
	var title := title_edit.text.strip_edges()
	if title == "":
		title = path.get_file().get_basename()
	var stage_key: String = Game.STAGES_LIST[stage_option.selected]
	new_song = Game.add_custom_song(path, title, artist_edit.text.strip_edges(), bpm_edit.value, cover, stage_key)
	if new_song.is_empty():
		error_label.text = "Could not copy the song file."
		return
	Game.pending_import = ""
	ask_dialog.dialog_text = "\"%s\" was added! \n Make a chart for it now?" % title
	ask_dialog.popup_centered(Vector2i(460, 170))
	
func _on_stage_selected(idx: int) -> void:
	var s: String = Game.STAGES_LIST[idx]
	Game.menu_stage = s
	var bg := get_node_or_null("MenuBg")
	if bg != null:
		bg.set("stage", s)
	
func _make_chart() -> void:
	Game.start_recording(new_song)
	
func _not_now() -> void:
	Game.goto("res://song_select.tscn")
	
func _cancel() -> void:
	Game.pending_import = ""
	Game.goto("res://song_select.tscn")
	
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not ask_dialog.visible:
		_cancel()
	
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not ask_dialog.visible:
		_cancel()
	# Called when the node enters the scene tree for the first time.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
