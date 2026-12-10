extends RefCounted

const W := 1280.0
const H := 720.0
const CREAM := Color("fff4e0")
const PALETTE := [
	Color("ff7a45"),
	Color("4cc9f0"),
	Color("7ee8c8"),
	Color("c77dff"),
	Color("9ee37d"),
	Color("ffd166"),
]

static func draw(c: CanvasItem, kind: String, t: float, beat: float, heat: float) -> void:
	match kind:
		"court":
			_court(c, t, beat)
		"rink":
			_rink(c, t, beat)
		_:
			_sky(c, Color("1b1340"), Color("c0607a"), Color("ffb26b"), 0.55)
	if heat > 0.0:
		c.draw_rect(Rect2(0, 0, W, H), Color(1.0, 0.85, 0.55, heat * 0.08))
			
static func _h(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)
	

static func _sky(c: CanvasItem, top: Color, mid: Color, low: Color, split: float) -> void:
	var y := H * split
	c.draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, y), Vector2(0, y)]),
		PackedColorArray([top, top, mid, mid]))
	c.draw_polygon(
		PackedVector2Array([Vector2(0, y), Vector2(W, y), Vector2(W, H), Vector2(0, H)]),
		PackedColorArray([mid, mid, low, low]))
		
static func _sun(c: CanvasItem, pos: Vector2, r: float, pulse: float) -> void:
	for k in 8:
		c.draw_circle(pos, r + k * 26.0 + pulse * 10.0, Color(1.0, 0.85, 0.6, 0.06))
	c.draw_circle(pos, r + pulse * 6.0, Color(1.0, 0.93, 0.78, 0.9))
	
static func _court(c: CanvasItem, t: float, beat: float) -> void:
	var pulse := 1.0 - fposmod(beat, 1.0)
	_sky(c, Color("2a1a5e"), Color("d9608a"), Color("ffb26b"), 0.6)
	_sun(c, Vector2(640, 430), 110.0, pulse)
	c.draw_polygon(
		PackedVector2Array([Vector2(0, 430), Vector2(W, 430), Vector2(W, H), Vector2(0, H)]),
		PackedColorArray([Color("3a4a6b"), Color("3a4a6b"), Color("14203a"), Color("14203a")]))
	var line_col := Color(CREAM, 0.55)
	var top_l := Vector2(360, 445)
	var top_r := Vector2(920, 445)
	var bot_r := Vector2(1210, H)
	var bot_l := Vector2(70, H)
	c.draw_polyline(PackedVector2Array([bot_l, top_l, top_r, bot_r]), line_col, 3.0)
	c.draw_line(Vector2(640, 445), Vector2(640, H), line_col, 3.0)
	c.draw_line(Vector2(218, 580), Vector2(1062, 580), line_col, 3.0)
	var net_l := 272.0
	var net_r := 1008.0
	var net_top := 450.0
	var net_y := 520.0
	c.draw_rect(Rect2(net_l, net_top, net_r - net_l, net_y - net_top), Color(0.05, 0.05, 0.12, 0.35))
	var gx := net_l
	while gx <= net_r:
		c.draw_line(Vector2(gx, net_top), Vector2(gx, net_y), Color(CREAM, 0.18), 1.0)
		gx += 16.0
	var gy := net_top
	while gy <= net_y:
		c.draw_line(Vector2(net_l, gy), Vector2(net_r, gy), Color(CREAM, 0.18), 1.0)
		gy += 14.0
	c.draw_line(Vector2(net_l, net_top), Vector2(net_r, net_top), Color(CREAM, 0.9), 4.0)
	c.draw_line(Vector2(net_l, net_top - 8.0), Vector2(net_l, net_y + 6.0), Color(CREAM, 0.9), 5.0)
	c.draw_line(Vector2(net_r, net_top - 8.0), Vector2(net_r, net_y + 6.0), Color(CREAM, 0.9), 5.0)
	var cycle := int(floor(t * 0.25))
	var dir := 1.0 if cycle % 2 == 0 else -1.0
	var u := fposmod(t * 0.25, 1.0)
	var sx := lerpf(150.0, 1130.0, u) if dir > 0.0 else lerpf(1130.0, 150.0, u)
	var sy := 360.0 - sin(u * PI) * 170.0
	var p := Vector2(sx, sy)
	var d := Vector2(dir, 1.0)
	c.draw_colored_polygon(
		PackedVector2Array([p + Vector2(-2, -5) * d, p + Vector2(-22, -11) * d, p + Vector2(-22, 11) * d, p + Vector2(-2, 5) * d]),
		Color(CREAM, 0.9))
	c.draw_circle(p, 7.0, Color("ffd166"))

static func _rink(c: CanvasItem, t: float, beat: float) -> void:
	var pulse := 1.0 - fposmod(beat, 1.0)
	_sky(c, Color("140a33"), Color("5b1c78"), Color("c0408a"), 0.6)
	var ball := Vector2(640, 130)
	for k in 12:
		var a := t * 0.35 + k * TAU / 12.0
		var spot := Vector2(640.0 + cos(a) * 520.0, 330.0 + sin(a) * 170.0)
		var col: Color = PALETTE[k % PALETTE.size()]
		c.draw_line(ball, spot, Color(col, 0.05 + pulse * 0.03), 22.0)
		c.draw_circle(spot, 18.0 + pulse * 4.0, Color(col, 0.22))
	c.draw_polygon(
		PackedVector2Array([Vector2(0, 440), Vector2(W, 440), Vector2(W, H), Vector2(0, H)]),
		PackedColorArray([Color("2a1048"), Color("2a1048"), Color("0d0620"), Color("0d0620")]))
	for k in 11:
		var bx := -320.0 + k * 192.0
		c.draw_line(Vector2(640, 440), Vector2(bx, H), Color("ff6bd6", 0.22 + pulse * 0.1), 2.0)
	for i in range(1, 8):
		var fy := 440.0 + 280.0 * pow(i / 7.0, 2.0)
		c.draw_line(Vector2(0,fy), Vector2(W, fy), Color("4cc9f0", 0.2), 2.0)
	c.draw_line(Vector2(640, 0), Vector2(640, 78), Color(CREAM, 0.5), 2.0)
	c.draw_circle(ball, 70.0 + pulse * 6.0, Color(1.0, 0.9, 1.0, 0.8))
	var yy := -42.0
	while yy <= 42.0:
		var hw := sqrt(52.0 * 52.0 - yy * yy)
		var xx := -hw + 7.0
		while xx < hw -7.0:
			var tw := 0.5 + 0.5 * sin(t * 3.0 + xx * 0.25 + yy * 0.4)
			c.draw_rect(Rect2(ball + Vector2(xx - 5.0, yy - 5.0), Vector2(10, 10)), Color(0.9, 0.93, 1.0, 0.25 + 0.6 * tw))
			xx += 14.0
		yy += 14.0
