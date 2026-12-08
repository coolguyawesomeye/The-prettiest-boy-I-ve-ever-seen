extends Node

const SONG :="res://16-Bit Beat Em All _Clement Panchout.wav"

var levels := [
	{
		"name": "Easy",
		"desc": "A note every 2 beats",
		"audio": SONG, "bpm": 162.0,
		"start":4.0, "step": 2.0, "density": 1.0,
		"px_per_beat": 100.0, "rng_seed": 10, "hold_chance": 0.2,
	},
	{
		"name": "Normal",
		"desc": "A note every beat",
		"audio": SONG, "bpm": 162.0,
		"start": 4.0, "step": 1.0, "density": 0.9,
		"px_per_beat": 120.0, "rng_seed": 2, "hold_chance": 0.2,
	},
	{
		"name": "Hard",
		"desc": "Notes on the Half beat",
		"audio": SONG, "bpm": 162.0,
		"start": 4.0, "step": 0.5, "density": 0.8,
		"px_per_beat": 150.0, "rng_seed": 3, "hold_chance": 0.25
	},
	{
		"name": "Demo Chart",
		"desc": "Hand-made chart",
		"audio": SONG, "bpm": 162.0,
		"px_per_beat": 120.0,
		"chart": "res://charts/demo.json",
	},
	{
		"name": "My Chart",
		"desc": "Your recorded chart",
		"audio": SONG, "bpm":162.0,
		"px_per_beat": 120.0,
		"chart": "res://charts/recorded.json",
	},
]

var current := 0
var best := {}
var stars := {}
var recording := false
var volume := 1.0
var offset_ms := 0

const SAVE_PATH := "user://scores.cfg"

func _load_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	return cfg

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for i in levels.size():
		var v = cfg.get_value("best", levels[i].name, 0)
		if v > 0:
			best[i] = v
		var s = cfg.get_value("stars", levels[i].name, 0)
		if s > 0:
			stars[i] = s
	volume = cfg.get_value("settings", "volume", 1.0)
	offset_ms = cfg.get_value("settings", "offset_ms", 0)
	apply_volume()


func save_best() -> void:
	var cfg := ConfigFile.new()
	for i in best:
		cfg.set_value("best", levels[i].name, best[i])
	for i in stars:
		cfg.set_value("stars", levels[i].name, stars[i])
	cfg.save(SAVE_PATH)
	
func save_settings() -> void:
	var cfg := _load_cfg()
	cfg.set_value("settings", "volume", volume)
	cfg.set_value("settings", "offset_ms", offset_ms)
	cfg.save(SAVE_PATH)

func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.001)))
func level() -> Dictionary:
	return levels[current]

func start_level(index: int) -> void:
	current = index
	recording = false
	goto("res://main.tscn")

func goto(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(path)

func generate_notes(lvl: Dictionary, end_beat: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = lvl.rng_seed
	var lanes = [[], [], [], []]
	var free_at :=[0.0, 0.0, 0.0, 0.0]
	var last_lane := -1
	var beat: float = lvl.start
	while beat < end_beat:
		if rng.randf() < lvl.density:
			var lane := rng.randi() % 4
			if lane == last_lane:
				lane = (lane + 1 + rng.randi() % 3) % 4
			
			var tries := 0
			while free_at[lane] > beat and tries < 4:
				lane = (lane + 1) % 4
				tries += 1
				
			if free_at[lane] <= beat:
				var length := 0.0
				if rng.randf() < lvl.get("hold_chance", 0.0):
					length = [1.0, 1.5, 2.0][rng.randi() % 3]
					if beat + length > end_beat:
						length = 0.0
				lanes[lane].append({"beat": beat, "len": length, "state": "wait"})
				free_at[lane] = beat + length + 0.5
				last_lane = lane
		beat += lvl.step
	return lanes

func make_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func make_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 56)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(callback)
	return b

func make_screen(parent: Control, title: String, title_size: int = 56) -> VBoxContainer:
	var bg := ColorRect.new()
	bg.color = Color.DARK_BLUE
	parent.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var center := CenterContainer.new()
	parent.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var box := VBoxContainer.new()
	box.add_theme_color_override("separation", 16)
	center.add_child(box)
	box.add_child(make_label(title, title_size, Color.WHITE))
	return box

func star_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(3 - n)

func load_chart(path: String) -> Array:
	var lanes = [
		[],
		[],
		[],
		[]
	] 
	
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not open chart: " + path)
		return lanes
	
	var json := JSON.new()
	var err := json.parse(file.get_as_text())
	if err != OK:
		push_error("Chart error on line %d: %s" % [json.get_error_line(), json.get_error_message()])
		return lanes
		
	var data = json.data
	if typeof(data) != TYPE_DICTIONARY or not data.has("notes"):
		push_error("Char has no notes list: " + path)
		return lanes
		
	for n in data["notes"]:
		if not n.has("beat") or not n.has("lane"):
			continue
		var lane := int(n["lane"]) - 1
		if lane < 0 or lane > 3:
			continue
		lanes[lane].append({"beat": float(n["beat"]), "len": float(n.get("len", 0.0)), "state": "wait"})
		
	for l in lanes:
		l.sort_custom(func(a, b): return a["beat"] < b["beat"])
	return lanes

func start_recording() -> void:
	current = 0
	recording = true
	goto("res://main.tscn")
