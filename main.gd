extends Node2D

const LEFT_X := 440
const LANE_W := 100
const JUDGE_Y := 620
const CELL := 22
const HOLD_BEATS := 0.5
const HOLD_SLACK := 0.25
const HOLD_POINTS := 100
const MAX_HEALTH := 100.0
const REC_SNAP := 0.25
const SPIN_DISTANCE := 150.0

const PERFECT_WINDOW := 0.07
const GOOD_WINDOWS := 0.12
const BAD_WINDOW := 0.18

const JUDGEMENTS = {
	"PERFECT": {"points": 300, "acc": 1.0, "health": 2.0, "color": Color("4cc9f0")},
	"GOOD": {"points": 200, "acc": 0.7, "health": 1.0, "color": Color("06d6a0")},
	"BAD": {"points": 50, "acc": 0.3, "health": -5.0, "color": Color("ff9f1c")},
	"MISS": {"points": 0, "acc": 0.0, "health": -8.0, "color": Color("ff4d6d")},
	"DROPPED": {"points": 0, "acc": 0.0, "health": -8.0, "color": Color("ff4d6d")},
}

var score := 0
var combo := 0
var max_combo := 0
var flash := [0.0, 0.0, 0.0, 0.0]
var counts := {"PERFECT": 0, "GOOD": 0, "BAD": 0, "MISS": 0}
var last_judgement := ""
var judgement_timer := 0.0
var health := MAX_HEALTH
var pulse := 0.0
var pulse_combo := 0
var recording := false
var rec_notes := []
var rec_down := {}
var name_edit: LineEdit = null

const LANE_COLORS = [
	Color("ff4d6d"),
	Color("ffd166"),
	Color("06d6a0"),
	Color("4cc9f0"),
]

const SHAPES = [
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
]

var notes = [
	[],
	[],
	[],
	[]
]
var total_notes := 0
var judged := 0
var bpm := 120.0
var px_per_beat := 100.0
var finished := false
var overlay: CanvasLayer = null
var hit_sound: AudioStreamPlayer
var resuming := false
var effects := []
var ghosts := []
var timing_text := ""
var countdown_text := ""
var miss_sound: AudioStreamPlayer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Conductor.process_mode = Node.PROCESS_MODE_PAUSABLE
	
	var lvl: Dictionary = Game.level()
	bpm = lvl.bpm
	px_per_beat = lvl.px_per_beat
	
	var stream = Game.load_stream(lvl.audio)
	$Conductor.stream = stream
	$Conductor.bpm = bpm
	
	var end_beat: float = stream.get_length() * bpm / 60.0 - 4.0
	recording = Game.recording
	if recording:
		pass
	elif lvl.has("chart"):
		notes = Game.load_chart(lvl.chart)
	else:
		notes = Game.generate_notes(lvl, end_beat)
	for lane in notes:
		total_notes += lane.size()
		
	hit_sound = _make_sfx("res://hit.wav")
	miss_sound = _make_sfx("res://miss.wav")
	
	
	$Conductor.play()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if get_tree().paused:
		return
		
	if recording:
		_process_recording(delta)
		return
		
	queue_redraw()
	judgement_timer = maxf(judgement_timer - delta, 0.0)
	pulse = maxf(pulse - delta * 2.0, 0.0)
	
	for e in effects:
		e["t"] += delta
	effects =effects.filter(func(e): return e["t"] < 0.3)
	
	ghosts = ghosts.filter(func(g): return g["note"].beat + g["note"].len >= $Conductor.beat)
	
	var miss_beats := BAD_WINDOW * bpm / 60.0
	for i in 4:
		flash[i] = max(flash[i] - delta * 4.0, 0.0)
		
		var lane = notes[i]
		_update_hold(i)
		while not lane.is_empty() and lane[0].state == "wait" and lane[0].beat < $Conductor.beat - miss_beats:
			var n = lane.pop_front()
			timing_text = ""
			_register("MISS", i)
			if n.len > 0.0:
				ghosts.append({"lane": i, "note": n})
				
	if not finished and (notes.all(func(l): return l.is_empty()) or not $Conductor.playing):
		_finish()

func _make_sfx(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = 6.0
	add_child(p)
	return p


func _register(tier: String, lane: int) -> void:
	var j: Dictionary = JUDGEMENTS[tier]
	counts[tier] += 1
	judged += 1
	last_judgement = tier
	judgement_timer = 0.6
	
	if tier == "MISS" or tier == "BAD":
		combo = 0
		miss_sound.play()
	else:
		combo += 1
		max_combo = maxi(max_combo, combo)
		if combo % 10 == 0:
			pulse = 1.0
			pulse_combo = combo
		flash[lane] = 1.0
		hit_sound.play()
		effects.append({"lane": lane, "t": 0.0})
	
	var multiplier := 1.0 + mini(combo, 40) * 0.025
	score += int(j.points * multiplier)
	_change_health(j.health)
	
func _accuracy() -> float:
	if total_notes == 0:
		return 0.0
	var sum := 0.0
	for tier in counts:
		sum += float(counts[tier]) * JUDGEMENTS[tier].acc
	return sum / total_notes * 100.0
		
func _accuracy_so_far() -> float:
	if judged == 0:
		return 100.0
	var sum := 0.0
	for tier in counts:
		sum += float(counts[tier]) * JUDGEMENTS[tier].acc
	return sum / judged * 100.0
		
func _rank(acc: float) -> String:
		if acc >= 95.0:
			return "S"
		elif acc >= 90.0:
			return "A"
		elif acc >= 80.0:
			return "B"
		elif acc >= 70.0:
			return "C"
		return "D"

func _draw_piece(lane: int, y: float, dim: bool = false, spin: bool = true) -> void:
	var cells = SHAPES[lane]
	var color: Color = LANE_COLORS[lane]
	if dim:
		color = color.darkened(0.6)
	
	var w = 0
	var h = 0
	for c in cells:
		w = max(w, c.x + 1)
		h = max(h, c.y + 1)
		
	#var origin = Vector2(
	#	LEFT_X + LANE_W * lane + LANE_W / 2.0 - w * CELL / 2.0,
	#	y - h * CELL / 2.0
	#)
	
	var center := Vector2(LEFT_X + LANE_W * lane + LANE_W / 2.0, y)
	var turns := 0
	if spin:
		turns = posmod(int(floor(maxf(JUDGE_Y - y, 0.0)/ SPIN_DISTANCE)), 4)
	draw_set_transform(center, turns * PI / 2.0) 
	
	for c in cells:
		var r = Rect2(Vector2(c) * CELL - Vector2(w, h) * CELL / 2.0, Vector2(CELL,CELL)).grow(-1)
		draw_rect(r, color)
		draw_rect(r, Color.WHITE, false, 2)
		
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var font = ThemeDB.fallback_font
	var right_x = LEFT_X + LANE_W * 4
	
	var heat := clampf(combo / 50.0, 0.0, 1.0)
	draw_rect(Rect2(0, 0, 1280, 720), Color.DARK_BLUE.lerp(Color("3a1c9e"), heat))
	
	for i in 4:
		var x = LEFT_X + LANE_W * i
		draw_rect(Rect2(x, 0, LANE_W, 720), Color(0, 0, 0, 0.35))
		var glow = LANE_COLORS[i]
		glow.a = flash[i] * 0.4 + heat * 0.12
		draw_rect(Rect2(x, 0, LANE_W, JUDGE_Y), glow)
		
		
	for i in 5:
		var x = LEFT_X + LANE_W * i
		draw_line(Vector2(x, 0), Vector2(x, 720), Color.WHITE)
		if i < 4:
			draw_string(font, Vector2(x, JUDGE_Y + 50), str(i+1), HORIZONTAL_ALIGNMENT_CENTER, LANE_W, 32, LANE_COLORS[i])
	draw_line(Vector2(LEFT_X, JUDGE_Y), Vector2(LEFT_X + LANE_W * 4, JUDGE_Y), Color.WHITE, 3)
	
	for i in 4:
		for note in notes[i]:
			_draw_note(i, note)
	for g in ghosts:
			_draw_note(g["lane"], g["note"], true)
	for e in effects:
		var p: float = e["t"] / 0.3
		var c: Color = LANE_COLORS[e["lane"]]
		c.a = 1.0 - p
		var center := Vector2(LEFT_X + LANE_W * e["lane"] +LANE_W / 2.0, JUDGE_Y)
		draw_arc(center, 15.0 + 40.0 * p, 0.0, TAU, 32, c, 4.0)
		
	if recording:
		var b0 := int(floor($Conductor.beat)) - 1
		for k in range(b0, b0 + 9):
			var gy: float = JUDGE_Y + px_per_beat * ($Conductor.beat - k)
			draw_line(Vector2(LEFT_X, gy), Vector2(right_x, gy), Color(1, 1, 1, 0.12), 1)
		draw_string(font, Vector2(LEFT_X, 120), "RECORDING", HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 36, Color("ff4d6d"))
		draw_string(font, Vector2(LEFT_X, 160), "%d notes   ENTER = finish" % rec_notes.size(), HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 22, Color.WHITE)
	if pulse > 0.0:
		draw_rect(Rect2(LEFT_X, 0, LANE_W * 4, JUDGE_Y), Color(1, 1, 1, pulse * 0.12))
		draw_string(font, Vector2(LEFT_X, 300), "%d COMBO!" % pulse_combo, HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 40, Color(1, 0.82, 0.4, pulse))
	if countdown_text != "":
		draw_string(font, Vector2(LEFT_X, 360),countdown_text, HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 120, Color.WHITE)
	if judgement_timer > 0.0 and last_judgement !="":
		var jc: Color = JUDGEMENTS[last_judgement].color
		jc.a = clampf(judgement_timer / 0.3, 0.0, 1.0)
		draw_string(font, Vector2(LEFT_X, 480), last_judgement, HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 44, jc)
		if timing_text != "":
			draw_string(font, Vector2(LEFT_X, 515), timing_text, HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 24, Color(1, 1, 1, jc.a))
		
	var white_dim = Color(1, 1, 1, 0.6)
	draw_string(font, Vector2(0, 80), Game.level().name, HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 36, Color("ffd166"))
	draw_string(font, Vector2(0, 240), "SCORE", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 24, white_dim)
	draw_string(font, Vector2(0, 305), str(score), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 64,Color.WHITE)
	draw_string(font, Vector2(0, 370), "Combo: " + str(combo), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 32, Color("ffd166"))
	draw_string(font, Vector2(0, 410), "Max Combo: " + str(max_combo), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 26, white_dim)
	
	if Game.healthbar_enabled:
		var hp := health / MAX_HEALTH
		var hp_color := Color("06d6a0")
		if hp < 0.5:
			hp_color = Color("ffd166")
		if hp < 0.25:
			hp_color = Color("ff4d6d")
		draw_string(font, Vector2(0,470), "HEALTH", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 22, white_dim)
		draw_rect(Rect2(70, 485, 300, 22), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(70, 485, 300 * hp, 22), hp_color)
		draw_rect(Rect2(70, 485, 300, 22), Color.WHITE, false, 2)
		draw_string(font, Vector2(0, 690), "ESC - pause    R - restart", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 20, Color(1, 1, 1, 0.4))
	
	draw_string(font, Vector2(right_x, 240), "ACCURACY", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 24, white_dim)
	draw_string(font, Vector2(right_x, 305), "%.1f%%" % _accuracy_so_far(), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 64, Color.WHITE)
	var line_y := 370
	for tier in ["PERFECT", "GOOD", "BAD", "MISS"]:
		draw_string(font, Vector2(right_x, line_y), "%s %d" % [tier, counts[tier]], HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 26, JUDGEMENTS[tier].color)
		line_y += 36
	#draw_string(font, Vector2(0,280), "SCORE", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 24, Color(1, 1, 1, 0.6))
	#draw_string(font, Vector2(0,340), str(score), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 64, Color.WHITE)
	
	#var right_x = LEFT_X + LANE_W * 4 
	#if combo > 1:
		#draw_string(font,Vector2(right_x, 280), "COMBO", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 24, Color(1, 1, 1, 0.6))
		#draw_string(font, Vector2(right_x, 340), str(combo), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 64, Color("ffd166"))
func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_R:
		_restart()
		return
		
	if event.is_action_pressed("ui_cancel"):
		if not finished:
			_toggle_pause()
		return
		
	if get_tree().paused or finished:
		return
	
	if recording:
		_record_input(event)
		return
		
	if event.is_action_pressed("1"):
		_handle_lane_press(0)
	elif event.is_action_pressed("2"):
		_handle_lane_press(1)
	elif event.is_action_pressed("3"):
		_handle_lane_press(2)
	elif event.is_action_pressed("4"):
		_handle_lane_press(3)
	
func _toggle_pause() -> void:
	if resuming:
		return
	if get_tree().paused:
		_resume()
	else:
		get_tree().paused = true
		$Conductor.stream_paused = true
		_show_overlay("PAUSED", "", [
			["Resume", _resume],
			["Restart", _restart],
			["Quit to menu", _quit_to_menu],
		], true)
		
func _resume() -> void:
	if resuming:
		return
	resuming = true
	_close_overlay()
	for n in [3, 2, 1]:
		countdown_text = str(n)
		queue_redraw()
		await get_tree().create_timer(0.7).timeout
	countdown_text = ""
	resuming = false
	$Conductor.stream_paused = false
	get_tree().paused = false

func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _quit_to_menu() -> void:
	Game.goto("res://menu.tscn")

func _go_levels() -> void:
	Game.goto("res://chart_select.tscn")

func _finish() -> void:
	finished = true
	await get_tree().create_timer(1.2).timeout
	$Conductor.stop()
	
	var acc := _accuracy()
	var new_best: bool = score > Game.best.get(Game.current, 0)
	var earned := _stars(acc)
	var new_stars: bool = earned > Game.stars.get(Game.current, 0)
	
	if new_best:
		Game.best[Game.current] = score
	if new_stars:
		Game.stars[Game.current] = earned
	if new_best or new_stars:
		Game.save_best()
	var body := "Score: %d%s\nAccuracy: %.1f%% Rank: %s\nStars: %s\nMAX combo: %d\nPerfect %d Good %d Bad %d Miss %d" % [
		score, "  (NEW BEST!)" if new_best else "",
		acc, _rank(acc),
		Game.star_text(earned),
		max_combo,
		counts.PERFECT, counts.GOOD, counts.BAD, counts.MISS,
	]
	_show_overlay("LEVEL COMPLETE", body, [
		["Retry", _restart],
		["Level select", _go_levels],
		["Main menu", _quit_to_menu],
	])

func _show_overlay(title: String, body: String, buttons: Array, with_volume: bool = false, with_name: bool = false) -> void:
	_close_overlay()
	overlay = CanvasLayer.new()
	overlay.layer = 10
	add_child(overlay)
	
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	box.add_child(Game.make_label(title, 56, Color.WHITE))
	if body != "":
		box.add_child(Game.make_label(body, 26, Color(1, 1, 1, 0.85)))
		
	if with_volume:
		var vol_label := Game.make_label("Volume: %d%%" % int(Game.volume * 100), 24,Color.WHITE)
		box.add_child(vol_label)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = Game.volume
		slider.custom_minimum_size = Vector2(360, 30)
		slider.value_changed.connect(_on_pause_volume.bind(vol_label))
		box.add_child(slider)
	
	name_edit = null
	if with_name:
		name_edit = LineEdit.new()
		name_edit.placeholder_text = "Chart name"
		name_edit.text = "My chart"
		name_edit.custom_minimum_size = Vector2(360, 44)
		name_edit.add_theme_font_size_override("font_size", 24)
		box.add_child(name_edit)
	
	var first: Button = null
	for b in buttons:
		var btn :=Game.make_button(b[0], b[1])
		box.add_child(btn)
		if first == null:
			first = btn
	if name_edit != null:
		name_edit.grab_focus()
		name_edit.select_all()
	else:
		first.grab_focus()

func _close_overlay() -> void:
	if overlay !=null:
		overlay.queue_free()
		overlay = null

func _handle_lane_press(lane: int) -> void:
	var lane_notes = notes[lane]
	if lane_notes.is_empty():
		return
	
	var note = lane_notes[0]
	if note.state != "wait":
		return
	
	var error_sec: float = ($Conductor.beat - note.beat) * 60.0 / bpm
	var diff := absf(error_sec)
	if diff > BAD_WINDOW:
		return
	
	timing_text = ""
	if diff > PERFECT_WINDOW:
		timing_text = "LATE" if error_sec > 0.0 else "EARLY"
		
	if note.len > 0.0:
		note.state = "held"
	else:
		lane_notes.pop_front()
		
	if diff <= PERFECT_WINDOW:
		_register("PERFECT", lane)
	elif diff <= GOOD_WINDOWS:
		_register("GOOD", lane)
	else:
		_register("BAD", lane)

func _update_hold (i: int) -> void:
	var lane = notes[i]
	if lane.is_empty() or lane[0].state != "held":
		return
		
	var note = lane[0]
	var end_beat: float = note.beat + note.len
	var now: float = $Conductor.beat
	flash[i] = 1.0
	
	if now >= end_beat:
		_complete_hold(i)
	elif not Input.is_action_pressed(str(i+1)):
		if now >= end_beat - HOLD_SLACK:
			_complete_hold(i)
		else:
			_drop_hold(i)

func _complete_hold(i: int) -> void:
	var note = notes[i].pop_front()
	score += int(note.len * HOLD_POINTS)
	effects.append({"lane": i, "t": 0.0})
	hit_sound.play()
	_change_health(2.0)
	
func _drop_hold(i: int) -> void:
	ghosts.append({"lane": i, "note": notes[i].pop_front()})
	combo = 0
	timing_text = ""
	last_judgement = "DROPPED"
	judgement_timer = 0.6
	miss_sound.play()
	_change_health(-8.0)

func _draw_note(lane: int, note: Dictionary, ghost: bool = false) -> void:
	var beat: float = $Conductor.beat
	var state: String = note.state
	var held := state == "held"
	var dim := ghost
	#var head_beat: float = maxf(note.beat, beat) if held else note.beat
	var y_head: float = JUDGE_Y + px_per_beat * (beat - note.beat)
	var y_tail: float = JUDGE_Y + px_per_beat * (beat - (note.beat + note.len))
	
	if y_tail > 760 or y_head < -40:
		return
	
	if note.len <= 0.0:
		_draw_piece(lane, y_head)
		return
	
	var bar_color: Color = LANE_COLORS[lane]
	bar_color.a = 0.7 if held else 0.3
	if dim:
		bar_color.a = 0.12
	var y_bottom: float = minf(y_head, JUDGE_Y) if held else y_head
	if y_bottom > y_tail:
		draw_rect(Rect2(LEFT_X + LANE_W * lane + 30, y_tail, LANE_W - 60, y_bottom - y_tail), bar_color)
	
	var pieces := int(round(note.len / HOLD_BEATS))
	for k in pieces + 1:
		var y: float = JUDGE_Y + px_per_beat * (beat - (note.beat + k * HOLD_BEATS))
		if held and y > JUDGE_Y:
			continue
		if y < -40 or y > 760:
			continue
		_draw_piece(lane, y, dim, false)
		
func _change_health(amount: float) -> void:
	if  not Game.healthbar_enabled or finished:
		return
	health = clampf(health + amount, 0.0, MAX_HEALTH)
	if health <= 0.0:
		_fail()
		
func _fail() -> void:
	finished = true
	$Conductor.stop()
	var pct := int(100.0 * judged / maxi(total_notes, 1))
	_show_overlay("FAILED", "Score: %d\nYou made it %d%% of the way through" % [score, pct], [
		["Retry", _restart],
		["Level select", _go_levels],
		["Main menu", _quit_to_menu],
	])

func _on_pause_volume(value: float, label: Label) -> void:
	Game.volume = value
	Game.apply_volume()
	Game.save_settings()
	label.text = "Volume: %d%%" % int(value * 100)
	

func _stars(acc: float) -> int:
	if acc >= 95.0:
		return 3
	elif acc >=90.0:
		return 2
	elif acc >= 70.0:
		return 1
	return 0
#	var y := y_head
#	while y >= y_tail:
#		_draw_piece(lane, y)
#		y -= HOLD_BEATS

func _process_recording(delta: float) -> void:
	queue_redraw()
	for i in 4:
		if Input.is_action_pressed(str(i + 1)):
			flash[i] = 1.0
		else:
			flash[i] = maxf(flash[i] - delta * 4.0, 0.0)
	if not finished and not $Conductor.playing:
		_end_recording()

func _record_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_end_recording()
		return
	for lane in 4:
		var action := str(lane + 1)
		if event.is_action_pressed(action):
			rec_down[lane] = $Conductor.beat
			hit_sound.play()
		elif event.is_action_released(action) and rec_down.has(lane):
			_finish_rec_note(lane)
			
func _finish_rec_note(lane: int) -> void:
	var start: float = rec_down[lane]
	var length: float = $Conductor.beat - start
	rec_down.erase(lane)
	
	start = snappedf(maxf(start, 0.0), REC_SNAP)
	if length < 0.5:
		length = 0.0
	else:
		length = maxf(snappedf(length, 0.5), 1.0)
	rec_notes.append({"beat": start, "lane": lane + 1, "len": length})
		

func _end_recording() -> void:
	if finished:
		return
	finished = true
	for lane in rec_down.keys():
		_finish_rec_note(lane)
	$Conductor.stop()
	_show_overlay("RECORDING DONE", "%d notes recorded" % rec_notes.size(), [
		["Save chart", _save_chart],
		["Record again", _restart],
		["Discard", _go_levels],
	], false, true)
	
func _save_chart() -> void:
	rec_notes.sort_custom(func(a, b): return a["beat"] < b["beat"])
	
	var unique := []
	var seen := {}
	for n in rec_notes:
		var key := "%s_%s" % [n["beat"], n["lane"]]
		if seen.has(key):
			continue
		seen[key] = true
		unique.append(n)
	
	var chart_name := ""
	if name_edit != null:
		chart_name = name_edit.text
	var path := Game.save_recorded_chart(Game.current_song, chart_name, unique)
	if path == "":
		_show_overlay("SAVE FAILED", "Could not write the file.", [["Back to charts", _go_levels]])
		return
	
	_show_overlay("SAVED", "%d notes saved to \n%s" % [unique.size(), chart_name.strip_edges()], [
		["Record again", _restart],
		["Back to menu", _go_levels],
	])
