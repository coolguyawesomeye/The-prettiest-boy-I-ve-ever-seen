extends Control

var volume_label: Label
var offset_label: Label
var healthbar_btn: Button
var guitar_btn: Button
var mode_btn: Button

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var box := Game.make_screen(self, "Settings")
	
	volume_label = Game.make_label("", 28, Color.WHITE)
	box.add_child(volume_label)
	
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Game.volume
	slider.custom_minimum_size = Vector2(360, 30)
	slider.value_changed.connect(_on_volume_changed)
	box.add_child(slider)
	_on_volume_changed(Game.volume)
	
	offset_label = Game.make_label("", 28, Color.WHITE)
	box.add_child(offset_label)
	
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box. add_child(row)
	
	var minus := Game.make_button("-5 ms", _change_offset.bind(-5))
	minus.custom_minimum_size = Vector2(170, 56)
	row.add_child(minus)
	
	var plus := Game.make_button("+5 ms", _change_offset.bind(5))
	plus.custom_minimum_size = Vector2(170, 56)
	row.add_child(plus)
	_change_offset(0)
	
	box.add_child(Game.make_label("Hits showing LATE? Raise the offset. \nShowing EARLY? Lower it.", 20, Color(1, 1, 1, 0.6)))
	
	healthbar_btn = Game.make_button("", _toggle_healthbar)
	box.add_child(healthbar_btn)
	_update_healthbar_btn()
	
	guitar_btn = Game.make_button("", _toggle_guitar)
	box.add_child(guitar_btn)
	_update_guitar_btn()
	
	mode_btn = Game.make_button("", _toggle_mode)
	box.add_child(mode_btn)
	_update_mode_btn()
	
	var back := Game.make_button("Back", _back)
	box.add_child(back)
	if not Game.mobile_mode:
		back.grab_focus()


func _on_volume_changed(value: float) -> void:
	Game.volume = value
	Game.apply_volume()
	volume_label.text = "Volume: %d%%" % int (value * 100)
	
func _change_offset(amount: int) -> void:
	Game.offset_ms = clampi(Game.offset_ms + amount, -300, 300)
	offset_label.text = "Audio offset: %d ms" % Game.offset_ms
	
func _toggle_healthbar() -> void:
	Game.healthbar_enabled = not Game.healthbar_enabled
	_update_healthbar_btn()
	
func _update_healthbar_btn() -> void:
	healthbar_btn.text = "Healthbar: " + ("ON" if Game.healthbar_enabled else "OFF")
	
func _toggle_guitar() -> void:
	Game.guitar_sfx = not Game.guitar_sfx
	_update_guitar_btn()
	
func _update_guitar_btn() -> void:
	guitar_btn.text = "Guitar sounds: " + ("ON" if Game.guitar_sfx else "OFF")
	
func _toggle_mode() -> void:
	Game.mobile_mode = not Game.mobile_mode
	_update_mode_btn()
	
func _update_mode_btn() -> void:
	mode_btn.text = "Device UI: " + ("Mobile" if Game.mobile_mode else "Computer")
	
func _back() -> void:
	Game.save_settings()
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
