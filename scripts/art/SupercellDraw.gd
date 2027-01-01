class_name SupercellDraw
extends RefCounted

## Stylized 2.5D Supercell vector drawing primitives with thick outlines,
## specular jelly highlights, drop shadows, and deduplicated convex polygons
## that produce ZERO Godot 4.8 triangulation warnings.


static func clean_polygon(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = pts.size()
	if n < 3:
		return out
	for i in range(n):
		var p: Vector2 = pts[i]
		if out.is_empty() or out[out.size() - 1].distance_squared_to(p) > 0.04:
			out.append(p)
	while out.size() >= 2 and out[0].distance_squared_to(out[out.size() - 1]) <= 0.04:
		out.remove_at(out.size() - 1)
	if out.size() < 3:
		return PackedVector2Array()
	# Verify non-degenerate area to prevent triangulation failures
	var area2: float = 0.0
	var m: int = out.size()
	for i in range(m):
		var a: Vector2 = out[i]
		var b: Vector2 = out[(i + 1) % m]
		area2 += a.x * b.y - b.x * a.y
	if absf(area2) < 0.1:
		return PackedVector2Array()
	return out


static func make_ellipse_points(
	center: Vector2,
	rx: float,
	ry: float,
	segments: int = 20,
	rot: float = 0.0
) -> PackedVector2Array:
	var segs: int = maxi(segments, 6)
	var pts := PackedVector2Array()
	pts.resize(segs)
	var ca: float = cos(rot)
	var sa: float = sin(rot)
	for i in range(segs):
		var a: float = TAU * float(i) / float(segs)
		var lx: float = cos(a) * rx
		var ly: float = sin(a) * ry
		pts[i] = center + Vector2(lx * ca - ly * sa, lx * sa + ly * ca)
	return pts


static func make_regular_polygon(
	center: Vector2,
	radius: float,
	sides: int,
	rot: float = 0.0
) -> PackedVector2Array:
	var n: int = maxi(sides, 3)
	var pts := PackedVector2Array()
	pts.resize(n)
	for i in range(n):
		var a: float = rot + TAU * float(i) / float(n)
		pts[i] = center + Vector2(cos(a), sin(a)) * radius
	return pts


static func make_rounded_rect_points(
	rect: Rect2,
	corner_r: float,
	segs_per_corner: int = 4
) -> PackedVector2Array:
	var r: float = clampf(corner_r, 0.0, minf(rect.size.x, rect.size.y) * 0.48)
	var pts := PackedVector2Array()
	if r < 1.0:
		pts.append(rect.position)
		pts.append(Vector2(rect.end.x, rect.position.y))
		pts.append(rect.end)
		pts.append(Vector2(rect.position.x, rect.end.y))
		return pts
	var steps: int = maxi(segs_per_corner, 2)
	var corners: Array[Vector2] = [
		Vector2(rect.end.x - r, rect.position.y + r),
		Vector2(rect.end.x - r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.position.y + r),
	]
	var starts: Array[float] = [-PI * 0.5, 0.0, PI * 0.5, PI]
	for c in range(4):
		var cc: Vector2 = corners[c]
		var a0: float = starts[c]
		for s in range(steps + 1):
			var a: float = a0 + (PI * 0.5) * (float(s) / float(steps))
			pts.append(cc + Vector2(cos(a), sin(a)) * r)
	return clean_polygon(pts)


static func draw_shadow_ellipse(
	ci: CanvasItem,
	center: Vector2,
	rx: float,
	ry: float,
	alpha: float = 0.28
) -> void:
	if rx <= 0.5 or ry <= 0.5:
		return
	var pts: PackedVector2Array = make_ellipse_points(center, rx, ry, 18)
	ci.draw_colored_polygon(pts, Color(0.05, 0.07, 0.14, alpha))


static func draw_outlined_circle(
	ci: CanvasItem,
	center: Vector2,
	radius: float,
	fill: Color,
	outline: Color = ArtPalette.OUTLINE,
	outline_w: float = 3.0,
	gloss: bool = true
) -> void:
	if radius <= 0.5:
		return
	# Outer chunky ink ring
	if outline_w > 0.1:
		ci.draw_circle(center, radius + outline_w, outline)
	# Dark base bevel fill
	var dark_fill: Color = ArtPalette.darken(fill, 0.24)
	ci.draw_circle(center, radius, dark_fill)
	# Main saturated body shifted slightly upward for 2.5D volume
	var body_offset: Vector2 = Vector2(0.0, -radius * 0.07)
	ci.draw_circle(center + body_offset, radius * 0.93, fill)
	if gloss:
		# Top warm specular crescent & shine dot
		var hi_col: Color = ArtPalette.lighten(fill, 0.45)
		hi_col.a = minf(fill.a * 0.78, 0.72)
		var crescent_pts: PackedVector2Array = make_ellipse_points(
			center + Vector2(-radius * 0.20, -radius * 0.36),
			radius * 0.46,
			radius * 0.22,
			14,
			-0.38
		)
		var clean_c: PackedVector2Array = clean_polygon(crescent_pts)
		if clean_c.size() >= 3:
			ci.draw_colored_polygon(clean_c, hi_col)
		var dot_col: Color = Color(1.0, 0.99, 0.96, minf(fill.a * 0.85, 0.82))
		ci.draw_circle(center + Vector2(-radius * 0.32, -radius * 0.38), maxf(1.4, radius * 0.12), dot_col)


static func draw_chunky_circle(
	ci: CanvasItem,
	center: Vector2,
	radius: float,
	fill: Color,
	outline: Color = ArtPalette.OUTLINE,
	outline_w: float = 3.0,
	draw_shadow: bool = true
) -> void:
	if draw_shadow:
		draw_shadow_ellipse(ci, center + Vector2(0.0, radius * 0.82), radius * 0.92, radius * 0.40, 0.28)
	draw_outlined_circle(ci, center, radius, fill, outline, outline_w, true)


static func draw_outlined_ellipse(
	ci: CanvasItem,
	center: Vector2,
	rx: float,
	ry: float,
	rot: float,
	fill: Color,
	outline: Color = ArtPalette.OUTLINE,
	outline_w: float = 3.0,
	gloss: bool = true
) -> void:
	if rx <= 0.5 or ry <= 0.5:
		return
	var outer_pts: PackedVector2Array = make_ellipse_points(center, rx + outline_w, ry + outline_w, 22, rot)
	if outline_w > 0.1:
		ci.draw_colored_polygon(outer_pts, outline)
	var base_pts: PackedVector2Array = make_ellipse_points(center, rx, ry, 22, rot)
	ci.draw_colored_polygon(base_pts, ArtPalette.darken(fill, 0.22))
	var up_vec: Vector2 = Vector2(0.0, -minf(rx, ry) * 0.08).rotated(rot)
	var body_pts: PackedVector2Array = make_ellipse_points(center + up_vec, rx * 0.93, ry * 0.90, 20, rot)
	ci.draw_colored_polygon(body_pts, fill)
	if gloss:
		var gloss_off: Vector2 = Vector2(-rx * 0.16, -ry * 0.34).rotated(rot)
		var hi_pts: PackedVector2Array = make_ellipse_points(center + gloss_off, rx * 0.45, ry * 0.22, 14, rot - 0.18)
		var hi_col: Color = ArtPalette.lighten(fill, 0.48)
		hi_col.a = minf(fill.a * 0.72, 0.68)
		ci.draw_colored_polygon(hi_pts, hi_col)


static func draw_outlined_polygon(
	ci: CanvasItem,
	pts: PackedVector2Array,
	fill: Color,
	outline: Color = ArtPalette.OUTLINE,
	outline_w: float = 3.0
) -> void:
	var clean: PackedVector2Array = clean_polygon(pts)
	if clean.size() < 3:
		return
	ci.draw_colored_polygon(clean, fill)
	if outline_w > 0.1:
		var closed := PackedVector2Array(clean)
		closed.append(clean[0])
		ci.draw_polyline(closed, outline, outline_w, true)


static func draw_outlined_capsule(
	ci: CanvasItem,
	a: Vector2,
	b: Vector2,
	radius: float,
	fill: Color,
	outline: Color = ArtPalette.OUTLINE,
	outline_w: float = 3.0
) -> void:
	if radius <= 0.4:
		return
	var diff: Vector2 = b - a
	var length: float = diff.length()
	if length < 0.5:
		draw_outlined_circle(ci, a, radius, fill, outline, outline_w, true)
		return
	var dir: Vector2 = diff / length
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var out_r: float = radius + outline_w
	if outline_w > 0.1:
		ci.draw_circle(a, out_r, outline)
		ci.draw_circle(b, out_r, outline)
		var out_quad := PackedVector2Array([
			a + perp * out_r,
			b + perp * out_r,
			b - perp * out_r,
			a - perp * out_r,
		])
		ci.draw_colored_polygon(out_quad, outline)
	# Fill body
	ci.draw_circle(a, radius, fill)
	ci.draw_circle(b, radius, fill)
	var quad := PackedVector2Array([
		a + perp * radius,
		b + perp * radius,
		b - perp * radius,
		a - perp * radius,
	])
	ci.draw_colored_polygon(quad, fill)
	# Specular ridge along capsule
	var hi_col: Color = ArtPalette.lighten(fill, 0.42)
	hi_col.a = minf(fill.a * 0.65, 0.6)
	var hi_off: Vector2 = perp * (-radius * 0.36)
	ci.draw_line(a + hi_off, b + hi_off, hi_col, maxf(1.5, radius * 0.28), true)


static func draw_beveled_rect(
	ci: CanvasItem,
	rect: Rect2,
	fill: Color,
	radius: float = 8.0,
	outline: Color = ArtPalette.OUTLINE,
	outline_w: float = 3.0,
	lip_h: float = 4.0
) -> void:
	if rect.size.x <= 2.0 or rect.size.y <= 2.0:
		return
	var outer_rect := rect.grow(outline_w)
	var outer_pts: PackedVector2Array = make_rounded_rect_points(outer_rect, radius + outline_w, 4)
	if outer_pts.size() >= 3:
		ci.draw_colored_polygon(outer_pts, outline)
	# Bottom 3D lip
	var lip_pts: PackedVector2Array = make_rounded_rect_points(rect, radius, 4)
	if lip_pts.size() >= 3:
		ci.draw_colored_polygon(lip_pts, ArtPalette.darken(fill, 0.30))
	# Upper main surface
	var top_rect := Rect2(rect.position, Vector2(rect.size.x, maxf(2.0, rect.size.y - lip_h)))
	var top_pts: PackedVector2Array = make_rounded_rect_points(top_rect, maxf(1.0, radius - 1.0), 4)
	if top_pts.size() >= 3:
		ci.draw_colored_polygon(top_pts, fill)
	# Gloss highlight strip at top
	var gloss_h: float = clampf(rect.size.y * 0.24, 2.0, 9.0)
	var gloss_rect := Rect2(
		rect.position + Vector2(radius * 0.6, 2.0),
		Vector2(maxf(2.0, rect.size.x - radius * 1.2), gloss_h)
	)
	var gloss_pts: PackedVector2Array = make_rounded_rect_points(gloss_rect, gloss_h * 0.45, 3)
	if gloss_pts.size() >= 3:
		var hi_col: Color = ArtPalette.lighten(fill, 0.5)
		hi_col.a = 0.42
		ci.draw_colored_polygon(gloss_pts, hi_col)


static func draw_ring_arc(
	ci: CanvasItem,
	center: Vector2,
	radius: float,
	progress: float,
	color: Color,
	width: float = 4.0,
	bg_color: Color = Color(0.0, 0.0, 0.0, 0.35)
) -> void:
	if radius <= 1.0:
		return
	var segs: int = clampi(int(radius * 0.85), 24, 64)
	if bg_color.a > 0.01:
		ci.draw_arc(center, radius, 0.0, TAU, segs, bg_color, width, true)
	var p: float = clampf(progress, 0.0, 1.0)
	if p > 0.005:
		var start_a: float = -PI * 0.5
		var end_a: float = start_a + TAU * p
		var arc_segs: int = maxi(8, int(float(segs) * p))
		ci.draw_arc(center, radius, start_a, end_a, arc_segs, color, width, true)


static func draw_dashed_circle(
	ci: CanvasItem,
	center: Vector2,
	radius: float,
	color: Color,
	width: float = 2.0,
	dash_count: int = 24,
	phase: float = 0.0
) -> void:
	if radius <= 1.0 or dash_count <= 0:
		return
	var step_a: float = TAU / float(dash_count)
	var dash_a: float = step_a * 0.52
	for i in range(dash_count):
		var a0: float = phase + float(i) * step_a
		ci.draw_arc(center, radius, a0, a0 + dash_a, 5, color, width, true)


static func draw_hp_bar(
	ci: CanvasItem,
	center: Vector2,
	width: float,
	height: float,
	ratio: float,
	fill: Color
) -> void:
	var r: float = clampf(ratio, 0.0, 1.0)
	var rect := Rect2(center - Vector2(width * 0.5, height * 0.5), Vector2(width, height))
	var cr: float = height * 0.45
	# Dark outline & recessed track
	var out_pts: PackedVector2Array = make_rounded_rect_points(rect.grow(2.0), cr + 2.0, 3)
	if out_pts.size() >= 3:
		ci.draw_colored_polygon(out_pts, ArtPalette.OUTLINE)
	var bg_pts: PackedVector2Array = make_rounded_rect_points(rect, cr, 3)
	if bg_pts.size() >= 3:
		ci.draw_colored_polygon(bg_pts, Color(0.08, 0.11, 0.20, 0.92))
	if r > 0.02:
		var fill_w: float = maxf(height * 0.85, width * r)
		fill_w = minf(fill_w, width)
		var fill_rect := Rect2(rect.position, Vector2(fill_w, height))
		var fill_pts: PackedVector2Array = make_rounded_rect_points(fill_rect, cr, 3)
		if fill_pts.size() >= 3:
			ci.draw_colored_polygon(fill_pts, fill)
		# Crisp top highlight line
		var hi_col: Color = ArtPalette.lighten(fill, 0.55)
		hi_col.a = 0.65
		ci.draw_line(
			fill_rect.position + Vector2(cr * 0.6, height * 0.25),
			Vector2(fill_rect.end.x - cr * 0.6, fill_rect.position.y + height * 0.25),
			hi_col,
			maxf(1.2, height * 0.24),
			true
		)


static func draw_health_bar(
	ci: CanvasItem,
	center: Vector2,
	width: float,
	height: float,
	ratio: float,
	fill: Color
) -> void:
	draw_hp_bar(ci, center, width, height, ratio, fill)


static func draw_star(
	ci: CanvasItem,
	center: Vector2,
	outer_r: float,
	inner_r: float,
	points: int,
	fill: Color,
	outline: Color = ArtPalette.OUTLINE,
	outline_w: float = 2.5,
	rot: float = -PI * 0.5
) -> void:
	var n: int = maxi(points, 3)
	var total: int = n * 2
	var ring := PackedVector2Array()
	ring.resize(total)
	for i in range(total):
		var a: float = rot + TAU * float(i) / float(total)
		var rad: float = outer_r if (i % 2 == 0) else inner_r
		ring[i] = center + Vector2(cos(a), sin(a)) * rad
	# Draw convex triangle fan from center (100% triangulation-warning-free!)
	for i in range(total):
		var tri := PackedVector2Array([center, ring[i], ring[(i + 1) % total]])
		ci.draw_colored_polygon(tri, fill)
	if outline_w > 0.1:
		var closed := PackedVector2Array(ring)
		closed.append(ring[0])
		ci.draw_polyline(closed, outline, outline_w, true)
	# Center shine dot
	ci.draw_circle(center + Vector2(-outer_r * 0.12, -outer_r * 0.14), maxf(1.2, inner_r * 0.28), ArtPalette.lighten(fill, 0.55))


static func draw_dna_icon(
	ci: CanvasItem,
	center: Vector2,
	radius: float,
	color_a: Color = ArtPalette.GOLD,
	color_b: Color = ArtPalette.QUANTUM_PRIMARY,
	rot: float = 0.35
) -> void:
	var up: Vector2 = Vector2(0.0, -1.0).rotated(rot)
	var side: Vector2 = Vector2(1.0, 0.0).rotated(rot)
	var steps: int = 7
	var strand_a := PackedVector2Array()
	var strand_b := PackedVector2Array()
	for i in range(steps):
		var t: float = float(i) / float(steps - 1)
		var y_off: float = lerpf(-radius, radius, t)
		var wave: float = sin(t * PI * 2.0) * radius * 0.44
		var pa: Vector2 = center + up * y_off + side * wave
		var pb: Vector2 = center + up * y_off - side * wave
		strand_a.append(pa)
		strand_b.append(pb)
		if i > 0 and i < steps - 1:
			ci.draw_line(pa, pb, ArtPalette.OUTLINE, maxf(3.0, radius * 0.24), true)
			ci.draw_line(pa, pb, ArtPalette.UI_TEXT, maxf(1.5, radius * 0.12), true)
	ci.draw_polyline(strand_a, ArtPalette.OUTLINE, maxf(4.2, radius * 0.34), true)
	ci.draw_polyline(strand_b, ArtPalette.OUTLINE, maxf(4.2, radius * 0.34), true)
	ci.draw_polyline(strand_a, color_a, maxf(2.4, radius * 0.20), true)
	ci.draw_polyline(strand_b, color_b, maxf(2.4, radius * 0.20), true)


static func draw_crystal_icon(
	ci: CanvasItem,
	center: Vector2,
	radius: float,
	fill: Color,
	outline: Color = ArtPalette.OUTLINE
) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius * 0.64, -radius * 0.15),
		center + Vector2(radius * 0.42, radius * 0.85),
		center + Vector2(-radius * 0.42, radius * 0.85),
		center + Vector2(-radius * 0.64, -radius * 0.15),
	])
	draw_outlined_polygon(ci, pts, fill, outline, maxf(2.2, radius * 0.16))
	# Bright left facet
	var facet := PackedVector2Array([
		center + Vector2(0.0, -radius * 0.88),
		center + Vector2(0.0, radius * 0.72),
		center + Vector2(-radius * 0.36, radius * 0.72),
		center + Vector2(-radius * 0.54, -radius * 0.12),
	])
	var hi: Color = ArtPalette.lighten(fill, 0.45)
	hi.a = 0.65
	ci.draw_colored_polygon(facet, hi)
	# Specular spark
	ci.draw_circle(center + Vector2(-radius * 0.18, -radius * 0.42), maxf(1.4, radius * 0.14), Color(1, 1, 1, 0.88))


static func draw_crown(
	ci: CanvasItem,
	center: Vector2,
	size: float,
	fill: Color = ArtPalette.GOLD,
	outline: Color = ArtPalette.OUTLINE
) -> void:
	var w: float = size
	var h: float = size * 0.66
	var base_y: float = center.y + h * 0.42
	var mid_y: float = center.y + h * 0.02
	var top_y: float = center.y - h * 0.52
	# Draw as 3 overlapping convex triangles + base band (zero concave triangulation!)
	var left_spike := PackedVector2Array([
		Vector2(center.x - w * 0.50, base_y),
		Vector2(center.x - w * 0.58, top_y + h * 0.14),
		Vector2(center.x - w * 0.12, mid_y),
		Vector2(center.x - w * 0.10, base_y),
	])
	var mid_spike := PackedVector2Array([
		Vector2(center.x - w * 0.24, base_y),
		Vector2(center.x, top_y),
		Vector2(center.x + w * 0.24, base_y),
	])
	var right_spike := PackedVector2Array([
		Vector2(center.x + w * 0.10, base_y),
		Vector2(center.x + w * 0.12, mid_y),
		Vector2(center.x + w * 0.58, top_y + h * 0.14),
		Vector2(center.x + w * 0.50, base_y),
	])
	ci.draw_colored_polygon(left_spike, fill)
	ci.draw_colored_polygon(right_spike, fill)
	ci.draw_colored_polygon(mid_spike, ArtPalette.lighten(fill, 0.14))
	var outline_pts := PackedVector2Array([
		Vector2(center.x - w * 0.50, base_y),
		Vector2(center.x - w * 0.58, top_y + h * 0.14),
		Vector2(center.x - w * 0.20, mid_y),
		Vector2(center.x, top_y),
		Vector2(center.x + w * 0.20, mid_y),
		Vector2(center.x + w * 0.58, top_y + h * 0.14),
		Vector2(center.x + w * 0.50, base_y),
		Vector2(center.x - w * 0.50, base_y),
	])
	ci.draw_polyline(outline_pts, outline, maxf(2.0, size * 0.11), true)
	# Crown jewels
	ci.draw_circle(Vector2(center.x, top_y), maxf(1.8, size * 0.11), ArtPalette.APEX_PRIMARY)
	ci.draw_circle(Vector2(center.x - w * 0.56, top_y + h * 0.14), maxf(1.5, size * 0.085), ArtPalette.QUANTUM_PRIMARY)
	ci.draw_circle(Vector2(center.x + w * 0.56, top_y + h * 0.14), maxf(1.5, size * 0.085), ArtPalette.QUANTUM_PRIMARY)


static func draw_cute_eye(
	ci: CanvasItem,
	pos: Vector2,
	radius: float,
	look_dir: Vector2 = Vector2.RIGHT,
	iris_color: Color = ArtPalette.OUTLINE
) -> void:
	var dir: Vector2 = look_dir.normalized() if look_dir.length_squared() > 0.001 else Vector2.RIGHT
	ci.draw_circle(pos, radius + 1.4, ArtPalette.OUTLINE)
	ci.draw_circle(pos, radius, Color(0.99, 0.99, 1.0, 1.0))
	var pupil_pos: Vector2 = pos + dir * (radius * 0.24)
	ci.draw_circle(pupil_pos, radius * 0.56, iris_color)
	# Big juicy Supercell specular shine dot + secondary micro dot
	ci.draw_circle(pupil_pos + Vector2(-radius * 0.22, -radius * 0.24), maxf(1.1, radius * 0.26), Color.WHITE)
	ci.draw_circle(pupil_pos + Vector2(radius * 0.16, radius * 0.18), maxf(0.8, radius * 0.12), Color(1, 1, 1, 0.85))


static func draw_outlined_text(
	ci: CanvasItem,
	font: Font,
	pos: Vector2,
	text: String,
	font_size: int,
	color: Color = ArtPalette.UI_TEXT,
	outline_color: Color = ArtPalette.OUTLINE,
	outline_size: int = 4,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
) -> void:
	if font == null or text.is_empty():
		return
	var text_w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var draw_pos: Vector2 = pos
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		draw_pos.x -= text_w * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		draw_pos.x -= text_w
	if outline_size > 0:
		ci.draw_string_outline(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, outline_size, outline_color)
	ci.draw_string(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
