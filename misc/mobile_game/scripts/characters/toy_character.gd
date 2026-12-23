class_name ToyCharacter
extends Node3D
## A chunky "toy figure" built from simple 3D shapes, with a painted face.
##
## Other scripts only set pose, expression and meltdown, and call
## face_direction(). The character animates itself every frame:
##   employee poses: "idle", "sneak", "dash", "hide", "prank", "scared", "cheer"
##   manager poses:  "stand" (arms crossed), "typing", "look", "point", "tantrum"
##
## How the animation works: shoulders, hips and the neck are empty "pivot"
## nodes with an arm/leg/head attached. Each pose describes target angles for
## those pivots (often wobbling with sin() for walk cycles), and every frame
## the current angles glide towards the targets, so poses blend smoothly.
##
## How the face works: the head is a sphere whose texture comes from a tiny
## 2D SubViewport. CharacterPainter paints eyes, brows and mouth into it, so
## expressions change instantly without any image files.

const ROLE_EMPLOYEE := "employee"
const ROLE_MANAGER := "manager"

const FACE_SIZE := Vector2i(512, 256)
## Where the face sits on the head texture, and how big it is drawn.
const FACE_CENTER := Vector2(256, 124)
const FACE_SCALE := 3.4
## A sphere's texture is centered on its back (-Z), so the head is turned
## half a circle to put the painted face in front (+Z).
const FACE_YAW := PI

var role: String = ROLE_EMPLOYEE
var gender: String = "male"
var pose: String = "idle"
var expression: String = "neutral":
	set(value):
		if value != expression:
			expression = value
			_face_dirty = true
## 0..1, manager only: redder face, sweat, messy hair, steam.
var meltdown: float = 0.0:
	set(value):
		if absf(value - meltdown) > 0.01:
			meltdown = value
			_face_dirty = true
## Extra head turn (radians) on top of the pose, e.g. scanning the office.
var head_turn: float = 0.0
## Tilts the face up a little so a high camera can see it.
var head_tilt_up: float = 0.0

var _time: float = 0.0
var _yaw_target: float = 0.0
var _joints: Dictionary = {}
var _head_radius: float = 0.33
var _head_center := Vector3.ZERO
var _body: Node3D
var _neck: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _face_viewport: SubViewport
var _face_canvas: FaceCanvas
var _face_dirty: bool = true
var _face_timer: float = 0.0
var _blink_timer: float = 2.0
var _blinking: bool = false
var _sweat: MeshInstance3D
var _messy_hair: Node3D
var _steam: CPUParticles3D


## Paints this character's face whenever its SubViewport asks for a redraw.
class FaceCanvas extends Node2D:
	var character: ToyCharacter

	func _draw() -> void:
		character.paint_face(self)


static func create_employee() -> ToyCharacter:
	var character := ToyCharacter.new()
	character.role = ROLE_EMPLOYEE
	character.pose = "idle"
	character.expression = "sneaky"
	character._build()
	return character


static func create_manager(manager_gender: String) -> ToyCharacter:
	var character := ToyCharacter.new()
	character.role = ROLE_MANAGER
	character.gender = "female" if manager_gender == "female" else "male"
	character.pose = "stand"
	character.expression = "smug"
	character._build()
	return character


## Turn (smoothly) to face this direction. Only x and z matter.
func face_direction(direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).length_squared() > 0.0001:
		_yaw_target = atan2(direction.x, direction.z)


## Turn instantly (no smooth turning), e.g. when placing a character.
func set_facing_now(direction: Vector3) -> void:
	face_direction(direction)
	rotation.y = _yaw_target


## A soft dark spot under the feet, for scenes without real shadows.
func add_blob_shadow() -> void:
	var shadow := Toy3D.sphere(self, 0.42, Vector3(0, 0.005, 0.02), Toy3D.flat(Color(0, 0, 0, 0.22)), Vector3(1.0, 0.02, 0.75))
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## World position just above the head (for speech bubbles).
func head_top_position() -> Vector3:
	return _neck.global_transform * (_head_center + Vector3(0, _head_radius * 1.15, 0))


func _process(delta: float) -> void:
	_time += delta
	rotation.y = lerp_angle(rotation.y, _yaw_target, 1.0 - exp(-10.0 * delta))
	var targets := _pose_targets()
	var blend := 1.0 - exp(-14.0 * delta)
	for key: String in targets:
		_joints[key] = lerpf(float(_joints.get(key, targets[key])), float(targets[key]), blend)
	_apply_joints()
	_update_meltdown_effects()
	_update_face(delta)


# --- Poses ---

func _pose_targets() -> Dictionary:
	var t := _time
	var j := {
		"bob": sin(t * 2.2) * 0.008, "lean": 0.0, "roll": 0.0, "squash": 1.0, "shake": 0.0,
		"leg_l": 0.0, "leg_r": 0.0,
		"arm_l_fwd": sin(t * 2.2) * 0.04, "arm_l_out": 0.12,
		"arm_r_fwd": -sin(t * 2.2) * 0.04, "arm_r_out": 0.12,
		"head_yaw": head_turn, "head_pitch": -head_tilt_up, "head_roll": 0.0,
	}
	match pose:
		"idle":
			j.head_yaw = head_turn + sin(t * 0.7) * 0.15
		"sneak":
			var step := t * 7.0
			j.bob = -0.06 + absf(sin(step)) * 0.04
			j.lean = 0.3
			j.leg_l = 0.25 + sin(step) * 0.5
			j.leg_r = 0.25 - sin(step) * 0.5
			j.arm_l_fwd = 1.0 + sin(step) * 0.15
			j.arm_r_fwd = 1.0 - sin(step) * 0.15
			j.arm_l_out = 0.25
			j.arm_r_out = 0.25
		"dash":
			var stride := t * 15.0
			j.bob = absf(sin(stride)) * 0.07
			j.lean = 0.35
			j.leg_l = sin(stride) * 0.9
			j.leg_r = -sin(stride) * 0.9
			j.arm_l_fwd = -sin(stride) * 1.0
			j.arm_r_fwd = sin(stride) * 1.0
			j.arm_l_out = 0.15
			j.arm_r_out = 0.15
		"hide":
			j.bob = -0.2
			j.lean = 0.28
			j.squash = 0.92
			j.leg_l = 1.2
			j.leg_r = 1.2
			j.arm_l_fwd = 0.9
			j.arm_r_fwd = 0.9
			j.arm_l_out = -0.15
			j.arm_r_out = -0.15
			j.head_yaw = head_turn + sin(t * 1.3) * 0.35
			j.head_pitch = -head_tilt_up - 0.25 # look up over the cover, despite the crouch
		"prank":
			var fiddle := sin(t * 18.0) * 0.12
			j.lean = 0.12
			j.arm_l_fwd = 1.25 + fiddle
			j.arm_r_fwd = 1.25 - fiddle
			j.arm_l_out = -0.25
			j.arm_r_out = -0.25
			j.head_pitch = -head_tilt_up + 0.2
		"scared":
			var tremble := sin(t * 40.0) * 0.08
			j.shake = sin(t * 40.0) * 0.015
			j.bob = absf(sin(t * 9.0)) * 0.03
			j.lean = -0.15
			j.arm_l_out = 2.6 + tremble
			j.arm_r_out = 2.6 - tremble
			j.head_pitch = -head_tilt_up - 0.1
		"cheer":
			var hop := absf(sin(t * 6.5))
			j.bob = hop * 0.28
			j.squash = 1.0 + (0.06 if hop > 0.3 else -0.08)
			j.leg_l = hop * 0.5
			j.leg_r = hop * 0.2
			j.arm_l_out = 2.7 + sin(t * 13.0) * 0.25
			j.arm_r_out = 2.7 - sin(t * 13.0) * 0.25
			j.head_pitch = -head_tilt_up - 0.15
		"stand": # arms crossed, smug head tilt
			j.arm_l_fwd = 1.25
			j.arm_l_out = -0.75
			j.arm_r_fwd = 1.15
			j.arm_r_out = -0.7
			j.head_roll = 0.08
		"typing":
			var keys := sin(t * 22.0) * 0.1
			j.lean = 0.08
			j.arm_l_fwd = 1.3 + keys
			j.arm_r_fwd = 1.3 - keys
			j.arm_l_out = -0.3
			j.arm_r_out = -0.3
			j.head_pitch = -head_tilt_up + 0.25
		"look": # hands on hips, head scanning (head_turn)
			j.lean = -0.05
			j.arm_l_fwd = -0.25
			j.arm_l_out = 0.6
			j.arm_r_fwd = -0.25
			j.arm_r_out = 0.6
		"point":
			j.bob = absf(sin(t * 8.0)) * 0.02
			j.lean = 0.12
			j.arm_r_fwd = 1.5 + sin(t * 8.0) * 0.06
			j.arm_r_out = -0.05
			j.arm_l_fwd = -0.1
			j.arm_l_out = 0.2
		"tantrum":
			var stomp := t * 12.0
			j.leg_l = maxf(sin(stomp), 0.0) * 0.7
			j.leg_r = maxf(-sin(stomp), 0.0) * 0.7
			j.bob = absf(sin(stomp)) * 0.06
			j.shake = sin(t * 45.0) * 0.025
			j.arm_l_out = 1.8 + sin(t * 14.0) * 0.6
			j.arm_r_out = 1.8 - sin(t * 14.0) * 0.6
			j.arm_l_fwd = sin(t * 9.0) * 0.5
			j.arm_r_fwd = -sin(t * 9.0) * 0.5
			j.head_roll = sin(t * 10.0) * 0.2
	if role == ROLE_MANAGER and meltdown >= 0.85:
		j.shake = float(j.shake) + sin(t * 50.0) * 0.012
	return j


func _apply_joints() -> void:
	var squash := _joint("squash")
	_body.position = Vector3(_joint("shake"), _joint("bob"), 0.0)
	_body.rotation = Vector3(_joint("lean"), 0.0, _joint("roll"))
	_body.scale = Vector3(1.0 + (1.0 - squash) * 0.5, squash, 1.0 + (1.0 - squash) * 0.5)
	# Swinging an arm or leg FORWARD is a negative rotation around x.
	_leg_l.rotation = Vector3(-_joint("leg_l"), 0.0, 0.0)
	_leg_r.rotation = Vector3(-_joint("leg_r"), 0.0, 0.0)
	_arm_l.rotation = Vector3(-_joint("arm_l_fwd"), 0.0, _joint("arm_l_out"))
	_arm_r.rotation = Vector3(-_joint("arm_r_fwd"), 0.0, -_joint("arm_r_out"))
	_neck.rotation = Vector3(_joint("head_pitch"), _joint("head_yaw"), _joint("head_roll"))


func _joint(joint_name: String) -> float:
	return float(_joints.get(joint_name, 0.0))


# --- Effects ---

func _update_meltdown_effects() -> void:
	if role != ROLE_MANAGER:
		return
	_sweat.visible = meltdown > 0.35
	if _sweat.visible:
		_sweat.position.y = _head_center.y + _head_radius * 0.35 - fmod(_time * 0.35, 0.2)
	_messy_hair.visible = meltdown > 0.5
	if _messy_hair.visible:
		_messy_hair.rotation.z = sin(_time * 6.0) * 0.12
	_steam.emitting = meltdown >= 0.85 or expression == "fuming"


func _update_face(delta: float) -> void:
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blinking = not _blinking
		_blink_timer = 0.12 if _blinking else randf_range(2.0, 4.5)
		_face_dirty = true
	_face_timer -= delta
	var animated := expression == "looking" or expression == "scared" or meltdown > 0.6
	if animated and _face_timer <= 0.0:
		_face_dirty = true
	if _face_dirty:
		_face_dirty = false
		_face_timer = 1.0 / 15.0
		_face_canvas.queue_redraw()
		# Render the face texture once (not every frame) to save battery.
		_face_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## Called by FaceCanvas: skin, hairline, then the expression on top.
func paint_face(canvas: CanvasItem) -> void:
	var is_manager := role == ROLE_MANAGER
	var skin := CharacterPainter.manager_skin(expression, meltdown) if is_manager else CharacterPainter.EMPLOYEE_SKIN
	var hair: Color = CharacterPainter.manager_look(gender).hair if is_manager else CharacterPainter.EMPLOYEE_HAIR
	canvas.draw_rect(Rect2(Vector2.ZERO, Vector2(FACE_SIZE)), skin)
	_paint_hairline(canvas, hair)
	CharacterPainter.eyes_closed = _blinking
	canvas.draw_set_transform(FACE_CENTER, 0.0, Vector2(FACE_SCALE, FACE_SCALE))
	if is_manager:
		CharacterPainter.draw_manager_face(canvas, gender, expression, meltdown, _time)
	else:
		CharacterPainter.draw_employee_face(canvas, expression, _time)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	CharacterPainter.eyes_closed = false


## Hair painted on the head texture: the whole top and back of the head,
## with a different hairline shape for each character.
func _paint_hairline(canvas: CanvasItem, hair: Color) -> void:
	var width := float(FACE_SIZE.x)
	var points := PackedVector2Array([Vector2(width, 0), Vector2(0, 0)])
	for i in range(0, FACE_SIZE.x + 1, 8):
		var x := float(i)
		# 0 = middle of the face, 1 = back of the head.
		var away := absf(x - FACE_CENTER.x) / (width * 0.5)
		points.append(Vector2(x, _hairline_y(away, x)))
	canvas.draw_colored_polygon(points, hair)
	if role == ROLE_MANAGER and gender == "male":
		for side: float in [-1.0, 1.0]:
			var temple := Vector2(FACE_CENTER.x + side * 80.0, 100.0)
			canvas.draw_colored_polygon(CharacterPainter._ellipse_points(temple, Vector2(14, 26)), Color("9a9aa8"))


func _hairline_y(away: float, x: float) -> float:
	if role == ROLE_EMPLOYEE:
		var messy := 60.0 + sin(x * 0.35) * 6.0
		return lerpf(messy, 175.0, smoothstep(0.22, 0.55, away))
	if gender == "female":
		# The bob frames the face down to the ears, and only covers the neck at the back.
		var sides := lerpf(50.0, 150.0, smoothstep(0.15, 0.35, away))
		return lerpf(sides, 215.0, smoothstep(0.55, 0.8, away))
	return lerpf(56.0, 175.0, smoothstep(0.25, 0.55, away))


# --- Building the body ---

func _build() -> void:
	var is_manager := role == ROLE_MANAGER
	var look := CharacterPainter.manager_look(gender)
	var skin := Toy3D.toon(CharacterPainter.MANAGER_SKIN if is_manager else CharacterPainter.EMPLOYEE_SKIN)
	var top_color: Color = look.suit if is_manager else CharacterPainter.EMPLOYEE_SHIRT
	var legs_color: Color = look.trousers if is_manager else CharacterPainter.EMPLOYEE_PANTS
	var hip_height := 0.45 if is_manager else 0.4
	var torso_height := 0.78 if is_manager else 0.68
	var torso_radius := 0.27 if is_manager else 0.25
	_head_radius = 0.34 if is_manager else 0.33

	_body = Toy3D.pivot(self)
	for side: float in [1.0, -1.0]:
		var hip := Toy3D.pivot(_body, Vector3(0.12 * side, hip_height, 0))
		Toy3D.capsule(hip, 0.095, hip_height + 0.05, Vector3(0, -hip_height * 0.5, 0), Toy3D.toon(legs_color))
		Toy3D.sphere(hip, 0.1, Vector3(0, -hip_height + 0.04, 0.06), Toy3D.toon(CharacterPainter.SHOE), Vector3(1.0, 0.65, 1.5))
		if side > 0.0:
			_leg_l = hip
		else:
			_leg_r = hip

	var torso := Toy3D.capsule(_body, torso_radius, torso_height,
		Vector3(0, hip_height + torso_height * 0.5 - 0.04, 0), Toy3D.toon(top_color))
	torso.scale = Vector3(1.0, 1.0, 0.82)
	var chest_z := torso_radius * 0.82 + 0.005
	var shoulder_y := hip_height + torso_height - 0.16
	if is_manager:
		_build_manager_outfit(look, chest_z, shoulder_y, torso_radius)
	else:
		_build_employee_outfit(chest_z, shoulder_y, hip_height)

	for side: float in [1.0, -1.0]:
		var shoulder := Toy3D.pivot(_body, Vector3((torso_radius + 0.04) * side, shoulder_y, 0))
		Toy3D.capsule(shoulder, 0.075, 0.46, Vector3(0, -0.2, 0), Toy3D.toon(top_color))
		Toy3D.sphere(shoulder, 0.08, Vector3(0, -0.44, 0), skin)
		if side > 0.0:
			_arm_l = shoulder
		else:
			_arm_r = shoulder

	_neck = Toy3D.pivot(_body, Vector3(0, hip_height + torso_height - 0.06, 0))
	Toy3D.cylinder(_neck, 0.08, 0.09, 0.14, Vector3(0, 0.04, 0), skin)
	_head_center = Vector3(0, 0.07 + _head_radius * 0.95, 0)
	var head := Toy3D.sphere(_neck, _head_radius, _head_center, _make_face_material())
	head.rotation.y = FACE_YAW
	_build_hair(look, skin)
	if is_manager:
		_build_meltdown_effects(look)


func _build_employee_outfit(chest_z: float, shoulder_y: float, hip_height: float) -> void:
	var white := Toy3D.toon(Color.WHITE)
	# Collar, a loose tie, and the lanyard badge every office worker wears.
	var collar := Toy3D.box(_body, Vector3(0.16, 0.16, 0.03), Vector3(0, shoulder_y + 0.08, chest_z - 0.03), white)
	collar.rotation.z = PI / 4.0
	var tie := Toy3D.box(_body, Vector3(0.07, 0.3, 0.03), Vector3(0.03, shoulder_y - 0.08, chest_z + 0.01), Toy3D.toon(CharacterPainter.EMPLOYEE_TIE))
	tie.rotation.z = 0.25
	Toy3D.box(_body, Vector3(0.11, 0.14, 0.025), Vector3(-0.11, hip_height + 0.3, chest_z), white)
	Toy3D.box(_body, Vector3(0.11, 0.035, 0.03), Vector3(-0.11, hip_height + 0.35, chest_z + 0.002), Toy3D.toon(CharacterPainter.BADGE_BLUE, false))
	# Backpack, already packed for the weekend.
	var bag := Toy3D.toon(CharacterPainter.EMPLOYEE_BAG)
	Toy3D.box(_body, Vector3(0.4, 0.46, 0.2), Vector3(0, hip_height + 0.36, -chest_z - 0.08), bag)
	Toy3D.box(_body, Vector3(0.3, 0.16, 0.08), Vector3(0, hip_height + 0.22, -chest_z - 0.2), bag)
	for side: float in [1.0, -1.0]:
		Toy3D.box(_body, Vector3(0.05, 0.34, 0.03), Vector3(0.14 * side, shoulder_y - 0.1, chest_z - 0.01), Toy3D.toon(Color("c96f1f")))


func _build_manager_outfit(look: Dictionary, chest_z: float, shoulder_y: float, torso_radius: float) -> void:
	var shirt := Toy3D.box(_body, Vector3(0.18, 0.18, 0.03), Vector3(0, shoulder_y + 0.06, chest_z - 0.03), Toy3D.toon(look.shirt))
	shirt.rotation.z = PI / 4.0
	for i in 2:
		Toy3D.sphere(_body, 0.022, Vector3(0, shoulder_y - 0.3 - i * 0.12, chest_z), Toy3D.toon(look.lapel, false))
	if gender == "female":
		for i in 5:
			var x := -0.08 + i * 0.04
			var y := shoulder_y + 0.1 - (2.0 - absf(i - 2.0)) * 0.012
			Toy3D.sphere(_body, 0.022, Vector3(x, y, chest_z + 0.01), Toy3D.toon(Color.WHITE, false))
		Toy3D.sphere(_body, 0.035, Vector3(torso_radius * 0.5, shoulder_y - 0.08, chest_z), Toy3D.toon(look.accent))
	else:
		Toy3D.box(_body, Vector3(0.075, 0.34, 0.03), Vector3(0, shoulder_y - 0.1, chest_z + 0.005), Toy3D.toon(look.accent))
		Toy3D.box(_body, Vector3(0.09, 0.06, 0.035), Vector3(0, shoulder_y + 0.04, chest_z + 0.008), Toy3D.toon(look.accent))
		Toy3D.box(_body, Vector3(0.07, 0.04, 0.02), Vector3(torso_radius * 0.55, shoulder_y - 0.06, chest_z - 0.01), Toy3D.toon(Color.WHITE))


func _build_hair(look: Dictionary, skin: Material) -> void:
	var r := _head_radius
	var center := _head_center
	var hair_color: Color = look.hair if role == ROLE_MANAGER else CharacterPainter.EMPLOYEE_HAIR
	var hair := Toy3D.toon(hair_color)
	if role == ROLE_EMPLOYEE:
		var cap := Toy3D.sphere(_neck, r * 1.06, center, hair, Vector3.ONE, true)
		cap.rotation.x = -0.5
		for i in 5:
			var angle := -0.9 + i * 0.45
			var spike := Toy3D.cylinder(_neck, 0.0, 0.07, 0.2, center + Vector3(sin(angle) * r * 0.55, r * 0.92, 0.05 + cos(angle) * 0.05), hair)
			spike.rotation = Vector3(-0.3, 0.0, -angle * 0.6)
		_add_ears(skin)
	elif gender == "female":
		# The bob: a squashed shell behind the face that ends at jaw level.
		Toy3D.sphere(_neck, r * 1.13, center + Vector3(0, 0.05, -0.13), hair, Vector3(1.1, 0.85, 1.0))
		var cap := Toy3D.sphere(_neck, r * 1.08, center, hair, Vector3.ONE, true)
		cap.rotation.x = -0.35
		var bangs := Toy3D.sphere(_neck, r * 0.55, center + Vector3(0, r * 0.66, r * 0.55), hair, Vector3(1.35, 0.45, 0.6))
		bangs.rotation.x = 0.55
		for side: float in [1.0, -1.0]:
			Toy3D.sphere(_neck, 0.045, center + Vector3(side * r * 1.02, -r * 0.3, 0.02), Toy3D.toon(look.accent))
	else:
		var cap := Toy3D.sphere(_neck, r * 1.05, center, hair, Vector3.ONE, true)
		cap.rotation.x = -0.62
		var quiff := Toy3D.sphere(_neck, r * 0.45, center + Vector3(0, r * 0.8, r * 0.38), hair, Vector3(1.3, 0.5, 0.8))
		quiff.rotation.x = -0.4
		_add_ears(skin)


func _add_ears(skin: Material) -> void:
	for side: float in [1.0, -1.0]:
		Toy3D.sphere(_neck, 0.065, _head_center + Vector3(side * _head_radius * 0.98, -0.02, -0.02), skin, Vector3(0.6, 1.0, 1.0))


func _build_meltdown_effects(look: Dictionary) -> void:
	var r := _head_radius
	_sweat = Toy3D.sphere(_neck, 0.045, _head_center + Vector3(-r * 0.75, r * 0.35, r * 0.55),
		Toy3D.toon(CharacterPainter.SWEAT), Vector3(0.8, 1.2, 0.8))
	_sweat.visible = false
	_messy_hair = Toy3D.pivot(_neck, _head_center + Vector3(0, r * 0.95, 0))
	for i in 4:
		var strand := Toy3D.cylinder(_messy_hair, 0.012, 0.02, 0.22, Vector3(-0.12 + i * 0.08, 0.08, 0.02), Toy3D.toon(look.hair))
		strand.rotation.z = (i - 1.5) * 0.35
	_messy_hair.visible = false

	_steam = CPUParticles3D.new()
	_steam.emitting = false
	_steam.amount = 14
	_steam.lifetime = 0.9
	var puff := SphereMesh.new()
	puff.radius = 0.06
	puff.height = 0.12
	var puff_material := Toy3D.flat(Color(1, 1, 1, 0.9))
	puff_material.vertex_color_use_as_albedo = true
	puff.material = puff_material
	_steam.mesh = puff
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_steam.emission_sphere_radius = 0.18
	_steam.direction = Vector3.UP
	_steam.spread = 35.0
	_steam.gravity = Vector3(0, 0.6, 0)
	_steam.initial_velocity_min = 0.8
	_steam.initial_velocity_max = 1.4
	_steam.scale_amount_min = 0.7
	_steam.scale_amount_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	_steam.color_ramp = fade
	_steam.position = _head_center + Vector3(0, r * 0.9, 0)
	_neck.add_child(_steam)


func _make_face_material() -> StandardMaterial3D:
	_face_viewport = SubViewport.new()
	_face_viewport.size = FACE_SIZE
	_face_viewport.disable_3d = true
	_face_viewport.gui_disable_input = true
	_face_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_face_viewport)
	_face_canvas = FaceCanvas.new()
	_face_canvas.character = self
	_face_viewport.add_child(_face_canvas)
	var material := Toy3D.toon_unique(Color.WHITE)
	material.albedo_texture = _face_viewport.get_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	return material
