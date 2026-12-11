extends RefCounted

const CREAM := Color("fff4e0")
const INK := Color("3b2340")

const ORDER := [
	"graham",
	"shuttlecock",
	"skate",
	"pick",
	"white_chocolate",
	"comb",
	"pencil",
	"gem",
]

const INFO := {
	"graham": {
		"name": "Graham Cracker",
		"hint": "Finish your first song.",
	},
	"shuttlecock": {
		"name": "Ace Shuttlecock",
		"hint": "Earn an S rank (95%+) on any chart.",
	},
	"skate": {
		"name": "Roller Skate",
		"hint": "Finish with Guitar sounds ON and B rank+.",
	},
	"pick": {
		"name": "Acoustic Pick",
		"hint": "Finish with Guitar sounds ON and B rank+.",
	},
	"White_chocolate": {
		"name": "White Chocolate",
		"hint": "Flawless run: finish a song with 0 misses.",
	},
	"comb": {
		"name": "Pocket Comb",
		"hint": "Earn a Clutch A rank (90%+) or higher.",
	},
	"pencil": {
		"name": "Sketch Pencil",
		"hint": "Record a custom chart or import a song.",
	},
	"gem": {
		"name": "Element Gem",
		"hint": "Play on 3 different background themes.",
	},
}

static func draw_sticker(c: CanvasItem, id: String, center: Vector2, rad: float, unlocked: bool, t: float = 0.0) -> void:
	c.draw_circle(center + Vector2(0, 3), rad * 0.92, Color(0, 0, 0, 0.25))
	c.draw_circle(center, rad * 0.92, Color(1, 1, 1, 0.08 if not unlocked else 0.14))
	c.draw_arc(center, rad * 0.92, 0.0, TAU, 36, Color(CREAM, 0.18 if not unlocked else 0.55), 2.0)
	
	c.draw_set_transform(center, 0.0, Vector2.ONE * (rad / 48.0))
	match id:
		"graham":
			_draw_graham(c, unlocked)
		"shuttlecock":
			_draw_shuttlecock(c, unlocked)
		"skate":
			_draw_skate(c, unlocked)
		"pick":
			_draw_pick(c, unlocked)
		"white_chocolate":
			_draw_white_chocolate(c, unlocked)
		"comb":
			_draw_comb(c, unlocked)
		"pencil":
			_draw_pencil(c, unlocked)
		"gem":
			_draw_gem(c, unlocked, t)
	c.draw_set_transform(Vector2.ZERO)
	
static func _tint(col: Color, unlocked: bool) -> Color:
	if unlocked:
		return col
	return Color(0.18, 0.14, 0.26, 0.55)
	
static func _draw_graham(c: CanvasItem, u: bool) -> void:
	var body := _tint(Color("d89b56"), u)
	var edge := _tint(Color("f5cb86"), u)
	var dot := _tint(Color("7d4b20"), u)
	c.draw_rect(Rect2(-28, -20, 56, 40), body)
	c.draw_rect(Rect2(-28, -20, 56, 40), edge, false, 2.5)
	c.draw_line(Vector2(0, -18), Vector2(0, 18), dot, 2.0)
	for side in [-14.0, 14.0]:
		for row in [-10.0, 0.0, 10.0]:
			c.draw_circle(Vector2(side - 6.0, row), 1.8, dot)
			c.draw_circle(Vector2(side + 6.0, row), 1.8, dot)
			
static func _draw_shuttlecock(c: CanvasItem, u: bool) -> void:
	var feather := _tint(CREAM, u)
	var cork := _tint(Color("ffd166"), u)
	var band := _tint(Color("ff6b8b"), u)
	c.draw_colored_polygon(
		PackedVector2Array([Vector2(-8, 12), Vector2(-22, -24), Vector2(22, -24), Vector2(8, 12)]),
		feather)
	for x in [-12.0, 0.0, 12.0]:
		c.draw_line(Vector2(x * 0.45, 10), Vector2(x * 1.4, -24), _tint(Color("c9b8a3"), u), 1.6)
	c.draw_line(Vector2(-10, 6), Vector2(10, 6), band, 3.0)
	c.draw_circle(Vector2(0, 18), 10.0, cork)
	
static func _draw_skate(c: CanvasItem, u: bool) -> void:
	var boot := _tint(Color("ff6b8b"), u)
	var sole := _tint(CREAM, u)
	var wheel := _tint(Color("4cc9f0"), u)
	var hub := _tint(Color("ffd166"), u)
	var poly := PackedVector2Array([
		Vector2(-22, 10), Vector2(-22, -22), Vector2(-4, -24),
		Vector2(4, -6), Vector2(24, -2), Vector2(28, 10),
	])
	c.draw_colored_polygon(poly, boot)
	c.draw_polyline(poly, sole, 2.0)
	c.draw_rect(Rect2(-24, 10, 52, 5), sole)
	for wx in [-14.0, 14.0]:
		c.draw_circle(Vector2(wx, 21), 8.0, wheel)
		c.draw_circle(Vector2(wx, 21), 3.0, hub)
		
static func _draw_pick(c: CanvasItem, u: bool) -> void:
	var wood := _tint(Color("c97b43"), u)
	var hi := _tint(Color("f5cb86"), u)
	var pts := PackedVector2Array([
		Vector2(0, 28), Vector2(-24, -6), Vector2(-16, -24),
		Vector2(0, -28), Vector2(16, -24), Vector2(24, -6),
	])
	c.draw_colored_polygon(pts, wood)
	c.draw_polyline(pts, hi, 2.5)
	c.draw_line(Vector2(-10, -8), Vector2(10, -8), hi, 2.0)
	c.draw_line(Vector2(-7, -2), Vector2(7, -2), hi, 2.0)
	
