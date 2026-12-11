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
		"bedroom":
			_bedroom(c, t, beat)
		"rooftop":
			_rooftop(c, t, beat)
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
	var rally := [
		[Vector2(260.0, 615.0), Vector2(820.0, 458.0)],
		[Vector2(820.0, 458.0), Vector2(990.0, 615.0)],
		[Vector2(990.0, 615.0), Vector2(460.0, 458.0)],
		[Vector2(460.0, 458.0), Vector2(260.0, 615.0)],
	]
	var cycle := int(floor(t * 0.35)) % rally.size()
	var u := fposmod(t * 0.35, 1.0)
	var from_pt: Vector2 = rally[cycle][0]
	var to_pt: Vector2 = rally[cycle][1]
	var ground := from_pt.lerp(to_pt, u)
	var arc_h := 185.0
	var p := Vector2(ground.x, ground.y - sin(u * PI) * arc_h)
	var vel := (to_pt - from_pt) + Vector2(0.0, -cos(u * PI) * arc_h * PI)
	var sc := lerpf(0.65, 1.25, clampf((ground.y - 445.0) / (H - 445.0), 0.0, 1.0))
	
	c.draw_circle(ground, 9.0 * sc, Color(0.0, 0.0, 0.0, 0.22))
	c.draw_set_transform(p, vel.angle(), Vector2(sc, sc))
	c.draw_colored_polygon(
		PackedVector2Array([Vector2(-2, -5), Vector2(-22, -11), Vector2(-22, 11), Vector2(-2, 5)]),
		Color(CREAM, 0.92))
	c.draw_circle(Vector2.ZERO, 7.0, Color("ffd166"))
	c.draw_set_transform(Vector2.ZERO)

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
	c.draw_circle(ball, 70.0 + pulse * 6.0, Color(1.0, 0.9, 1.0, 0.08))
	c.draw_circle(ball, 52.0, Color("9aa0c8"))
	var yy := -42.0
	while yy <= 42.0:
		var hw := sqrt(52.0 * 52.0 - yy * yy)
		var xx := -hw + 7.0
		while xx < hw -7.0:
			var tw := 0.5 + 0.5 * sin(t * 3.0 + xx * 0.25 + yy * 0.4)
			c.draw_rect(Rect2(ball + Vector2(xx - 5.0, yy - 5.0), Vector2(10, 10)), Color(0.9, 0.93, 1.0, 0.25 + 0.6 * tw))
			xx += 14.0
		yy += 14.0

static func _bedroom(c: CanvasItem, t: float, beat: float) -> void:
	var pulse := 1.0 - fposmod(beat, 1.0)
	c.draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, 600), Vector2(0, 600)]),
		PackedColorArray([Color("1d1030"), Color("1d1030"), Color("5a2e4a"), Color("5a2e4a")]))
	c.draw_rect(Rect2(0, 600, W, H - 600.0), Color("2a1a30"))
	c.draw_line(Vector2(0, 600), Vector2(W, 600), Color(CREAM, 0.15), 2.0)
	
	c.draw_rect(Rect2(150, 130, 280, 300), Color("141a3d"))
	for k in 14:
		var sp := Vector2(160.0 + _h(k, 1.0) * 260.0, 140.0 + _h(k, 2.0) * 130.0)
		c.draw_circle(sp, 1.6, Color(CREAM, 0.3 + 0.5 * (0.5 + 0.5 * sin(t * 2.0 + k))))
	c.draw_circle(Vector2(360, 210), 28.0, Color("fff4d6"))
	c.draw_circle(Vector2(372, 202), 24.0, Color("141a3d"))
	c.draw_rect(Rect2(150, 130, 280, 300), Color(CREAM, 0.8), false, 6.0)
	c.draw_line(Vector2(290, 130), Vector2(290, 430), Color(CREAM, 0.8), 4.0)
	c.draw_line(Vector2(150, 280), Vector2(430, 280), Color(CREAM, 0.8), 4.0)
	
	var lamp := Vector2(980, 360)
	for k in 8:
		c.draw_circle(lamp, 30.0 + k * 34.0 + pulse * 6.0, Color(1.0, 0.8, 0.45, 0.05))
	c.draw_circle(lamp, 16.0, Color("ffe7a8"))
	c.draw_line(Vector2(980, 376), Vector2(980, 600), Color(CREAM, 0.3), 6.0)
	
	var pts := PackedVector2Array()
	var px := 0.0
	while px <= W:
		pts.append(Vector2(px, 38.0 + 26.0 * sin(PI * fposmod(px / 320.0, 1.0))))
		px += 16.0
	c.draw_polyline(pts, Color(CREAM, 0.25), 2.0)
	for i in 17:
		var lx := i * 80.0
		var ly := 38.0 + 26.0 * sin(PI * fposmod(lx / 320.0, 1.0))
		var col: Color = PALETTE[i % PALETTE.size()]
		var tw := 0.6 + 0.4 * sin(t * 2.0 + i)
		c.draw_circle(Vector2(lx, ly), 11.0, Color(col, 0.15 * tw))
		c.draw_circle(Vector2(lx, ly), 4.0, Color(col, 0.9 * tw))
		
	c.draw_set_transform(Vector2(1110, 650), -0.14)
	var wood := Color("c98a4b")
	c.draw_circle(Vector2(0, -60), 50.0, wood)
	c.draw_circle(Vector2(0, -122), 38.0, wood)
	c.draw_circle(Vector2(0, -92), 15.0, Color("2a1a30"))
	c.draw_rect(Rect2(-9, -340, 18, 220), Color("6b3f26"))
	c.draw_rect(Rect2(-13, -372, 26, 36), Color("4a2a18"))
	var vib := sin(t * 60.0) * pulse * 1.5
	for k in 3:
		var sx := -5.0 + k * 5.0 + vib
		c.draw_line(Vector2(sx, -336), Vector2(sx, -70), Color(CREAM, 0.7), 1.0)
	c.draw_set_transform(Vector2.ZERO)
	
	c.draw_colored_polygon(
		PackedVector2Array([Vector2(520, 640), Vector2(700, 632), Vector2(716, 676), Vector2(506, 686)]),
		Color(CREAM, 0.9))
	for k in 4:
		c.draw_line(Vector2(540, 652 + k * 8), Vector2(690, 646 + k * 8), Color(0.23, 0.14, 0.25, 0.35), 1.5)
	c.draw_line(Vector2(730, 660), Vector2(800, 640), Color("ffc857"), 6.0)
	c.draw_line(Vector2(730, 660), Vector2(722, 662), Color("3b2340"), 5.0)
static func _skyline(c: CanvasItem, t: float, sd: float, col: Color, base_y: float, min_h: float, max_h: float, wins: bool) -> void:
	var i := 0
	var x := -20.0
	while x < W:
		var w := 50.0 + _h(sd + i, 1.0) * 50.0
		var h := min_h + _h(sd + i, 2.0) * (max_h - min_h)
		c.draw_rect(Rect2(x, base_y - h, w, h + 200.0), col)
		if wins:
			var wy := base_y - h + 14.0
			while wy < base_y - 12.0:
				var wx := x + 8.0
				while wx < x + w - 12.0:
					if _h(wx * 0.37 + sd, wy * 0.21 + floor(t * 0.15)) > 0.62:
						c.draw_rect(Rect2(wx, wy, 6.0, 8.0), Color("ffd98a", 0.75))
					wx += 14.0
				wy += 18.0
		x += w + 4.0
		i += 1
		
static func _rooftop(c: CanvasItem, t: float, beat: float) -> void:
	var pulse := 1.0 - fposmod(beat, 1.0)
	_sky(c, Color("241a52"), Color("d9608a"), Color("ffb26b"), 0.6)
	for k in 30:
		c.draw_circle(Vector2(_h(k, 1.0) * W, _h(k, 2.0) * 260.0), 1.5, Color(CREAM, 0.25 + 0.4 * (0.5 + 0.5 * sin(t * 2.0 + k))))
	_sun(c, Vector2(640, 450), 120.0, pulse)
	_skyline(c, t, 1.0, Color("6a3a6e"), 470.0, 40.0, 150.0, false)
	_skyline(c, t, 7.0, Color("2b1a3a"), 560.0, 100.0, 260.0, true)
	for k in 3:
		var bx := fposmod(t * 28.0 + k * 420.0, W + 100.0) - 50.0
		var by := 200.0 + k * 45.0 + sin(t * 2.0 + k) * 10.0
		var wing := sin(t * 9.0 + k) * 5.0
		c.draw_line(Vector2(bx, by), Vector2(bx - 9.0, by - 3.0 + wing), Color("2b1a3a"), 2.0)
		c.draw_line(Vector2(bx, by), Vector2(bx + 9.0, by - 3.0 + wing), Color("2b1a3a"), 2.0)
	c.draw_rect(Rect2(0, 585, W, H - 585.0), Color("1c1126"))
	c.draw_line(Vector2(0, 585), Vector2(W, 585), Color(CREAM, 0.25), 3.0)
	c.draw_line(Vector2(0, 520), Vector2(W, 520), Color(CREAM, 0.3), 3.0)
	var rx := 0.0
	while rx <= W:
		c.draw_line(Vector2(rx, 520), Vector2(rx, 585), Color(CREAM, 0.3), 3.0)
		rx += 70.0
