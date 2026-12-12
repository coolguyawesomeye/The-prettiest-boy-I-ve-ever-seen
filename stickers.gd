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
	"vinyl",
	"headphones",
	"cassette",
	"candle",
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
		"hint": "Hit a 25+ Rally in any song.",
	},
	"pick": {
		"name": "Acoustic Pick",
		"hint": "Finish with Guitar sounds ON and B rank+.",
	},
	"white_chocolate": {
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
	"vinyl": {
		"name": "Gold Vinyl",
		"hint": "Clear a Hard chart.",
	},
	"headphones": {
		"name": "Studio Cans",
		"hint": "Finish 5 different songs.",
	},
	"cassette":{
		"name": "Mixtape",
		"hint": "Hit a 50+ Rally in any song.",
	},
	"candle": {
		"name": "Birthday Candle",
		"hint": "Earn an S rank (95%+) on X's.",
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
			_draw_pencil(c, unlocked, center, rad)
		"gem":
			_draw_gem(c, unlocked, t)
		"vinyl":
			_draw_vinyl(c, unlocked, t)
		"headphones":
			_draw_headphones(c, unlocked)
		"cassette":
			_draw_cassette(c, unlocked)
		"candle":
			_draw_candle(c, unlocked, t)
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
	
static func _draw_white_chocolate(c: CanvasItem, u: bool) -> void:
	var bar := _tint(Color("fff3d6"), u)
	var line := _tint(Color("d9c096"), u)
	var foil := _tint(Color("c77dff"), u)
	c.draw_rect(Rect2(-24, -28, 48, 56), bar)
	c.draw_rect(Rect2(-24, -28, 48, 56), line, false, 2.0)
	c.draw_line(Vector2(0, -26), Vector2(0, 12), line, 2.0)
	for y in [-14.0, 0.0]:
		c.draw_line(Vector2(-22, y), Vector2(22, y), line, 2.0)
	c.draw_colored_polygon(
		PackedVector2Array([Vector2(-26, 8), Vector2(26, 4), Vector2(26, 30), Vector2(-26, 30)]),
		foil)
		
static func _draw_comb(c: CanvasItem, u: bool) -> void:
	var col := _tint(Color("ffb26b"), u)
	c.draw_rect(Rect2(-28, -14, 56, 10), col)
	for i in 10:
		var x := -24.0 + i * 5.3
		c.draw_line(Vector2(x, -4), Vector2(x, 18), col, 2.5)
		
static func _draw_pencil(c: CanvasItem, u: bool, center: Vector2, rad: float) -> void:
	c.draw_set_transform(center, -0.55, Vector2.ONE * (rad / 48.0))
	c.draw_rect(Rect2(-26, -6, 10, 12), _tint(Color("ff7ab0"), u))
	c.draw_rect(Rect2(-16, -6, 6, 12), _tint(Color("c8ccd4"), u))
	c.draw_rect(Rect2(-10, -6, 30, 12), _tint(Color("ffd166"), u))
	c.draw_colored_polygon(
		PackedVector2Array([Vector2(20, -6), Vector2(32, 0), Vector2(20, 6)]),
		_tint(Color("f5d7b0"), u))
	c.draw_colored_polygon(
		PackedVector2Array([Vector2(28, -2), Vector2(33, 0), Vector2(28, 2)]),
		_tint(Color("2b2338"), u))
	c.draw_set_transform(Vector2.ZERO)
	
static func _draw_gem(c: CanvasItem, u: bool, t: float) -> void:
	var outer := _tint(Color("4cc9f0").lerp(Color("c77dff"), 0.5 + 0.5 * sin(t * 2.0)), u)
	var inner := _tint(Color("9ee37d").lerp(Color("ffd166"), 0.5 + 0.5 * cos(t * 2.0)), u)
	var pts := PackedVector2Array([Vector2(0, -28), Vector2(22, 0), Vector2(0, 28), Vector2(-22, 0)])
	c.draw_colored_polygon(pts, outer)
	c.draw_colored_polygon(
		PackedVector2Array([Vector2(0, -14), Vector2(11, 0), Vector2(0, 14), Vector2(-11, 0)]),
		inner)
	c.draw_polyline(pts, _tint(CREAM, u), 2.0)

static func _draw_vinyl(c: CanvasItem, u: bool, t: float) -> void:
	var disc := _tint(Color("221c35"), u)
	var groove := _tint(Color("4c3f6e"), u)
	var label := _tint(Color("ffd166"), u)
	c.draw_circle(Vector2.ZERO, 28.0, disc)
	c.draw_arc(Vector2.ZERO, 23.0, 0.0, TAU, 32, groove, 1.5)
	c.draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 32, groove, 1.5)
	c.draw_circle(Vector2.ZERO, 10.0, label)
	c.draw_circle(Vector2.ZERO, 3.0, _tint(INK, u))
	var a := t * 1.5
	c.draw_arc(Vector2.ZERO, 20.0, a, a + 0.7, 10, _tint(Color(1, 1, 1, 0.45), u), 2.0)
	
static func _draw_headphones(c: CanvasItem, u: bool) -> void:
	var band := _tint(Color("4cc9f0"), u)
	var pad := _tint(Color("ff6b8b"), u)
	c.draw_arc(Vector2(0, 2), 22.0, PI, TAU, 24, band, 5.0)
	c.draw_rect(Rect2(-26, 0, 10, 20), pad)
	c.draw_rect(Rect2(16, 0, 10, 20), pad)
	c.draw_rect(Rect2(-28, 3, 4, 14), _tint(CREAM, u))
	c.draw_rect(Rect2(24, 3, 4, 14), _tint(CREAM, u))
	
static func _draw_cassette(c: CanvasItem, u: bool) -> void:
	var shell := _tint(Color("c77dff"), u)
	var label := _tint(CREAM, u)
	var reel := _tint(INK, u)
	c.draw_rect(Rect2(-28, -18, 56, 36), shell)
	c.draw_rect(Rect2(-28, -18, 56, 36), _tint(CREAM, u), false, 2.0)
	c.draw_rect(Rect2(-22, -12, 44, 18), label)
	c.draw_circle(Vector2(-10, -3), 5.0, reel)
	c.draw_circle(Vector2(10, -3), 5.0, reel)
	c.draw_rect(Rect2(-16, 10, 32, 6), reel)
	
static func _draw_candle(c: CanvasItem, u: bool, t: float) -> void:
	var wax := _tint(Color("fff4e0"), u)
	var stripe := _tint(Color("ff6b8b"), u)
	var flame := _tint(Color("ffd166"), u)
	c.draw_rect(Rect2(-8, -6, 16, 32), wax)
	c.draw_line(Vector2(-8, 4), Vector2(8, 2), stripe, 4.0)
	c.draw_line(Vector2(-8, 16), Vector2(8, 10), stripe, 4.0)
	c.draw_line(Vector2(0, -6), Vector2(0, -12), _tint(INK, u), 2.0)
	var sway := sin(t * 7.0) * 2.0
	c.draw_colored_polygon(
		PackedVector2Array([Vector2(0, -12), Vector2(-6, -20), Vector2(sway, -30), Vector2(6, -20)]),
		flame)
