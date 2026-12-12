extends Control

const CREAM := Color("fff4e0")
const PINK := Color("ff6b8b")
const GOLD := Color("ffc857")

var x := -200.0
var dir := 1.0
var wait := 5.0
var rolling := false
var time := 0.0
var swoosh: AudioStreamPlayer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	swoosh = AudioStreamPlayer.new()
	swoosh.stream = load("res://ui_swoosh.wav")
	swoosh.volume_db = -14.0
	add_child(swoosh)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	time += delta
	if rolling:
		x += 260.0 * dir * delta
		if (dir > 0.0 and x > size.x + 150.0) or (dir < 0.0 and x < -150.0):
			rolling = false
			wait = randf_range(14.0, 24.0)
		queue_redraw()
	else:
		wait -= delta
		if wait <= 0.0:
			rolling = true
			dir = 1.0 if randf() < 0.5 else -1.0
			x = -150.0 if dir > 0.0 else size.x + 150.0
			swoosh.play()
			
func _draw() -> void:
	if not rolling:
		return
	var ground := size.y - 60.0
	draw_set_transform(Vector2(x, ground), 0.0, Vector2(dir, 1.0))
	for i in range(5):
		var p := Vector2(-60.0 - i * 22.0, -14.0 + sin(time * 8.0 + i) * 5.0)
		draw_circle(p, 4.0 - i * 0.6, Color(GOLD, 0.55 - i * 0.1))
	var boot := PackedVector2Array([
		Vector2(-34, -22), Vector2(-34, -64), Vector2(-12, -68),
		Vector2(-4, -44), Vector2(30, -40), Vector2(42, -30), Vector2(42, -22),
	])
	draw_colored_polygon(boot, Color(PINK, 0.8))
	draw_polyline(boot, Color(CREAM, 0.9), 2.0)
	for i in range(3):
		draw_line(Vector2(-24 + i * 10, -58 + i * 5), Vector2(-14 + i * 10, -52 + i * 5), Color(CREAM, 0.9), 2.0)
	draw_rect(Rect2(-36, -24, 76, 6), Color(CREAM, 0.8))
	for wx in [-22.0, 24.0]:
		var c := Vector2(wx, -10.0)
		draw_circle(c, 10.0, Color(CREAM, 0.75))
		draw_circle(c, 4.0, Color(PINK, 0.9))
		var a := x * 0.1
		draw_line(c, c + Vector2(cos(a), sin(a)) * 9.0, Color(GOLD, 0.9), 2.0)
	draw_set_transform(Vector2.ZERO)
