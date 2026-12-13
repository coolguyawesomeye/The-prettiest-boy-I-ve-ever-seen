extends Control

var volume_label: Label
var offset_label: Label
var healthbar_btn: Button
var guitar_btn: Button
var cal_btn: Button
var calibrator: CalibratorPad
var mode_btn: Button

class CalibratorPad extends Control:
	const BEAT_SEC := 0.5
	const TARGET_TAPS := 8
	var active := false
	var timer := 0.0
	var last_beat := -1
	var tap_flash := 0.0
	var samples := []
	var tick_sfx: AudioStreamPlayer
	var on_done: Callable
	
	func _ready() -> void:
		tick_sfx = AudioStreamPlayer.new()
		tick_sfx.stream = load("res://hit.wav")
		tick_sfx.volume_db = 0.0
		add_child(tick_sfx)
		
	func start() -> void:
		active = true
		visible = true
		timer = 0.0
		last_beat = -1
		tap_flash = 0.0
		samples.clear()
		if Game.music_player != null:
			Game.music_player.stream_paused = true
		queue_redraw()
		
	func stop() -> void:
		if not active:
			return
		active = false
		visible = false
		if Game.music_player != null:
			Game.music_player.stream_paused = false
		queue_redraw()
		
	func _process(delta: float) -> void:
		if not active:
			return
		timer += delta
		tap_flash = maxf(tap_flash - delta * 4.0, 0.0)
		var beat_idx := int(floor(timer / BEAT_SEC))
		if beat_idx > last_beat:
			last_beat = beat_idx
			tick_sfx.play()
		queue_redraw()
		
	func record_tap() -> void:
		if not active:
			return
		tap_flash = 1.0
		var phase := fposmod(timer, BEAT_SEC)
		if phase > BEAT_SEC * 0.5:
			phase -= BEAT_SEC
		var err_ms := phase * 1000.0
		if absf(err_ms) <= 250.0:
			samples.append(err_ms)
		if samples.size() >= TARGET_TAPS:
			var total := 0.0
			for s in samples:
				total += s
			var avg := int(round(total / samples.size()))
			stop()
			if on_done.is_valid():
				on_done.call(avg)
		queue_redraw()
		
	func _gui_input(event: InputEvent) -> void:
		if not active:
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			record_tap()
			accept_event()
		elif event is InputEventScreenTouch and event.pressed:
			record_tap()
			accept_event()
			
	func _draw() -> void:
		if not active:
			return
		var center := size * 0.5
		var phase := fposmod(timer, BEAT_SEC) / BEAT_SEC
		var ring_r := lerpf(46.0, 20.0, phase)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.06, 0.22, 0.9))
		draw_rect(Rect2(Vector2.ZERO, size), Color("ffd166"), false, 2.0)
		draw_circle(center - Vector2(150, 0), 18.0, Color(1, 1, 1, 0.12 + tap_flash * 0.6))
		draw_arc(center - Vector2(150, 0), ring_r, 0.0, TAU, 32, Color("4cc9f0"), 3.0)
		var font := ThemeDB.fallback_font
		var prompt := "Tap here or press SPACE (%d / %d)" % [samples.size(), TARGET_TAPS]
		draw_string(font, Vector2(120, center.y + 8), prompt, HORIZONTAL_ALIGNMENT_LEFT, size.x - 130, 22, Color("fff4e0"))

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var box := Game.make_screen(self, "Settings")
	box.add_theme_constant_override("separation", 10)
	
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
	
	cal_btn = Game.make_button("Calibrate Offset", _toggle_calibrator)
	box.add_child(cal_btn)
	
	calibrator = CalibratorPad.new()
	calibrator.custom_minimum_size = Vector2(460, 84)
	calibrator.visible = false
	calibrator.on_done = _on_calibrated
	box.add_child(calibrator)
	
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
	
func _set_cal_ui(calibrating: bool) -> void:
	healthbar_btn.visible = not calibrating
	guitar_btn.visible = not calibrating
	mode_btn.visible = not calibrating
	cal_btn.text = "Cancel Calibration" if calibrating else "Calibrate Offset"
	
func _toggle_calibrator() -> void:
	if calibrator.active:
		calibrator.stop()
		_set_cal_ui(false)
	else:
		calibrator.start()
		_set_cal_ui(true)
		
func _on_calibrated(avg_ms: int) -> void:
	Game.offset_ms = clampi(avg_ms, -300, 300)
	_change_offset(0)
	_set_cal_ui(false)
	
func _back() -> void:
	if calibrator != null:
		calibrator.stop()
	Game.save_settings()
	Game.goto("res://menu.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()

func _input(event: InputEvent) -> void:
	if calibrator != null and calibrator.active and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		calibrator.record_tap()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
