class_name CharacterPainter
extends RefCounted
## Draws the cartoon FACES (painted onto the 3D characters' heads, see
## ToyCharacter) and the speech/thought bubbles shown over the 3D office.
##
## Call these from inside a node's _draw(), passing that node as "canvas".
## Faces are drawn around (0, 0) in small "face units" (eyes are 16 units
## apart); use canvas.draw_set_transform() to move and scale them.

const INK := Color("2b2340")
const OUTLINE := 2.6
const WHITE := Color.WHITE
const BLUSH := Color(1.0, 0.42, 0.5, 0.35)
const TONGUE := Color("ff7b9c")
const SWEAT := Color("8fd3ff")

const EMPLOYEE_SKIN := Color("e8b07f")
const EMPLOYEE_HAIR := Color("5a3825")
const EMPLOYEE_SHIRT := Color("7ec8e3")
const EMPLOYEE_PANTS := Color("3d4a6b")
const EMPLOYEE_TIE := Color("ff6b6b")
const EMPLOYEE_BAG := Color("ff9f43")
const BADGE_BLUE := Color("4361ee")
const SHOE := Color("33293f")

const MANAGER_SKIN := Color("f6d0b1")
const ANGRY_RED := Color("ff5a5f")
## Outfit colors for each manager look.
const MANAGER_LOOKS := {
	"male": {
		"suit": Color("3a3f58"), "lapel": Color("2a2e42"), "shirt": Color("ffffff"),
		"accent": Color("d62839"), "hair": Color("2e2626"), "trousers": Color("2f3347"),
		"lips": Color("2b2340"),
	},
	"female": {
		"suit": Color("8e2c48"), "lapel": Color("6b1f36"), "shirt": Color("fdf0d5"),
		"accent": Color("f4c542"), "hair": Color("3b2219"), "trousers": Color("5c1d30"),
		"lips": Color("c9184a"),
	},
}

## While true, every eye is drawn closed (used for blinking).
static var eyes_closed: bool = false


static func manager_look(gender: String) -> Dictionary:
	return MANAGER_LOOKS.get(gender, MANAGER_LOOKS["male"])


## The manager's skin gets redder as they get angrier.
static func manager_skin(mood: String, meltdown: float) -> Color:
	var furious := mood == "shouting" or mood == "fuming"
	var anger := clampf(meltdown * 0.7 + (0.4 if furious else 0.0), 0.0, 1.0)
	return MANAGER_SKIN.lerp(ANGRY_RED, anger * 0.5)


# =========================================================================
# Faces
# =========================================================================

## expression: "neutral", "sneaky", "scared", "happy", "focused"
static func draw_employee_face(canvas: CanvasItem, expression: String, t: float) -> void:
	var head := Vector2.ZERO
	var eye_l := head + Vector2(-8, 3)
	var eye_r := head + Vector2(8, 3)
	var mouth := head + Vector2(1, 13)
	var skin := EMPLOYEE_SKIN
	match expression:
		"happy":
			arc(canvas, eye_l + Vector2(0, 2), 4.5, 200, 340)
			arc(canvas, eye_r + Vector2(0, 2), 4.5, 200, 340)
			line(canvas, head + Vector2(-12, -6), head + Vector2(-4, -8), INK, 2.6)
			line(canvas, head + Vector2(4, -8), head + Vector2(12, -6), INK, 2.6)
			canvas.draw_colored_polygon(_half_disc(mouth + Vector2(0, -2), 7.0), INK)
			ellipse(canvas, mouth + Vector2(0, 3), Vector2(3.5, 2.0), TONGUE, false)
			_blush(canvas, head)
		"sneaky":
			_eye(canvas, eye_l, Vector2(4.5, 4.5), Vector2(2.2, 0.8), 2.4, 0.45, skin)
			_eye(canvas, eye_r, Vector2(4.5, 4.5), Vector2(2.2, 0.8), 2.4, 0.45, skin)
			line(canvas, head + Vector2(-12, -5), head + Vector2(-4, -3), INK, 2.6)
			line(canvas, head + Vector2(4, -4), head + Vector2(12, -9), INK, 2.6)
			arc(canvas, mouth + Vector2(3, -4), 5.0, 15, 115, INK, 2.4)
			_blush(canvas, head)
		"scared":
			var shiver := Vector2(sin(t * 45.0) * 0.6, 0.0)
			_eye(canvas, eye_l, Vector2(5.5, 6.5), shiver, 1.7, 0.0, skin)
			_eye(canvas, eye_r, Vector2(5.5, 6.5), shiver, 1.7, 0.0, skin)
			line(canvas, head + Vector2(-12, -6), head + Vector2(-4, -10), INK, 2.6)
			line(canvas, head + Vector2(4, -10), head + Vector2(12, -6), INK, 2.6)
			ellipse(canvas, mouth + Vector2(0, 1), Vector2(3.0, 3.8), INK, false)
			_sweat(canvas, head + Vector2(20, -8), t)
		"focused":
			_eye(canvas, eye_l, Vector2(4.5, 3.4), Vector2(2.0, 0.5), 2.2, 0.35, skin)
			_eye(canvas, eye_r, Vector2(4.5, 3.4), Vector2(2.0, 0.5), 2.2, 0.35, skin)
			line(canvas, head + Vector2(-12, -3), head + Vector2(-4, -2), INK, 2.8)
			line(canvas, head + Vector2(4, -2), head + Vector2(12, -3), INK, 2.8)
			line(canvas, mouth + Vector2(-4, 0), mouth + Vector2(3, 0), INK, 2.2)
			ellipse(canvas, mouth + Vector2(4.5, 2.0), Vector2(2.5, 2.2), TONGUE, true, 0.0, 1.4)
		_:
			_eye(canvas, eye_l, Vector2(4.5, 5.2), Vector2(1.0, 0.5), 2.6, 0.0, skin)
			_eye(canvas, eye_r, Vector2(4.5, 5.2), Vector2(1.0, 0.5), 2.6, 0.0, skin)
			line(canvas, head + Vector2(-12, -5), head + Vector2(-4, -6), INK, 2.4)
			line(canvas, head + Vector2(4, -6), head + Vector2(12, -5), INK, 2.4)
			arc(canvas, mouth + Vector2(0, -4), 5.0, 25, 155, INK, 2.4)


## mood: "smug", "busy", "suspicious", "looking", "shouting", "fuming"
## meltdown: 0..1. The higher it is, the more the manager falls apart.
static func draw_manager_face(canvas: CanvasItem, gender: String, mood: String,
		meltdown: float, t: float) -> void:
	var head := Vector2.ZERO
	var look := manager_look(gender)
	var is_female := gender == "female"
	var skin := manager_skin(mood, meltdown)
	var eye_l := head + Vector2(-8, 1)
	var eye_r := head + Vector2(8, 1)
	var mouth := head + Vector2(1, 12)
	var brow: Color = look.hair
	var lips: Color = look.lips
	match mood:
		"busy": # eyes down on the laptop
			_eye(canvas, eye_l, Vector2(4.5, 3.8), Vector2(0.5, 1.8), 2.2, 0.45, skin)
			_eye(canvas, eye_r, Vector2(4.5, 3.8), Vector2(0.5, 1.8), 2.2, 0.45, skin)
			line(canvas, head + Vector2(-12, -6), head + Vector2(-4, -6), brow, 3.2)
			line(canvas, head + Vector2(4, -6), head + Vector2(12, -6), brow, 3.2)
			line(canvas, mouth + Vector2(-4, 0), mouth + Vector2(4, 0), lips, 2.4)
		"suspicious": # one eye squinting, one brow up
			_eye(canvas, eye_l, Vector2(4.5, 2.2), Vector2(2.2, 0.0), 1.9, 0.3, skin)
			_eye(canvas, eye_r, Vector2(5.0, 5.0), Vector2(2.4, 0.0), 2.4, 0.0, skin)
			line(canvas, head + Vector2(-12, -4), head + Vector2(-4, -3), brow, 3.2)
			line(canvas, head + Vector2(4, -9), head + Vector2(12, -12), brow, 3.2)
			line(canvas, mouth + Vector2(-4, 1), mouth + Vector2(4, -1), lips, 2.4)
		"looking": # eyes wide open, scanning the office
			var scan := Vector2(sin(t * 3.5) * 2.4, 0.0)
			_eye(canvas, eye_l, Vector2(5.2, 5.6), scan, 2.2, 0.0, skin)
			_eye(canvas, eye_r, Vector2(5.2, 5.6), scan, 2.2, 0.0, skin)
			line(canvas, head + Vector2(-12, -8), head + Vector2(-4, -5), brow, 3.2)
			line(canvas, head + Vector2(4, -5), head + Vector2(12, -8), brow, 3.2)
			ellipse(canvas, mouth, Vector2(2.6, 2.2), lips, false)
		"shouting":
			_eye(canvas, eye_l, Vector2(5.5, 6.0), Vector2(1.5, 0.0), 1.6, 0.0, skin)
			_eye(canvas, eye_r, Vector2(5.5, 6.0), Vector2(1.5, 0.0), 1.6, 0.0, skin)
			line(canvas, head + Vector2(-13, -9), head + Vector2(-3, -4), brow, 3.4)
			line(canvas, head + Vector2(3, -4), head + Vector2(13, -9), brow, 3.4)
			ellipse(canvas, mouth + Vector2(0, 2), Vector2(6.0, 5.5), INK, false)
			canvas.draw_rect(Rect2(mouth + Vector2(-4, -2.5), Vector2(8, 2.5)), WHITE)
		"fuming":
			_eye(canvas, eye_l, Vector2(4.5, 2.6), Vector2(0.0, 0.3), 1.8, 0.3, skin)
			_eye(canvas, eye_r, Vector2(4.5, 2.6), Vector2(0.0, 0.3), 1.8, 0.3, skin)
			line(canvas, head + Vector2(-13, -9), head + Vector2(-3, -3), brow, 3.4)
			line(canvas, head + Vector2(3, -3), head + Vector2(13, -9), brow, 3.4)
			rounded_rect(canvas, Rect2(mouth + Vector2(-6, -2), Vector2(12, 6)), 2.0, WHITE, true, 1.6)
			for i in 3:
				line(canvas, mouth + Vector2(-3.0 + i * 3.0, -2), mouth + Vector2(-3.0 + i * 3.0, 4), INK, 1.0)
		_: # smug
			_eye(canvas, eye_l, Vector2(4.5, 4.0), Vector2(1.2, 0.6), 2.2, 0.4, skin)
			_eye(canvas, eye_r, Vector2(4.5, 4.0), Vector2(1.2, 0.6), 2.2, 0.4, skin)
			line(canvas, head + Vector2(-12, -6), head + Vector2(-4, -5), brow, 3.2)
			line(canvas, head + Vector2(4, -8), head + Vector2(12, -11), brow, 3.2)
			arc(canvas, mouth + Vector2(3, -4), 6.0, 10, 100, lips, 2.8)

	# Stress twitch in one eye.
	if meltdown > 0.6 and sin(t * 23.0) > 0.7:
		line(canvas, eye_r + Vector2(-5, -6), eye_r + Vector2(5, -7), INK, 1.6)

	if is_female:
		line(canvas, eye_l + Vector2(-4.5, -2.0), eye_l + Vector2(-7.5, -4.5), INK, 1.6)
		line(canvas, eye_r + Vector2(4.5, -2.0), eye_r + Vector2(7.5, -4.5), INK, 1.6)
		for eye: Vector2 in [eye_l, eye_r]:
			var frame := Rect2(eye - Vector2(6.5, 4.5), Vector2(13, 9))
			canvas.draw_colored_polygon(_rounded_rect_points(frame, 3.0), Color(1, 1, 1, 0.22))
			var outline := _rounded_rect_points(frame, 3.0)
			outline.append(outline[0])
			canvas.draw_polyline(outline, INK, 1.8, true)
		line(canvas, eye_l + Vector2(6.5, -1), eye_r + Vector2(-6.5, -1), INK, 1.6)
	else:
		arc(canvas, head + Vector2(0, 20), 4.0, 30, 150, Color(INK, 0.35), 1.4) # chin


# =========================================================================
# Speech / thought bubble with a symbol ("?", "!", "...", "#@!" or "eye")
# =========================================================================

static func draw_bubble(canvas: CanvasItem, tip: Vector2, s: float, symbol: String,
		fill: Color, symbol_color: Color = INK) -> void:
	canvas.draw_set_transform(tip, 0.0, Vector2(s, s))
	var center := Vector2(0, -28)
	circle(canvas, Vector2(-3, -5), 3.0, fill, true, 2.0)
	circle(canvas, Vector2(-1, -12), 4.5, fill, true, 2.0)
	circle(canvas, center, 17.0, fill)
	if symbol == "eye":
		ellipse(canvas, center, Vector2(11, 7), WHITE, true, 0.0, 2.0)
		circle(canvas, center, 4.5, symbol_color, false)
		circle(canvas, center + Vector2(-1.5, -1.5), 1.4, WHITE, false)
	_reset(canvas)
	if symbol != "eye":
		# Text is drawn without the scale transform so it stays crisp.
		var font := ThemeDB.fallback_font
		var font_size := maxi(int(26.0 * s), 8)
		var text_size := font.get_string_size(symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var baseline := tip + center * s + Vector2(-text_size.x * 0.5, font_size * 0.36)
		canvas.draw_string(font, baseline, symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, symbol_color)


# =========================================================================
# Shape helpers (all outlined in INK unless told otherwise)
# =========================================================================

static func pts(points: Array) -> PackedVector2Array:
	return PackedVector2Array(points)


static func circle(canvas: CanvasItem, center: Vector2, radius: float, color: Color,
		outline: bool = true, outline_width: float = OUTLINE) -> void:
	if outline:
		canvas.draw_circle(center, radius + outline_width, INK)
	canvas.draw_circle(center, radius, color)


static func ellipse(canvas: CanvasItem, center: Vector2, radii: Vector2, color: Color,
		outline: bool = true, rotation: float = 0.0, outline_width: float = OUTLINE) -> void:
	if outline:
		canvas.draw_colored_polygon(_ellipse_points(center, radii + Vector2.ONE * outline_width, rotation), INK)
	canvas.draw_colored_polygon(_ellipse_points(center, radii, rotation), color)


static func rounded_rect(canvas: CanvasItem, rect: Rect2, radius: float, color: Color,
		outline: bool = true, outline_width: float = OUTLINE) -> void:
	if outline:
		canvas.draw_colored_polygon(_rounded_rect_points(rect.grow(outline_width), radius + outline_width), INK)
	canvas.draw_colored_polygon(_rounded_rect_points(rect, radius), color)


static func shape(canvas: CanvasItem, points: PackedVector2Array, color: Color, outline: bool = true) -> void:
	canvas.draw_colored_polygon(points, color)
	if outline:
		var closed := points.duplicate()
		closed.append(points[0])
		canvas.draw_polyline(closed, INK, OUTLINE * 0.8, true)


static func line(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color = INK, width: float = 2.5) -> void:
	canvas.draw_line(from, to, color, width, true)


## Angles in degrees. 0 = right, 90 = down (Godot's y axis points down).
static func arc(canvas: CanvasItem, center: Vector2, radius: float, from_degrees: float,
		to_degrees: float, color: Color = INK, width: float = 2.5) -> void:
	canvas.draw_arc(center, radius, deg_to_rad(from_degrees), deg_to_rad(to_degrees), 16, color, width, true)


static func _eye(canvas: CanvasItem, center: Vector2, radii: Vector2, pupil_offset: Vector2,
		pupil_radius: float, lid: float, skin: Color) -> void:
	if eyes_closed:
		arc(canvas, center + Vector2(0, -radii.y * 0.4), radii.x, 30, 150, INK, 2.4)
		return
	ellipse(canvas, center, radii, WHITE, true, 0.0, 1.6)
	circle(canvas, center + pupil_offset, pupil_radius, INK, false)
	circle(canvas, center + pupil_offset + Vector2(-0.8, -0.9), pupil_radius * 0.35, WHITE, false)
	if lid > 0.0:
		# Eyelid: a skin-colored cap over the top of the eye, with a lid line.
		var top := center.y - radii.y - 2.0
		var lid_y := center.y - radii.y + radii.y * 2.0 * lid
		canvas.draw_rect(Rect2(center.x - radii.x - 2.0, top, radii.x * 2.0 + 4.0, lid_y - top), skin)
		line(canvas, Vector2(center.x - radii.x - 1.0, lid_y), Vector2(center.x + radii.x + 1.0, lid_y), INK, 2.0)


static func _blush(canvas: CanvasItem, head: Vector2) -> void:
	ellipse(canvas, head + Vector2(-13, 10), Vector2(4.0, 2.3), BLUSH, false)
	ellipse(canvas, head + Vector2(13, 10), Vector2(4.0, 2.3), BLUSH, false)


static func _sweat(canvas: CanvasItem, at: Vector2, t: float) -> void:
	var drop := at + Vector2(0, fmod(t * 18.0, 10.0))
	shape(canvas, pts([drop + Vector2(0, -8), drop + Vector2(3.6, -1.5), drop + Vector2(-3.6, -1.5)]), SWEAT, false)
	circle(canvas, drop, 4.0, SWEAT, true, 1.2)


static func _reset(canvas: CanvasItem) -> void:
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _half_disc(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 13:
		var angle := PI * i / 12.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


static func _ellipse_points(center: Vector2, radii: Vector2, rotation: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var segments := 28
	for i in segments:
		var angle := TAU * i / segments
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y).rotated(rotation))
	return points


static func _rounded_rect_points(rect: Rect2, radius: float) -> PackedVector2Array:
	radius = clampf(radius, 0.5, minf(rect.size.x, rect.size.y) * 0.48)
	var corners := [
		[Vector2(rect.end.x - radius, rect.position.y + radius), -PI / 2.0],
		[Vector2(rect.end.x - radius, rect.end.y - radius), 0.0],
		[Vector2(rect.position.x + radius, rect.end.y - radius), PI / 2.0],
		[Vector2(rect.position.x + radius, rect.position.y + radius), PI],
	]
	var points := PackedVector2Array()
	for corner in corners:
		var corner_center: Vector2 = corner[0]
		var start_angle: float = corner[1]
		for i in 6:
			var angle := start_angle + (PI / 2.0) * i / 5.0
			points.append(corner_center + Vector2(cos(angle), sin(angle)) * radius)
	return points
