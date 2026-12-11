extends Control

const SKY_TOP := Color("1b1340")
const SKY_MID := Color("c0607a")
const SKY_LOW := Color("ffb36b")
const CREAM := Color("fff4e0")
const STAGES := preload("res://stages.gd")
const ELEMENTS := [
	Color("ff7a45"),
	Color("4cc9f0"),
	Color("7ee8c8"),
	Color("c77dff"),
	Color("9ee37d"),
	Color("bdefff"),
	Color("ffd166"),
]

var time := 0.0
var stars := []
var doodles := []
var stage := "sunset"



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for k in 50:
		stars.append({
			"pos": Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720)),
			"speed": rng.randf_range(4.0, 14.0),
			"size": rng.randf_range(2.0, 6.0),
			"phase": rng.randf_range(0.0, TAU),
			"col": ELEMENTS[rng.randi() % ELEMENTS.size()],
		})
	for k in 14:
		doodles.append({
			"pos": Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720)),
			"kind": k % 4,
			"size": rng.randf_range(26.0, 44.0),
			"speed": rng.randf_range(8.0, 20.0),
			"spin": rng.randf_range(-0.4, 0.4),
			"phase": rng.randf_range(0.0, TAU),
		})
	add_child(preload("res://skate_cameo.gd"). new())


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	time += delta
	for s in stars:
		var pos: Vector2 = s["pos"]
		pos.x -= s["speed"] * delta
		if pos.x < -10.0:
			pos.x = 1290.0
		s["pos"] = pos
	for d in doodles:
		var pos: Vector2 = d["pos"]
		pos.y -= d["speed"] * delta
		if pos.y < -60.0:
			pos.y = 780.0
		d["pos"] = pos
	queue_redraw()

func _draw() -> void:
	if stage != "sunset":
		STAGES.draw(self, stage, time, time * 1.6, 0.0)
		return
	var w := size.x
	var h := size.y
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.55), Vector2(0, h * 0.55)]),
		PackedColorArray([SKY_TOP, SKY_TOP, SKY_MID, SKY_MID]))
	draw_polygon(
		PackedVector2Array([Vector2(0, h * 0.55), Vector2(w, h * 0.55), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([SKY_MID, SKY_MID, SKY_LOW, SKY_LOW]))
		
	var sun := Vector2(w * 0.5, h * 0.62)
	var breathe := 0.5 + 0.5 * sin(time * 1.5)
	for k in 8:
		draw_circle(sun, 130.0 + k * 30.0 + breathe * 8.0, Color(1.0, 0.85, 0.6, 0.06))
	draw_circle(sun, 130.0 + breathe * 5.0, Color(1.0, 0.93, 0.78, 0.9))
	
	for s in stars:
		var tw := 0.5 + 0.5 * sin(time * 2.0 + s["phase"])
		var c: Color = s["col"]
		c.a = 0.25 + 0.55 * tw
		_draw_sparkle(s["pos"], s["size"] * (0.6 + 0.6 * tw), c)
		
	for d in doodles:
		_draw_doodle(d)
		
	
func _draw_sparkle(center: Vector2, rad: float, color: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0, -rad),
		center + Vector2(rad * 0.22, -rad * 0.22),
		center + Vector2(rad, 0),
		center + Vector2(rad * 0.22, rad * 0.22),
		center + Vector2(0, rad),
		center + Vector2(-rad * 0.22, rad * 0.22),
		center + Vector2(-rad, 0),
		center + Vector2(-rad * 0.22, -rad * 0.22),
	])
	draw_colored_polygon(pts, color)
	
func _draw_doodle(d: Dictionary) -> void:
	var s: float = d["size"]
	var rot: float = sin(time * 0.5 + d["phase"]) * 0.4 + time * d["spin"] * 0.2
	var c := Color(CREAM, 0.2 + 0.1 * sin(time + d["phase"]))
	draw_set_transform(d["pos"], rot)
	match int(d["kind"]):
		0:
			draw_arc(Vector2.ZERO, s, 0.0, TAU, 32, c, 2.0)
			for k in 3:
				var a := k * TAU / 3.0
				var ctr := Vector2(cos(a), sin(a)) * s * 1.2
				draw_arc(ctr, s * 0.95, a + PI - 0.8, a + PI + 0.8, 14, c, 2.0)
		1:
			draw_arc(Vector2(0, s * 0.7), s * 0.3, 0.0, TAU, 16, c, 2.0)
			draw_polyline(PackedVector2Array([
				Vector2(-s * 0.28, s * 0.5), Vector2(-s * 0.8, -s * 0.8),
				Vector2(s * 0.8, -s * 0.8), Vector2(s * 0.28, s * 0.5)]), c, 2.0)
			draw_line(Vector2(0, s * 0.4), Vector2(0, -s * 0.8), c, 2.0)
			draw_line(Vector2(-s * 0.14, s * 0.45), Vector2(-s * 0.4, -s * 0.8), c, 2.0)
			draw_line(Vector2(s * 0.14, s * 0.45), Vector2(s * 0.4, -s * 0.8), c, 2.0)
		2:
			draw_polyline(PackedVector2Array([
				Vector2(0, s), Vector2(-s * 0.85, -s * 0.6),
				Vector2(s * 0.85, -s * 0.6), Vector2(0, s)]), c, 2.0)
				
		3:
			draw_arc(Vector2(0, s * 0.6), s * 0.28, 0.0, TAU, 16, c, 2.0)
			draw_line(Vector2(s * 0.28, s * 0.6), Vector2(s * 0.28, -s * 0.8), c, 2.0)
			draw_line(Vector2(s * 0.28, -s * 0.8), Vector2(s * 0.7, -s * 0.4), c, 2.0)
	draw_set_transform(Vector2.ZERO)
