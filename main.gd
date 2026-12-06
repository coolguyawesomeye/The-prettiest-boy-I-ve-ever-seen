extends Node2D

var score := 0
var combo := 0
var flash := [0.0, 0.0, 0.0, 0.0]

const LANE_COLORS = [
	Color("ff4d6d"),
	Color("ffd166"),
	Color("06d6a0"),
	Color("4cc9f0"),
]

var notes = [
	[],
	[],
	[],
	[]
]


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for beat in range(4, 200, 2):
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


func _draw() -> void:
	var font = ThemeDB.fallback_font
	
	draw_rect(Rect2(0, 0, 1280, 720), Color.DARK_BLUE)
	
	for i in 4:
		var x = 100 * i + 200
		draw_rect(Rect2(x, 0, 100, 720), Color(0, 0, 0, 0.35))
		var glow = LANE_COLORS[i]
		glow.a = flash[i] * 0.4
		draw_rect(Rect2(x, 0, 100, 620), glow)
		
		
	for i in 5:
		var start = Vector2(100 * i + 200, 0)
		var end = Vector2(100 * i + 200, 720)
		draw_line(start, end, Color.WHITE)
		if i < 4:
			var label_pos = Vector2(100 * (i+0.5) + 200, 620 + 30)
			draw_string(font, label_pos, str(i+1), HORIZONTAL_ALIGNMENT_CENTER, -1, 32, LANE_COLORS[i])
	var judge_start = Vector2(200,620)
	var judge_end = Vector2(100 * 4 + 200, 620)
	draw_line(judge_start, judge_end, Color.WHITE)
	for i in 4:
		for note in notes[i]:
			var y = 620 + 100 * ($Conductor.beat - note)
			if y < -20 or y > 740:
				continue
			var rect = Rect2(100 * i + 206, y - 12, 18, 24)
			draw_rect(rect, LANE_COLORS[i])
			draw_rect(rect, Color.WHITE, false, 2)
		draw_string(font, Vector2(60,60), "Score: " + str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 36)
	if combo > 1:
		draw_string(font, Vector2(200,300), str(combo) + " combo", HORIZONTAL_ALIGNMENT_CENTER, 400, 40, Color("ffd166"))
	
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
