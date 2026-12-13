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
const STAGES := preload("res://stages.gd")
const STICKERS := preload("res://stickers.gd")
const SKY_TOP := Color("1b1340")
const SKY_MID := Color("c0607a")
const SKY_LOW := Color("ffb26b")
const CREAM := Color("fff4e0")
const ELEMENTS := [
	Color("ff7a45"),
	Color("4cc9f0"),
	Color("7ee8c8"),
	Color("c77dff"),
	Color("9ee37d"),
	Color("bdefff"),
	Color("ffd166"),
]
const LABELS := {
	"PERFECT": "ACE",
	"GOOD": "GOOD",
	"BAD": "NET",
	"MISS": "OUT",
	"DROPPED": "SLIP",
}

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
	Color("ff6b8b"),
	Color("ffc857"),
	Color("5ee6b0"),
	Color("6bb8ff"),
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
var resuming := false
var effects := []
var ghosts := []
var timing_text := ""
var countdown_text := ""
var sparks := []
var stars := []
var shake := 0.0
var time := 0.0
var pluck_sounds := []
var strum_sound: AudioStreamPlayer
var thwack_sound: AudioStreamPlayer
var fail_sound: AudioStreamPlayer
var stage := "sunset"
var level_name := ""
var touch_lanes := {}
var hud_layer: CanvasLayer = null
var song_length := 0.0
var play_speed := 1.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Conductor.process_mode = Node.PROCESS_MODE_PAUSABLE
	
	var lvl: Dictionary = Game.level()
	level_name = str(lvl.get("name", "Recording"))
	bpm = lvl.bpm
	px_per_beat = lvl.px_per_beat
	
	var stream = Game.load_stream(lvl.audio)
	if stream == null:
		finished = true
		set_process(false)
		_show_overlay("AUDIO ERROR", "Could not load this audio file.\n( no idea how to fix this ngl.)", [
			["Back to charts", _go_levels],
			["Main menu", _quit_to_menu]
		])
		return
	song_length = maxf(stream.get_length(), 0.01)
	play_speed = 1.0 if Game.recording else Game.play_speed
	$Conductor.stream = stream
	$Conductor.bpm = bpm
	$Conductor.pitch_scale = play_speed
	
	var end_beat: float = stream.get_length() * bpm / 60.0 - 4.0
	recording = Game.recording
	if recording:
		pass
	elif lvl.has("chart"):
		notes = Game.load_chart(lvl.chart)
	else:
		notes = Game.generate_notes(lvl, end_beat)
	if Game.mod_mirror and not recording:
		notes.reverse()
	for lane in notes:
		total_notes += lane.size()
		
	for k in 4:
		pluck_sounds.append(_make_sfx("res://pluck%d.wav" % (k + 1), 0.0))
	strum_sound = _make_sfx("res://strum.wav", -2.0)
	thwack_sound = _make_sfx("res://thwack.wav", -6.0)
	fail_sound = _make_sfx("res://fail.wav", 0.0)
	
	var pitch := pow(2.0, int(Game.current_song.get("shift", 0)) / 12.0)
	for ps in pluck_sounds:
		ps.pitch_scale = pitch
	strum_sound.pitch_scale = pitch
	fail_sound. pitch_scale = pitch
	
	stage = Game.song_stage(Game.current_song)
	
	var star_rng := RandomNumberGenerator.new()
	star_rng.seed = 7
	for k in 60:
		stars.append({
			"pos": Vector2(star_rng.randf_range(0,1280), star_rng.randf_range(0, 600)),
			"speed" :star_rng.randf_range(4.0, 14.0),
			"size": star_rng.randf_range(2.0, 6.0),
			"phase": star_rng.randf_range(0.0, TAU),
			"col": ELEMENTS[star_rng.randi() % ELEMENTS.size()]
		})
	
	
	if Game.mobile_mode:
		_make_mobile_hud()
	$Conductor.play()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if get_tree().paused:
		return
		
	_update_fx(delta)
	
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
	
	var miss_beats := BAD_WINDOW * (bpm * play_speed) / 60.0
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


func _make_sfx(path: String, db: float = 6.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = db
	p.max_polyphony = 4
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
		shake = 6.0
		if Game.mod_sudden_death and not finished:
			_fail()
			return
	else:
		combo += 1
		max_combo = maxi(max_combo, combo)
		if combo % 10 == 0:
			pulse = 1.0
			pulse_combo = combo
			if Game.guitar_sfx:
				strum_sound.play()
			shake = 8.0
			for k in 4:
				_burst(k, true)
		flash[lane] = 1.0
		if Game.guitar_sfx:
			pluck_sounds[lane].play()
		if tier == "PERFECT":
			thwack_sound.play()
		effects.append({"lane": lane, "t": 0.0})
		_burst(lane, tier == "PERFECT")
	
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

func _draw_piece(lane: int, y: float, dim: bool = false, spin: bool = true, alpha: float = 1.0) -> void:
	if alpha <= 0.02:
		return
	var cells = SHAPES[lane]
	var color: Color = LANE_COLORS[lane]
	if dim:
		color = color.darkened(0.6)
	color.a *= alpha
	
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
		draw_rect(r.grow(4), Color(color, 0.18 * alpha))
		draw_rect(r, color)
		draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.4)), Color(1, 1, 1, 0.28 * alpha))
		draw_rect(r, Color(1, 1, 1, 0.85 * alpha), false, 2)
		
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var font = ThemeDB.fallback_font
	var right_x = LEFT_X + LANE_W * 4
	
	var heat := clampf(combo / 50.0, 0.0, 1.0)
	_draw_background(heat)
	
	for i in 4:
		var x = LEFT_X + LANE_W * i
		draw_rect(Rect2(x + 2, 0, LANE_W - 4, 720), Color(0.1, 0.05, 0.18, 0.55))
		var glow = LANE_COLORS[i]
		glow.a = flash[i] * 0.4 + heat * 0.12
		draw_rect(Rect2(x, 0, LANE_W, JUDGE_Y), glow)
		
		
	for i in 5:
		var x = LEFT_X + LANE_W * i
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(1, 1, 1, 0.35))
		if i < 4:
			if Game.mobile_mode:
				var pad_col: Color = LANE_COLORS[i]
				pad_col.a = 0.45 if _is_lane_touched(i) else 0.14
				draw_rect(Rect2(x + 4, JUDGE_Y + 8, LANE_W - 8, 720 - JUDGE_Y - 16), pad_col)
				draw_rect(Rect2(x + 4, JUDGE_Y + 8, LANE_W - 8, 720 - JUDGE_Y - 16), Color(LANE_COLORS[i], 0.5), false, 2.0)
			else:
				draw_string(font, Vector2(x, JUDGE_Y + 50), str(i+1), HORIZONTAL_ALIGNMENT_CENTER, LANE_W, 32, LANE_COLORS[i])
	var line_a := Vector2(LEFT_X, JUDGE_Y)
	var line_b := Vector2(LEFT_X + LANE_W * 4, JUDGE_Y)
	var beat_glow := 1.0 - fposmod($Conductor.beat, 1.0)
	draw_line(line_a, line_b, Color(CREAM, 0.12 + beat_glow * 0.15), 18)
	draw_line(line_a, line_b, Color(CREAM, 0.35), 8)
	draw_line(line_a, line_b, Color.WHITE, 3)
	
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
		draw_arc(center, 8.0 + 70.0 * p, 0.0, TAU, 32, Color(1, 1, 1, c.a * 0.5), 2.0)
		
	for sp in sparks:
		var sc: Color = sp["col"]
		sc.a = clampf(sp["life"] / 0.5, 0.0, 1.0)
		_draw_sparkle(sp["pos"], sp["size"] * clampf(sp["life"] / 0.6, 0.3, 1.0), sc)
		
	if recording:
		var b0 := int(floor($Conductor.beat)) - 1
		for k in range(b0, b0 + 9):
			var gy: float = JUDGE_Y + px_per_beat * ($Conductor.beat - k)
			draw_line(Vector2(LEFT_X, gy), Vector2(right_x, gy), Color(1, 1, 1, 0.12), 1)
		draw_string(font, Vector2(LEFT_X, 120), "RECORDING", HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 36, Color("ff4d6d"))
		draw_string(font, Vector2(LEFT_X, 160), "%d notes   ENTER = finish" % rec_notes.size(), HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 22, Color.WHITE)
	if pulse > 0.0:
		draw_rect(Rect2(LEFT_X, 0, LANE_W * 4, JUDGE_Y), Color(1, 1, 1, pulse * 0.12))
		draw_string(font, Vector2(LEFT_X, 300), "%d RALLY!" % pulse_combo, HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 40, Color(1, 0.82, 0.4, pulse))
	if countdown_text != "":
		draw_string(font, Vector2(LEFT_X, 360),countdown_text, HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 120, Color.WHITE)
	if not recording and song_length > 0.0:
		var prog := 1.0 if finished  else clampf($Conductor.get_playback_position() / song_length, 0.0, 1.0)
		draw_rect(Rect2(LEFT_X + 10, 14, LANE_W * 4 - 20, 7), Color(1, 1, 1, 0.15))
		draw_rect(Rect2(LEFT_X + 10, 14, (LANE_W * 4 - 20) * prog, 7), Color("ffd166"))
	if judgement_timer > 0.0 and last_judgement !="":
		var jc: Color = JUDGEMENTS[last_judgement].color
		jc.a = clampf(judgement_timer / 0.3, 0.0, 1.0)
		var elapsed := 0.6 - judgement_timer
		var pop := 1.0 + 0.28 * maxf(1.0 - elapsed / 0.12, 0.0)
		draw_set_transform(Vector2(LEFT_X + LANE_W * 2, 468), 0.0, Vector2.ONE * pop)
		draw_string(font, Vector2(-LANE_W * 2, 12), LABELS[last_judgement], HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 44, jc)
		draw_set_transform(Vector2.ZERO)
		if timing_text != "":
			draw_string(font, Vector2(LEFT_X, 515), timing_text, HORIZONTAL_ALIGNMENT_CENTER, LANE_W * 4, 24, Color(1, 1, 1, jc.a))
		
	var white_dim = Color(1, 1, 1, 0.6)
	draw_string(font, Vector2(0, 80), level_name, HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 36, Color("ffd166"))
	var active_mods := []
	if Game.mod_mirror:
		active_mods.append("MIRROR")
	if Game.mod_fade:
		active_mods.append("FADE")
	if Game.mod_sudden_death:
		active_mods.append("SUDDEN DEATH")
	if Game.mod_no_fail:
		active_mods.append("NO FAIL")
	if not active_mods.is_empty():
		draw_string(font, Vector2(0, 114), " • ".join(active_mods), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 18, Color("ff7ab0"))
	draw_string(font, Vector2(0, 240), "SCORE", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 24, white_dim)
	draw_string(font, Vector2(0, 305), str(score), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 64,Color.WHITE)
	draw_string(font, Vector2(0, 370), "Rally: " + str(combo), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 32, Color("ffd166"))
	draw_string(font, Vector2(0, 410), "Longest Rally: " + str(max_combo), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 26, white_dim)
	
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
	var hint_text := "Tap II to pause" if Game.mobile_mode else "ESC - pause    R - restart"
	draw_string(font, Vector2(0, 690), hint_text, HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 20, Color(1, 1, 1, 0.4))
	
	draw_string(font, Vector2(right_x, 240), "ACCURACY", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 24, white_dim)
	draw_string(font, Vector2(right_x, 305), "%.1f%%" % _accuracy_so_far(), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 64, Color.WHITE)
	var line_y := 370
	for tier in ["PERFECT", "GOOD", "BAD", "MISS"]:
		draw_string(font, Vector2(right_x, line_y), "%s %d" % [LABELS[tier], counts[tier]], HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 26, JUDGEMENTS[tier].color)
		line_y += 36
	#draw_string(font, Vector2(0,280), "SCORE", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 24, Color(1, 1, 1, 0.6))
	#draw_string(font, Vector2(0,340), str(score), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 64, Color.WHITE)
	
	#var right_x = LEFT_X + LANE_W * 4 
	#if combo > 1:
		#draw_string(font,Vector2(right_x, 280), "COMBO", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 24, Color(1, 1, 1, 0.6))
		#draw_string(font, Vector2(right_x, 340), str(combo), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 64, Color("ffd166"))
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not finished:
			call_deferred("_toggle_pause")
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not finished and not recording and not get_tree().paused and not resuming:
			call_deferred("_toggle_pause")
			
func _make_mobile_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	add_child(hud_layer)
	var pause_btn := Game.make_button("II", _toggle_pause)
	pause_btn.custom_minimum_size = Vector2(76, 56)
	pause_btn.position = Vector2(24, 18)
	hud_layer.add_child(pause_btn)
	var restart_btn := Game.make_button("↻", _restart)
	restart_btn.custom_minimum_size = Vector2(76, 56)
	restart_btn.position = Vector2(112, 18)
	hud_layer.add_child(restart_btn)
	if recording:
		var done_btn := Game.make_button("Finish", _end_recording)
		done_btn.custom_minimum_size = Vector2(140, 56)
		done_btn.position = Vector2(1116, 18)
		hud_layer.add_child(done_btn)
		
func _lane_from_pos(local_x: float) -> int:
	if local_x < LEFT_X + LANE_W:
		return 0
	elif local_x < LEFT_X + LANE_W * 2:
		return 1
	elif local_x < LEFT_X + LANE_W * 3:
		return 2
	return 3
	
func _is_lane_touched(lane: int) -> bool:
	return lane in touch_lanes.values()
		
func _input(event: InputEvent) -> void:
	if not Game.mobile_mode or get_tree().paused or finished:
		return
	if event is InputEventScreenTouch:
		var local_pos: Vector2 = make_input_local(event).position
		if event.pressed:
			if local_pos.y < 85.0 and (local_pos.x < 210.0 or (recording and local_pos.x > 1100.0)):
					return
			var lane := _lane_from_pos(local_pos.x)
			touch_lanes[event.index] = lane
			flash[lane] = maxf(flash[lane], 0.35)
			if recording:
				rec_down[lane] = $Conductor.beat
				if Game.guitar_sfx:
					pluck_sounds[lane].play()
			else:
				_handle_lane_press(lane)
		elif touch_lanes.has(event.index):
			var lane: int = touch_lanes[event.index]
			touch_lanes.erase(event.index)
			if recording and rec_down.has(lane):
				_finish_rec_note(lane)
	elif event is InputEventScreenDrag and not recording:
		if touch_lanes.has(event.index):
			var local_pos: Vector2 = make_input_local(event).position
			var new_lane := _lane_from_pos(local_pos.x)
			if new_lane != touch_lanes[event.index]:
				touch_lanes[event.index] = new_lane
		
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
		touch_lanes.clear()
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
	var rank := _rank(acc)
	var title := "DEFEAT"
	var line := "Shake it off. Queue up again."
	match rank :
		"S":
			title = "ACE!"
			line = "Flawless."
		"A":
			title = "CLUTCH!"
			line = "Clean round."
		"B":
			title = "VICTORY"
			line = "Clean round."
		"C":
			title = "CLOSE ONE"
			line = "Run it back."
	var misses := int(counts.MISS) + int(counts.BAD)
	var newly := Game.check_stickers_after_play(rank, max_combo, misses, stage)
	var body := "%s\n\n Score: %d%s\nAccuracy: %.1f%%   Rank: %s\nStars: %s\nLongest Rally: %d\nACE %d GOOD %d NET %d OUT %d" % [
		line,
		score, "  (NEW BEST!)" if new_best else "",
		acc, rank,
		Game.star_text(earned),
		max_combo,
		counts.PERFECT, counts.GOOD, counts.BAD, counts.MISS,
	]
	if not newly.is_empty():
		var names := []
		for sid in newly:
			names.append(STICKERS.INFO[sid]["name"])
		body += "\n\nSticker unlocked: " + ", ".join(names)
	if rank == "S" and Game.current_song.get("id", "") == "xs":
		body += "\n\nHappy birthday, buddy.\n- unc"
	elif new_best:
		body += "\n\nNice one, buddy."
	_show_overlay(title, body, [
		["Retry", _restart],
		["Level select", _go_levels],
		["Main menu", _quit_to_menu],
	])

func _show_overlay(title: String, body: String, buttons: Array, with_volume: bool = false, with_name: bool = false) -> void:
	if not is_node_ready():
		call_deferred("_show_overlay", title, body, buttons, with_volume, with_name)
		return
	_close_overlay()
	if hud_layer != null:
		hud_layer.visible = false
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
		if not Game.mobile_mode:
			name_edit.grab_focus()
			name_edit.select_all()
	elif not Game.mobile_mode and first != null:
		first.grab_focus()

func _close_overlay() -> void:
	if hud_layer != null:
		hud_layer.visible = true
	if overlay != null:
		overlay.queue_free()
		overlay = null

func _handle_lane_press(lane: int) -> void:
	var lane_notes = notes[lane]
	if lane_notes.is_empty():
		return
	
	var note = lane_notes[0]
	if note.state != "wait":
		return
	
	var error_sec: float = ($Conductor.beat - note.beat) * 60.0 / (bpm * play_speed)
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
	elif not Input.is_action_pressed(str(i+1)) and not _is_lane_touched(i):
		if now >= end_beat - HOLD_SLACK:
			_complete_hold(i)
		else:
			_drop_hold(i)

func _complete_hold(i: int) -> void:
	var note = notes[i].pop_front()
	score += int(note.len * HOLD_POINTS)
	_burst(i, true)
	effects.append({"lane": i, "t": 0.0})
	if Game.guitar_sfx:
		strum_sound.play()
	_change_health(2.0)
	
func _drop_hold(i: int) -> void:
	ghosts.append({"lane": i, "note": notes[i].pop_front()})
	counts["MISS"] += 1
	judged += 1
	combo = 0
	timing_text = ""
	last_judgement = "DROPPED"
	judgement_timer = 0.6
	if Game.mod_sudden_death and not finished:
		_fail()
		return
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
	
	var fade_a := 1.0
	if Game.mod_fade and not ghost and y_head > JUDGE_Y - 260.0:
		fade_a = clampf((JUDGE_Y - 70.0 - y_head) / 190.0, 0.0, 1.0)
	
	if note.len <= 0.0:
		_draw_piece(lane, y_head, dim, true, fade_a)
		return
	
	var bar_color: Color = LANE_COLORS[lane]
	bar_color.a = (0.7 if held else 0.3) * fade_a
	if dim:
		bar_color.a = 0.12 * fade_a
	var y_bottom: float = minf(y_head, JUDGE_Y) if held else y_head
	if y_bottom > y_tail:
		draw_rect(Rect2(LEFT_X + LANE_W * lane + 30, y_tail, LANE_W - 60, y_bottom - y_tail), bar_color)
		
	var string_x := LEFT_X + LANE_W * lane + LANE_W / 2.0
	var y_from := maxf(y_tail, -20.0)
	var y_to := minf(y_bottom, 740.0)
	if y_to > y_from:
		var amp := 5.0 if held else 0.0
		var pts := PackedVector2Array()
		var yy := y_from
		while yy < y_to:
			pts.append(Vector2(string_x + sin(yy * 0.15 + time * 40.0) * amp, yy))
			yy += 6.0
		pts.append(Vector2(string_x + sin(y_to * 0.15 + time * 40.0) * amp, y_to))
		draw_polyline(pts, Color(1, 1, 1, (0.2 if dim else 0.9) * fade_a), 3.0)
	
	var pieces := int(round(note.len / HOLD_BEATS))
	for k in pieces + 1:
		var y: float = JUDGE_Y + px_per_beat * (beat - (note.beat + k * HOLD_BEATS))
		if held and y > JUDGE_Y:
			continue
		if y < -40 or y > 760:
			continue
		var piece_a := 1.0
		if Game.mod_fade and not ghost and y > JUDGE_Y - 260.0:
			piece_a = clampf((JUDGE_Y - 70.0 - y) / 190.0, 0.0, 1.0)
		_draw_piece(lane, y, dim, false, piece_a)
		
func _change_health(amount: float) -> void:
	if  not Game.healthbar_enabled or finished:
		return
	health = clampf(health + amount, 0.0, MAX_HEALTH)
	if health <= 0.0:
		if Game.mod_no_fail and not Game.mod_sudden_death:
			health = 1.0
		else:
			_fail()
		
func _fail() -> void:
	finished = true
	$Conductor.stop()
	fail_sound.play()
	var pct := int(100.0 * judged / maxi(total_notes, 1))
	_show_overlay("FAILED", "Score: %d\nYou made it %d%% of the way through. \nShake it off, buddy." % [score, pct], [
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
		if Input.is_action_pressed(str(i + 1)) or _is_lane_touched(i):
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
			if Game.guitar_sfx:
				pluck_sounds[lane].play()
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

func _update_fx(delta: float) -> void:
	time += delta
	for s in stars:
		var pos: Vector2 = s["pos"]
		pos.x -= s["speed"] * delta
		if pos.x < -10.0:
			pos.x = 1290.0
		s["pos"] = pos
	for sp in sparks:
		sp["life"] -= delta
		sp["vel"] = sp["vel"] + Vector2(0, 500.0 * delta)
		sp["pos"] = sp["pos"] + sp["vel"] * delta
	sparks = sparks.filter(func(sp): return sp["life"] > 0.0)
	if shake > 0.0:
		shake = maxf(shake - delta * 40.0, 0.0)
		position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake
	else:
		position = Vector2.ZERO
		
func _draw_sparkle(center: Vector2, size: float, color: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0, -size),
		center + Vector2(size * 0.22, -size * 0.22),
		center + Vector2(size, 0),
		center + Vector2(size * 0.22, size * 0.22 ),
		center + Vector2(0, size),
		center + Vector2(-size * 0.22, size * 0.22),
		center + Vector2(-size, 0),
		center + Vector2(-size * 0.22, -size * 0.22),
	])
	draw_colored_polygon(pts, color)
	
func _draw_background(heat: float) -> void:
	if stage == "sunset":
		_draw_sunset(heat)
		return
	STAGES.draw(self, stage, time, $Conductor.beat, heat)
	var right_x := LEFT_X + LANE_W * 4
	draw_rect(Rect2(-20, 0, LEFT_X + 20, 720), Color(0.08, 0.04, 0.16, 0.45))
	draw_rect(Rect2(right_x, 0, 1300 - right_x, 720), Color(0.08, 0.04, 0.16, 0.45))
	
func _draw_sunset(heat: float) -> void:
	var top := SKY_TOP.lerp(Color("3a1c9e"), heat * 0.5)
	draw_polygon(
		PackedVector2Array([Vector2(-20, -20), Vector2(1300, -20), Vector2(1300, 380), Vector2(-20, 380)]),
		PackedColorArray([top, top, SKY_MID, SKY_MID]))
	draw_polygon(
		PackedVector2Array([Vector2(-20, 380), Vector2(1300, 380), Vector2(1300, 740), Vector2(-20, 740)]),
		PackedColorArray([SKY_MID, SKY_MID, SKY_LOW, SKY_LOW]))
		
	var beat_pulse := 1.0 - fposmod($Conductor.beat, 1.0)
	var sun := Vector2(640, 430)
	for k in 8:
		draw_circle(sun, 120.0 + k * 28.0 + beat_pulse * 10.0, Color(1.0, 0.85, 0.6, 0.06))
	draw_circle(sun, 120.0 + beat_pulse * 6.0, Color(1.0, 0.93, 0.78, 0.9))
	
	for s in stars:
		var tw := 0.5 + 0.5 * sin(time * 2.0 + s["phase"])
		var c: Color = s["col"]
		c.a = 0.25 + 0.55 * tw
		_draw_sparkle(s["pos"], s["size"] * (0.6 + 0.6 * tw), c)
		
	var right_x := LEFT_X + LANE_W * 4
	draw_rect(Rect2(-20, 0, LEFT_X + 20, 720), Color(0.08, 0.04, 0.16, 0.45))
	draw_rect(Rect2(right_x, 0, 1300 - right_x, 720), Color(0.08, 0.04, 0.16, 0.45))
	
func _burst(lane: int, big: bool) -> void:
	var origin := Vector2(LEFT_X + LANE_W * lane + LANE_W / 2.0, JUDGE_Y)
	var count := 18 if big else 9
	for k in count:
		var angle := randf_range(PI * 1.05, PI * 1.95)
		var speed := randf_range(120.0, 420.0 if big else 280.0)
		var col: Color = ELEMENTS[randi() % ELEMENTS.size()]
		if k % 2 == 0:
			col = LANE_COLORS[lane]
		sparks.append({
			"pos": origin,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"life": randf_range(0.4, 0.9),
			"size": randf_range(4.0, 10.0),
			"col": col,
		})
