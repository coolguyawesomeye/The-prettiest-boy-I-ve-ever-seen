extends Control

var song: Dictionary
var list: VBoxContainer
var target_chart: Dictionary = {}
var delete_dialog: ConfirmationDialog
var rename_dialog: ConfirmationDialog
var rename_edit: LineEdit
var cover_holder: CenterContainer
var remove_dialog: ConfirmationDialog
var publish_dialog: ConfirmationDialog
var publish_option: OptionButton
var publish_label: Label
var status_label: Label
var theme_btn: Button
var mirror_btn: Button
var fade_btn: Button
var sd_btn: Button
var nf_btn: Button
var speed_btn: Button
var preview_player: AudioStreamPlayer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	song = Game.current_song
	
	Game.menu_stage = Game.song_stage(song)
	var box := Game.make_screen(self, song.title, 40)
	box.add_theme_constant_override("separation", 10)
	
	cover_holder = CenterContainer.new()
	box.add_child(cover_holder)
	_show_cover()
	
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780, 145)
	box.add_child(scroll)
	
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	
	status_label = Game.make_label("", 20, Color.YELLOW)
	box.add_child(status_label)
	box.add_child(Game.make_button("Record a new chart", func(): Game.start_recording(song)))
	
	var mods_row := HBoxContainer.new()
	mods_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mods_row.add_theme_constant_override("separation", 10)
	box.add_child(mods_row)
	
	mirror_btn = Game.make_button("", _toggle_mod.bind("mirror"))
	mirror_btn.custom_minimum_size = Vector2(175, 48)
	mods_row.add_child(mirror_btn)
	
	fade_btn = Game.make_button("", _toggle_mod.bind("fade"))
	fade_btn.custom_minimum_size = Vector2(165, 48)
	mods_row.add_child(fade_btn)
	
	sd_btn = Game.make_button("", _toggle_mod.bind("sd"))
	sd_btn.custom_minimum_size = Vector2(225, 48)
	mods_row.add_child(sd_btn)
	
	nf_btn = Game.make_button("", _toggle_mod.bind("nf"))
	nf_btn.custom_minimum_size = Vector2(180, 48)
	mods_row.add_child(nf_btn)
	_update_mod_buttons()
	
	var extras := HBoxContainer.new()
	extras.alignment = BoxContainer.ALIGNMENT_CENTER
	extras.add_theme_constant_override("separation", 12)
	box.add_child(extras)
	var cover_btn := Game.make_button("Set album cover", _pick_cover)
	cover_btn.custom_minimum_size.x = 175
	extras.add_child(cover_btn)
	theme_btn = Game.make_button("", _cycle_theme)
	theme_btn.custom_minimum_size.x = 240
	extras.add_child(theme_btn)
	_update_theme_btn()
	speed_btn = Game.make_button("", _cycle_speed)
	speed_btn.custom_minimum_size.x = 170
	extras.add_child(speed_btn)
	_update_speed_btn()
	if song.custom:
		var rm := Game.make_button("Remove song", _ask_remove)
		rm.custom_minimum_size.x = 160
		extras.add_child(rm)
		
	box.add_child(Game.make_button("Back", func(): Game.goto("res://song_select.tscn")))
	
	_make_dialogs()
	_refresh()
	_start_preview()
	
func _make_dialogs() -> void:
	delete_dialog = ConfirmationDialog.new()
	delete_dialog.title = "Delete chart"
	delete_dialog.ok_button_text = "Delete"
	delete_dialog.confirmed.connect(_do_delete)
	add_child(delete_dialog)
	
	rename_dialog = ConfirmationDialog.new()
	rename_dialog.title = "Rename chart"
	rename_dialog.ok_button_text = "Rename"
	rename_edit = LineEdit.new()
	rename_dialog.add_child(rename_edit)
	rename_dialog.register_text_enter(rename_edit)
	rename_dialog.confirmed.connect(_do_rename)
	add_child(rename_dialog)
	
	remove_dialog = ConfirmationDialog.new()
	remove_dialog.title = "Remove song"
	remove_dialog.ok_button_text = "Remove"
	remove_dialog.dialog_text = "Remove this song and all of its charts?\n This can't be undone."
	remove_dialog.confirmed.connect(_do_remove)
	add_child(remove_dialog)
	
	publish_dialog = ConfirmationDialog.new()
	publish_dialog.title = "Publish chart (editor only)"
	publish_dialog.ok_button_text = "Publish"
	var pub_box := VBoxContainer.new()
	publish_label = Label.new()
	pub_box.add_child(publish_label)
	publish_option = OptionButton.new()
	for d in Game.DIFFICULTIES:
		publish_option.add_item(d.name)
	pub_box.add_child(publish_option)
	publish_dialog.add_child(pub_box)
	publish_dialog.confirmed.connect(_do_publish)
	add_child(publish_dialog)
	
func _refresh() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
		
	var first: Button = null
	for chart in Game.charts_for(song):
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		list.add_child(row)
		
		var key := "%s:%s" % [song.id, chart.key]
		var text: String = chart.name
		if Game.best.has(key):
			text += "    (Best: %d  %s)" % [Game.best[key], Game.star_text(Game.stars.get(key,0))]
		var play := Game.make_button(text, Game.start_chart.bind(song, chart))
		play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		play.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(play)
		if first == null:
			first = play
			
		if chart.custom:
			var ren := Game.make_button("Rename", _ask_rename.bind(chart))
			ren.custom_minimum_size = Vector2(120, 56)
			row.add_child(ren)
			var del := Game.make_button("Delete", _ask_delete.bind(chart))
			del.custom_minimum_size = Vector2(120, 56)
			row.add_child(del)
			if Game.can_publish() and not song.custom:
				var pub := Game.make_button("Publish", _ask_publish.bind(chart))
				pub.custom_minimum_size = Vector2(120, 56)
				row.add_child(pub)
			
	if first != null and not Game.mobile_mode:
		first.grab_focus()
		
func _ask_delete(chart: Dictionary) -> void:
	target_chart = chart
	delete_dialog.dialog_text = "Delete \"%s\"?\n This can't be undone." % chart.name
	delete_dialog.popup_centered(Vector2i(420, 160))
	
func _do_delete() -> void:
	Game.delete_chart(target_chart, song)
	_refresh()
	
func _ask_rename(chart: Dictionary) -> void:
	target_chart = chart
	rename_edit.text = chart.name
	rename_dialog.popup_centered(Vector2i(420, 150))
	rename_edit.grab_focus()
	rename_edit.select_all()
	
func _do_rename() -> void:
	var new_name := rename_edit.text.strip_edges()
	if new_name != "":
		Game.rename_chart(target_chart.path, new_name)
		_refresh()
		
func _ask_publish(chart: Dictionary) -> void:
	target_chart = chart
	publish_label.text = "Ship \"%s\" as the premade chart for:" % chart.name
	publish_dialog.popup_centered(Vector2i(460, 150))
	
func _do_publish() -> void:
	var d: Dictionary = Game.DIFFICULTIES[publish_option.selected]
	if Game.publish_chart(song, target_chart, d.key):
		status_label.text = "Published as %s. Restart the game to see it." % d.name
	else:
		status_label.text = "Publish failed."

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		Game.goto("res://song_select.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Game.goto("res://song_select.tscn")
		
func _show_cover() -> void:
	for c in cover_holder.get_children():
		c.queue_free()
	cover_holder.add_child(Game.make_cover(song, 90))

func _pick_cover() -> void:
	Game.pick_file(self, "*.png, *.jpg, *.jpeg, *.webp ; Images", _on_cover_picked)
	
func _on_cover_picked(path: String) -> void:
	var img := Image.load_from_file(path)
	if img == null:
		return
	Game.save_cover(song, img)
	_show_cover()

func _cycle_theme() -> void:
	var cur := Game.song_stage(song)
	var idx := Game.STAGES_LIST.find(cur)
	var next: String = Game.STAGES_LIST[(idx + 1) % Game.STAGES_LIST.size()]
	Game.set_song_stage(song, next)
	Game.menu_stage = next
	var bg := get_node_or_null("MenuBg")
	if bg != null:
		bg.set("stage", next)
	_update_theme_btn()
	
func _update_theme_btn() -> void:
	var cur := Game.song_stage(song)
	theme_btn.text = "Theme: " + Game.STAGE_NAMES.get(cur, cur.capitalize())
	
func _toggle_mod(which: String) -> void:
	match which:
		"mirror":
			Game.mod_mirror = not Game.mod_mirror
		"fade":
			Game.mod_fade = not Game.mod_fade
		"sd":
			Game.mod_sudden_death = not Game.mod_sudden_death
			if Game.mod_sudden_death:
				Game.mod_no_fail = false
		"nf":
			Game.mod_no_fail = not Game.mod_no_fail
			if Game.mod_no_fail:
				Game.mod_sudden_death = false
	_update_mod_buttons()
	
func _update_mod_buttons() -> void:
	mirror_btn.text = "Mirror: " + ("ON" if Game.mod_mirror else "OFF")
	fade_btn.text = "Fade: " + ("ON" if Game.mod_fade else "OFF")
	sd_btn.text = "Sudden Death: " + ("ON" if Game.mod_sudden_death else "OFF")
	nf_btn.text = "No Fail: " + ("ON" if Game.mod_no_fail else "OFF")
	
func _cycle_speed() -> void:
	var idx := Game.SPEEDS.find(Game.play_speed)
	Game.play_speed = Game.SPEEDS[(idx + 1) % Game.SPEEDS.size()]
	if preview_player != null:
		preview_player.pitch_scale = Game.play_speed
	_update_speed_btn()
	
func _update_speed_btn() -> void:
	speed_btn.text = "Speed: %.2fx" % Game.play_speed
	
func _start_preview() -> void:
	Game._fade_music(false)
	var stream := Game.load_stream(song.audio)
	if stream == null:
		return
	preview_player = AudioStreamPlayer.new()
	preview_player.stream = stream
	preview_player.volume_db = -40.0
	preview_player.pitch_scale = Game.play_speed
	add_child(preview_player)
	var start_at := stream.get_length() * 0.25
	preview_player.play(start_at)
	var tw := create_tween()
	tw.tween_property(preview_player, "volume_db", Game.MUSIC_DB, 0.8)

func _ask_remove() -> void:
	remove_dialog.popup_centered(Vector2i(440, 160))
	
func _do_remove() -> void:
	Game.delete_song(song)
	Game.goto("res://song_select.tscn")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
