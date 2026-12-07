extends Node2D

const LEFT_X := 440
const LANE_W := 100
const JUDGE_Y := 620
const CELL := 22

const PERFECT_WINDOW := 0.07
const GOOD_WINDOWS := 0.12
const BAD_WINDOW := 0.18

const JUDGEMENTS = {
	"PERFECT": {"points": 300, "acc": 1.0, "color": Color("4cc9f0")},
	"GOOD": {"points": 200, "acc": 0.7, "color": Color("06d6a0")},
	"BAD": {"points": 50, "acc": 0.3, "color": Color("ff9f1c")},
	"MISS": {"points": 0, "acc": 0.0, "color": Color("ff4d6d")}
}

var score := 0
var combo := 0
var max_combo := 0
var flash := [0.0, 0.0, 0.0, 0.0]
var counts := {"PERFECT": 0, "GOOD": 0, "BAD": 0, "MISS": 0}
var last_judgement := ""
var judgement_timer := 0.0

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


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for beat in range(4, 200, 1):
		notes[randi() % 4].append(beat)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	queue_redraw()
	
	for i in 4:
		flash[i] = max(flash[i] - delta * 4.0, 0.0)
		
		var lane = notes[i]
		while not lane.is_empty():
			var note = lane[0]
			if note <$Conductor.beat - 	0.5:
				lane.pop_front()
				combo = 0
			else:
				break

func _draw_piece(lane: int, y: float) -> void:
	var cells = SHAPES[lane]
	
	var w = 0
	var h = 0
	for c in cells:
		w = max(w, c.x + 1)
		h = max(h, c.y + 1)
		
	var origin = Vector2(
		LEFT_X + LANE_W * lane + LANE_W / 2.0 - w * CELL / 2.0,
		y - h * CELL / 2.0
	)
	
	for c in cells:
		var r = Rect2(origin + Vector2(c) * CELL, Vector2(CELL, CELL)).grow(-1)
		draw_rect(r, LANE_COLORS[lane])
		draw_rect(r, Color.WHITE, false, 2)

func _draw() -> void:
	var font = ThemeDB.fallback_font
	
	draw_rect(Rect2(0, 0, 1280, 720), Color.DARK_BLUE)
	
	for i in 4:
		var x = LEFT_X + LANE_W * i
		draw_rect(Rect2(x, 0, LANE_W, 720), Color(0, 0, 0, 0.35))
		var glow = LANE_COLORS[i]
		glow.a = flash[i] * 0.4
		draw_rect(Rect2(x, 0, LANE_W, JUDGE_Y), glow)
		
		
	for i in 5:
		var x = LEFT_X + LANE_W * i
		draw_line(Vector2(x, 0), Vector2(x, 720), Color.WHITE)
		if i < 4:
			draw_string(font, Vector2(x, JUDGE_Y + 50), str(i+1), HORIZONTAL_ALIGNMENT_CENTER, LANE_W, 32, LANE_COLORS[i])
	draw_line(Vector2(LEFT_X, JUDGE_Y), Vector2(LEFT_X + LANE_W * 4, JUDGE_Y), Color.WHITE, 3)
	
	for i in 4:
		for note in notes[i]:
			var y = JUDGE_Y + 100 * ($Conductor.beat - note)
			if y < -40 or y > 760:
				continue
			_draw_piece(i, y)
	draw_string(font, Vector2(0,280), "SCORE", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 24, Color(1, 1, 1, 0.6))
	draw_string(font, Vector2(0,340), str(score), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 64, Color.WHITE)
	
	var right_x = LEFT_X + LANE_W * 4
	if combo > 1:
		draw_string(font,Vector2(right_x, 280), "COMBO", HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 24, Color(1, 1, 1, 0.6))
		draw_string(font, Vector2(right_x, 340), str(combo), HORIZONTAL_ALIGNMENT_CENTER, LEFT_X, 64, Color("ffd166"))
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("1"):
		_handle_lane_press(0)
	elif event.is_action_pressed("2"):
		_handle_lane_press(1)
	elif event.is_action_pressed("3"):
		_handle_lane_press(2)
	elif event.is_action_pressed("4"):
		_handle_lane_press(3)

func _handle_lane_press(lane: int) -> void:
	var lane_notes = notes[lane]
	if lane_notes.is_empty():
		return
	
	
	var note = lane_notes[0]
	if abs($Conductor.beat - note) < 0.5:
		lane_notes.pop_front()
		score += 1
		combo += 1
		flash[lane] = 1.0
