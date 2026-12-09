extends Control

var song: Dictionary
var list: VBoxContainer
var target_chart: Dictionary = {}
var delete_dialog: ConfirmationDialog
var rename_dialog: ConfirmationDialog
var rename_edit: LineEdit

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	song = Game.current_song
	
	var box := Game.make_screen(self, song.title, 44)
	
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780, 340)
	box.add_child(scroll)
	
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	
	box.add_child(Game.make_button("Record a new chart", func(): Game.start_recording(song)))
	box.add_child(Game.make_button("Back", func(): Game.goto("res://song_select.tscn")))
	
	_make_dialogs()
	_refresh()
	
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
			
	if first != null:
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
		
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Game.goto("res://song_select.tscn")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
