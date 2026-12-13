extends Node

const SAVE_PATH := "user://scores.cfg"
const SONGS_PATH := "user://songs.json"
const CHARTS_DIR := "user://charts"
const PREMADE_DIR := "res://charts"
const COVERS_DIR := "user://covers"
const SONG_FILES_DIR := "user://songs"
const MENU_BG := preload("res://menu_bg.gd")
const CREAM := Color("fff4e0")
const INK := Color("3b2340")
const MUSIC_DB := -14.0
const AUDIO_TAGS := preload("res://audio_tags.gd")
const STAGES_LIST := ["sunset", "court", "rink", "bedroom", "rooftop"]
const STAGE_NAMES := {
	"sunset": "Sunset",
	"court": "Badminton Court",
	"rink": "Roller Rink",
	"bedroom": "Bedroom",
	"rooftop": "Rooftop",
}

var builtin_songs := [
	{"id": "xs", "title": "X's", "artist": "Cigarettes After Sex", "audio": "res://songs/xs.mp3", "bpm": 133.0, "shift": 0, "stage": "rooftop", "custom": false},
	{"id": "apocalypse", "title": "Apocalypse", "artist": "Cigarettes After Sex", "audio": "res://songs/apocalypse.mp3", "bpm": 95.0, "shift": 3, "stage": "rink", "custom": false},
	{"id": "heavenly", "title": "Heavenly", "artist": "Cigarettes After Sex", "audio": "res://songs/heavenly.mp3", "bpm": 105.0, "shift": -6, "stage": "court", "custom": false},
	{"id": "touch", "title": "Touch", "artist": "Cigarettes After Sex", "audio": "res://songs/touch.mp3", "bpm": 96.0, "shift": -3, "stage": "bedroom", "custom": false},
	{"id": "hentai", "title": "Hentai", "artist": "Cigarettes After Sex", "audio": "res://songs/hentai.mp3", "bpm":126.0, "shift": 0, "stage": "rink", "custom": false },
	{"id": "sunsetz", "title": "Sunsetz", "artist": "Cigarettes After Sex", "audio": "res://songs/sunsetz.mp3", "bpm": 76.0, "shift": 3, "stage": "rooftop", "custom": false},
	{
		"id": "chip",
		"title": "16-Bit Beat Em All",
		"artist": "idk",
		"audio": "res://16-Bit Beat Em All _Clement Panchout.wav",
		"bpm": 162.0,
		"stage": "rink",
		"custom": false,
	},
	{
		"id": "my_song",
		"title":"My song Title",
		"artist": "Artist Name",
		"audio": "res://songs/my_song.mp3",
		"bpm": 128.0,
		"custom": false,
	},
	{
		"id": "Borderline",
		"title": "Borderline",
		"artist": "Tame Impala",
		"audio": "res://songs/Tame Impala - Borderline (Official Audio).mp3",
		"bpm": 98.0,
		"shift": 1,
		"stage": "court",
		"custom": false,
	}
]

const DIFFICULTIES := [
	{"key": "easy", "name": "Easy", "step": 2.0, "density": 1.0, "px_per_beat": 100.0, "rng_seed": 1, "hold_chance": 0.2},
	{"key": "normal", "name": "Normal", "step": 1.0, "density": 0.9, "px_per_beat": 120.0, "rng_seed": 2, "hold_chance": 0.2},
	{"key": "hard", "name": "Hard", "step": 0.5, "density": 0.8, "px_per_beat": 150.0, "rng_seed": 3, "hold_chance": 0.25, "chord_chance": 0.25},
]

var custom_songs := []
var current := ""
var current_song := {}
var current_chart := {}
var best := {}
var stars := {}
var recording := false
var volume := 1.0
var offset_ms := 0
var healthbar_enabled := true
var guitar_sfx := true
var menu_stage := "sunset"
var cover_cache := {}
var pending_import := ""
var record_mode := false
var mod_mirror := false
var mod_fade := false
var mod_sudden_death := false
var mod_no_fail := false
var mobile_mode := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
var mode_chosen := false
var click_player : AudioStreamPlayer
var music_player :AudioStreamPlayer
var music_tween : Tween
var stage_overrides := {}
var unlocked_stickers := {}
var stages_played := {}
var songs_played := {}
const SPEEDS := [0.75, 1.0, 1.25, 1.5]
var play_speed := 1.0


func _load_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	return cfg

func _ready() -> void:
	var cfg := _load_cfg()
	if cfg.has_section("best"):
		for k in cfg.get_section_keys("best"):
			best[k] = cfg.get_value("best", k, 0)
	if cfg.has_section("stars"):
		for k in cfg.get_section_keys("stars"):
			stars[k] = cfg.get_value("stars", k, 0)
	volume = cfg.get_value("settings", "volume", 1.0)
	offset_ms = cfg.get_value("settings", "offset_ms", 0)
	healthbar_enabled = cfg.get_value("settings", "healthbar_enabled", true)
	guitar_sfx = cfg.get_value("settings", "guitar_sfx", true)
	if cfg.has_section("stages"):
		for k in cfg.get_section_keys("stages"):
			stage_overrides[k] = str(cfg.get_value("stages", k, "sunset"))
	if cfg.has_section("stickers"):
		for k in cfg.get_section_keys("stickers"):
			if cfg.get_value("stickers", k, false):
				unlocked_stickers[k] = true
	if cfg.has_section("stages_played"):
		for k in cfg.get_section_keys("stages_played"):
			if cfg.get_value("stages_played", k, false):
				stages_played[k] = true
	if cfg.has_section("songs_played"):
		for k in cfg.get_section_keys("songs_played"):
			if cfg.get_value("songs_played", k, false):
				songs_played[k] = true
	get_tree().set_quit_on_go_back(false)
	apply_volume()
	load_custom_songs()
	
	click_player = AudioStreamPlayer.new()
	click_player.stream = load("res://ui_click.wav")
	click_player.volume_db = -8.0
	add_child(click_player)
	
	var theme: AudioStreamOggVorbis = load("res://menu_theme.ogg")
	theme.loop = true
	music_player = AudioStreamPlayer.new()
	music_player.stream = theme
	music_player.volume_db = -40.0
	add_child(music_player)
	_fade_music(true)
	extract_covers()


func save_best() -> void:
	var cfg := _load_cfg()
	for k in best:
		cfg.set_value("best", k, best[k])
	for k in stars:
		cfg.set_value("stars", k, stars[k])
	cfg.save(SAVE_PATH)
	
func save_settings() -> void:
	var cfg := _load_cfg()
	cfg.set_value("settings", "volume", volume)
	cfg.set_value("settings", "offset_ms", offset_ms)
	cfg.set_value("settings", "healthbar_enabled", healthbar_enabled)
	cfg.set_value("settings", "guitar_sfx", guitar_sfx)
	cfg.save(SAVE_PATH)
	
func forget_scores(key: String) -> void:
	best.erase(key)
	stars.erase(key)
	var cfg := _load_cfg()
	if cfg.has_section_key("best", key):
		cfg.erase_section_key("best", key)
	if cfg.has_section_key("stars", key):
		cfg.erase_section_key("stars", key)
	cfg.save(SAVE_PATH)

func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.001)))
	
func load_custom_songs() -> void:
	custom_songs = []
	if not FileAccess.file_exists(SONGS_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SONGS_PATH))
	if typeof(data) !=TYPE_ARRAY:
		return
	for s in data:
		if typeof(s) == TYPE_DICTIONARY and s.has("id") and s.has("audio") and FileAccess.file_exists(s["audio"]):
			s["custom"] = true
			custom_songs.append(s)
			
func extract_covers() -> void:
	if not can_publish():
		return
	var dir := ProjectSettings.globalize_path("res://covers")
	DirAccess.make_dir_recursive_absolute(dir)
	for s in builtin_songs:
		var audio: String = s.audio
		var ext := audio.get_extension().to_lower()
		if ext != "mp3" and ext != "flac":
			continue
		var out := "%s/%s.png" % [dir, s.id]
		if FileAccess.file_exists(out):
			continue
		var src := ProjectSettings.globalize_path(audio)
		if not FileAccess.file_exists(src):
			continue
		var tags: Dictionary = AUDIO_TAGS.read_tags(src)
		var img: Image = tags["cover"]
		if img == null:
			continue
		var side := mini(img.get_width(), img.get_height())
		var square := img.get_region(Rect2i(int((img.get_width() - side) / 2.0), int((img.get_height() - side) / 2.0), side, side))
		square.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		square.save_png(out)
			
func all_songs() -> Array:
	var shipped := builtin_songs.filter(func(s): return ResourceLoader.exists(s.audio))
	return shipped + custom_songs

func can_publish() -> bool:
	return OS.has_feature("editor")
	
func publish_chart(song: Dictionary, chart: Dictionary, diff_key: String) -> bool:
	if not can_publish() or song.custom or not chart.has("path"):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(chart.path))
	if typeof(data) != TYPE_DICTIONARY or not data.has("notes"):
		return false
	var dir := ProjectSettings.globalize_path(PREMADE_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var out:= FileAccess.open("%s/%s_%s.json" % [dir, song.id, diff_key], FileAccess.WRITE)
	if out == null:
		return false
	out.store_string(JSON.stringify({"notes": data["notes"]}, "\t"))
	out.close()
	return true

func _detect_audio_ext(path: String) -> String:
	var ext := path.get_extension().to_lower()
	if ext in ["mp3", "ogg", "wav", "flac"]:
		return ext
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ext
	var b := f.get_buffer(12)
	f.close()
	if b.size() >= 4:
		var head := b.slice(0, 4).get_string_from_ascii()
		if head == "fLaC":
			return "flac"
		if head == "OggS":
			return "ogg"
		if head == "RIFF":
			return "wav"
		if head.begins_with("ID3") or (b[0] == 0xFF and (b[1] & 0xE0) == 0xE0):
			return "mp3"
	return ext

func load_stream(path: String) -> AudioStream:
	if path.begins_with("res://"):
		return load(path)
	var ext := _detect_audio_ext(path)
	if ext == "mp3":
		var s := AudioStreamMP3.new()
		s.data = FileAccess.get_file_as_bytes(path)
		return s
	if ext == "ogg":
		return AudioStreamOggVorbis.load_from_file(path)
	if ext == "wav":
		return AudioStreamWAV.load_from_file(path)
	if ext == "flac":
		if ClassDB.class_exists(&"AudioStreamFLAC"):
			var s = ClassDB.instantiate(&"AudioStreamFLAC")
			if s.has_method("load_from_file"):
				return s.call("load_from_file", path)
			s.set("data", FileAccess.get_file_as_bytes(path))
			return s
		if OS.get_name() == "Android":
			push_error("FLAC on Android requires the Xiph Audio addon. I think.")
			return null
		var cache_dir := "user://flac_cache"
		DirAccess.make_dir_recursive_absolute(cache_dir)
		var cache_wav := "%s/%s.wav" % [cache_dir, str(path.hash())]
		if not FileAccess.file_exists(cache_wav):
			var out_arr := []
			var code := OS.execute("ffmpeg", [
				"-y", "-i", ProjectSettings.globalize_path(path),
				"-acodec", "pcm_s16le", ProjectSettings.globalize_path(cache_wav)
			], out_arr, true)
			if code != 0:
				push_error("FLAC needs the Xiph Audio Streams addon or ffmpeg installed.")
				return null
		return AudioStreamWAV.load_from_file(cache_wav)
	push_error("Unsupported audio format: " + path)
	return null
	
func chart_dir(song_id: String) -> String:
	return "%s/%s" % [CHARTS_DIR, song_id]
	
func charts_for(song: Dictionary) -> Array:
	var list := []
	for d in DIFFICULTIES:
		var chart := {"key": d.key, "name": d.name, "custom": false, "settings": d}
		var premade := "%s/%s_%s.json" % [PREMADE_DIR, song.id, d.key]
		if FileAccess.file_exists(premade):
			chart["path"] = premade
		list.append(chart)
	list.append_array(custom_charts(song))
	return list
	
func custom_charts(song: Dictionary) -> Array:
	var list := []
	var dir := chart_dir(song.id)
	if not DirAccess.dir_exists_absolute(dir):
		return list
	var files := DirAccess.get_files_at(dir)
	files.sort()
	for f in files:
		if f.get_extension().to_lower() !="json":
			continue
		var path := "%s/%s" % [dir, f]
		list.append({
			"key": "custom_" + f.get_basename(),
			"name": _read_chart_name(path, f.get_basename()),
			"custom": true,
			"path": path,
			"settings": {"px_per_beat": 120.0},
		})
	return list
	
func _read_chart_name(path: String, fallback: String) -> String:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) == TYPE_DICTIONARY and data.has("name"):
		return str(data["name"])
	return fallback
	
func save_recorded_chart(song: Dictionary, chart_name: String, notes: Array) -> String:
	var dir := chart_dir(song.id)
	DirAccess.make_dir_recursive_absolute(dir)
	
	var shown := chart_name.strip_edges()
	if shown == "":
		shown = "Chart"
	var base := shown.validate_filename()
	if base == "":
		base = "chart"
		
	var path := "%s/%s.json" % [dir, base]
	var n := 2
	while FileAccess.file_exists(path):
		path = "%s/%s %d.json" % [dir, base, n]
		n += 1
		
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(JSON.stringify({"name": shown, "notes": notes}, "\t"))
	file.close()
	unlock_sticker("pencil")
	return path
	
func rename_chart(path: String, new_name: String) -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return
	data["name"] = new_name.strip_edges()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()
		
func delete_chart(chart: Dictionary, song: Dictionary) -> void:
	DirAccess.remove_absolute(chart.path)
	forget_scores("%s:%s" % [song.id, chart.key])
	

func start_chart(song: Dictionary, chart: Dictionary) -> void:
	current_song = song
	current_chart = chart
	current = "%s:%s" % [song.id, chart.key]
	recording = false
	goto("res://main.tscn")

func level() -> Dictionary:
	var lvl := {
		"audio": current_song.audio,
		"bpm": current_song.bpm,
		"start": 4.0,
		"px_per_beat": 120.0,
		"step": 1.0,
		"density": 0.9,
		"rng_seed": 1,
	}
	lvl.merge(current_chart.get("settings", {}), true)
	lvl["name"] = current_chart.get("name", "Recording")
	lvl["rng_seed"] = int(lvl["rng_seed"]) + str(current_song.id).hash()
	if current_chart.has("path"):
		lvl["chart"] = current_chart.path
	return lvl

#func start_level(index: int) -> void:
#	current = index
#	recording = false
#	goto("res://main.tscn")

func goto(path: String) -> void:
	menu_stage = "sunset"
	get_tree().paused = false
	_fade_music(path != "res://main.tscn")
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
				
				if lvl.get("chord_chance", 0.0) > 0.0 and rng.randf() < lvl.chord_chance:
					var other := (lane + 1 + rng.randi() % 3) % 4
					if free_at[other] <= beat:
						lanes[other].append({"beat": beat, "len": 0.0, "state": "wait"})
						free_at[other] = beat + 0.5
		beat += lvl.step
	return lanes

func make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func make_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 56)
	b.add_theme_font_size_override("font_size", 26)
	
	b.add_theme_stylebox_override("normal", _style_box(Color("f1dcb4"), Color("c9a66b")))
	b.add_theme_stylebox_override("hover", _style_box(Color("fff4e0"), Color("ffb26b")))
	b.add_theme_stylebox_override("pressed", _style_box(Color("d9bd8a"), Color("a8844a")))
	var focus := _style_box(Color(0, 0, 0, 0), Color("ff7ab0"))
	focus.set_border_width_all(4)
	focus.shadow_size = 0
	b.add_theme_stylebox_override("focus", focus)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, INK)
	
	b.pressed.connect(_click)
	b.pressed.connect(callback)
	return b

func make_screen(parent: Control, title: String, title_size: int = 56) -> VBoxContainer:
	var bg: Control = MENU_BG.new()
	bg.name = "MenuBg"
	parent.add_child(bg)
	bg.set("stage", menu_stage)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var center := CenterContainer.new()
	parent.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)
	
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	box.add_child(make_label(title, title_size, CREAM))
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
		push_error("Chart has no notes list: " + path)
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

func start_recording(song: Dictionary) -> void:
	current_song = song
	current_chart = {}
	current = ""
	recording = true
	goto("res://main.tscn")

func save_custom_songs() -> void:
	var file := FileAccess.open(SONGS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(custom_songs, "\t"))
	file.close()
	
func add_custom_song(src: String, title: String, artist: String, bpm: float, cover: Image, stage: String = "sunset") -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(src)
	if bytes.is_empty():
		return{}
		
	var id := "c%d" % int(Time.get_unix_time_from_system())
	DirAccess.make_dir_recursive_absolute(SONG_FILES_DIR)
	var ext := _detect_audio_ext(src)
	if ext == "":
		ext = "mp3"
	var dst := "%s/%s.%s" % [SONG_FILES_DIR, id, ext]
	var out := FileAccess.open(dst, FileAccess.WRITE)
	if out == null:
		return {}
	out.store_buffer(bytes)
	out.close()
		
	var song := {"id": id, "title": title, "artist": artist, "audio": dst, "bpm": bpm, "stage": stage, "custom": true}
	custom_songs.append(song)
	save_custom_songs()
	if cover != null:
		save_cover(song, cover)
	unlock_sticker("pencil")
	return song
	
func song_stage(song: Dictionary) -> String:
	var id := str(song.get("id", ""))
	if stage_overrides.has(id):
		return str(stage_overrides[id])
	return str(song.get("stage", "sunset"))
	
func set_song_stage(song: Dictionary, stage_name: String) -> void:
	var id := str(song.get("id", ""))
	stage_overrides[id] = stage_name
	song["stage"] = stage_name
	if current_song.get("id", "") == id:
		current_song["stage"] = stage_name
	if song.get("custom", false):
		save_custom_songs()
	var cfg := _load_cfg()
	cfg.set_value("stages", id, stage_name)
	cfg.save(SAVE_PATH)
	
func unlock_sticker(id: String) -> bool:
	if unlocked_stickers.has(id):
		return false
	unlocked_stickers[id] = true
	var cfg := _load_cfg()
	cfg.set_value("stickers", id, true)
	cfg.save(SAVE_PATH)
	return true
	
func check_stickers_after_play(rank: String, max_combo: int, misses: int, stage_name: String) -> Array:
	var newly := []
	if unlock_sticker("graham"):
		newly.append("graham")
	if rank == "S" and unlock_sticker("shuttlecock"):
		newly.append("shuttlecock")
	if max_combo >= 25 and unlock_sticker("skate"):
		newly.append("skate")
	if guitar_sfx and rank in ["S", "A", "B"] and unlock_sticker("pick"):
		newly.append("pick")
	if misses == 0 and unlock_sticker("white_chocolate"):
		newly.append("white_chocolate")
	if rank in ["S", "A"] and unlock_sticker("comb"):
		newly.append("comb")
	if not stages_played.has(stage_name):
		stages_played[stage_name] = true
		var cfg := _load_cfg()
		cfg.set_value("stages_played", stage_name, true)
		cfg.save(SAVE_PATH)
	if stages_played.size() >= 3 and unlock_sticker("gem"):
		newly.append("gem")
	var song_id := str(current_song.get("id", ""))
	if song_id != "" and not songs_played.has(song_id):
		songs_played[song_id] = true
		var cfg2 := _load_cfg()
		cfg2.set_value("songs_played", song_id, true)
		cfg2.save(SAVE_PATH)
	if songs_played.size() >= 5 and unlock_sticker("headphones"):
		newly.append("headphones")
	if str(current_chart. get("key", "")) == "hard" and unlock_sticker("vinyl"):
		newly.append("vinyl")
	if max_combo >= 50 and unlock_sticker("cassette"):
		newly.append("cassette")
	if song_id == "xs" and rank == "S" and unlock_sticker("candle"):
		newly.append("candle")
	return newly
		
func delete_song(song: Dictionary) -> void:
	if not song.custom:
		return
	DirAccess.remove_absolute(song.audio)
	remove_cover(song)
	
	var dir := chart_dir(song.id)
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute("%s/%s" % [dir, f])
		DirAccess.remove_absolute(dir)
		
	for k in best.keys() + stars.keys():
		if str(k).begins_with(song.id + ":"):
			forget_scores(str(k))
				
	custom_songs = custom_songs.filter(func(s): return s.id != song.id)
	save_custom_songs()
	
func cover_path(song: Dictionary) -> String:
	return "%s/%s.png" % [COVERS_DIR, song.id]
		
func save_cover(song: Dictionary, img: Image) -> void:
	var side := mini(img.get_width(), img.get_height())
	var square := img.get_region(Rect2i(int((img.get_width() - side) / 2.0) , int((img.get_height() - side) / 2.0), side, side))
	square.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(COVERS_DIR)
	square.save_png(cover_path(song))
	cover_cache.erase(song.id)
		
func remove_cover(song: Dictionary) -> void:
	if FileAccess.file_exists(cover_path(song)):
		DirAccess.remove_absolute(cover_path(song))
	cover_cache.erase(song.id)
	
func cover_texture(song: Dictionary) -> Texture2D:
	if cover_cache.has(song.id):
		return cover_cache[song.id]
	var tex: Texture2D = null
	if FileAccess.file_exists(cover_path(song)):
		var img := Image.load_from_file(cover_path(song))
		if img != null:
			tex = ImageTexture.create_from_image(img)
			
	else:
		var shipped := "res://covers/%s.png" % song.id
		if ResourceLoader.exists(shipped):
			tex = load(shipped)
	cover_cache[song.id] = tex
	return tex
		
func make_cover(song: Dictionary, px: int) -> Control:
	var tex := cover_texture(song)
	if tex != null:
		var rect := TextureRect.new()
		rect.texture = tex
		rect.custom_minimum_size = Vector2(px, px)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		return rect
		
	var blank := ColorRect.new()
	blank.color = Color("2b2f8f")
	blank.custom_minimum_size = Vector2(px, px)
	var letter := make_label(str(song.title).substr(0, 1).to_upper(), int(px * 0.5), Color(1, 1, 1, 0.5))
	blank.add_child(letter)
	letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return blank
	
func pick_file(parent: Node, filter: String, callback: Callable) -> void:
	var dlg := FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.use_native_dialog = true
	if OS.get_name() == "Android" and filter.contains("*.mp3"):
		dlg.filters = PackedStringArray(["audio/* ; Audio files"])
	else:
		dlg.filters = PackedStringArray([filter])
	var cleanup := func(): get_tree().create_timer(0.3).timeout.connect(dlg.queue_free)
	dlg.file_selected.connect(callback)
	dlg.file_selected.connect(func(_p): cleanup.call())
	dlg.canceled.connect(cleanup)
	parent.add_child(dlg)
	dlg.popup_centered_ratio(0.7)

func _style_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	return sb
	
func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.04, 0.17, 0.78)
	sb.border_color = Color(1.0, 0.96, 0.88, 0.5)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(26)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 18
	sb.content_margin_bottom = 22
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 18
	return sb
	
func _click() -> void:
	click_player.play()

func _fade_music(on: bool) -> void:
	if music_tween != null and music_tween.is_valid():
		music_tween.kill()
	music_tween = create_tween()
	if on:
		if not music_player.playing:
			music_player.volume_db = -40.0
			music_player.play()
		music_tween.tween_property(music_player, "volume_db", MUSIC_DB, 1.2)
	else:
		music_tween.tween_property(music_player, "volume_db", -40.0, 0.6)
		music_tween.tween_callback(music_player.stop)
