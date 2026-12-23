class_name OfficeView3D
extends Control
## The 3D office for escape levels: a little "toy diorama" with the hiding
## spots, the manager's glass office, the two characters, and a camera that
## reacts to what happens (intro sweep, follow, tension zoom, shake, endings).
##
## Like the old 2D floor, it only READS the rules to decide what to show, and
## turns taps into "go to spot N" signals. The gameplay screen does the rest.
##
## Layout: level data stores spot positions as fractions of the floor (0..1).
## _to_world() turns them into 3D positions: x across the room, z from the
## back wall (top of the screen) to the front (bottom of the screen).

signal spot_tapped(spot_index: int)

## How close (in pixels) a tap must be to a spot to count.
const TAP_RADIUS := 90.0
const FLOOR_WIDTH := 7.0
const FLOOR_DEPTH := 10.0
const WALL_Z := -4.0
const WALL_HEIGHT := 3.4
const FRONT_Z := 5.0
## The manager's glass office, in floor fractions (like the spots).
const MANAGER_OFFICE := Rect2(0.62, 0.1, 0.36, 0.52)
const MANAGER_SPOT := Vector2(0.80, 0.49)

const PLAY_CAMERA_OFFSET := Vector3(0, 8.1, 8.1)
const PLAY_CAMERA_TARGET := Vector3(0, 0, 0.75)
const PLAY_FOV := 47.0

const CARPET_A := Color("d9d3ea")
const CARPET_B := Color("cfc7e3")
const WALL := Color("f3e3c3")
const WALL_TRIM := Color("c9a87c")
const WOOD := Color("c47a45")
const WOOD_DARK := Color("8a4f2b")
const METAL := Color("c3c7d3")
const METAL_DARK := Color("6c7090")
const LEAF := Color("52b65a")
const POT := Color("d9734e")
const EXIT_GREEN := Color("2ecc71")
const SKY_SUNSET := Color("ff9e5e")
const SKY_NIGHT := Color("26306a")
const SCREEN_BLUE := Color("4cc9f0")

var rules: EscapeRules
var manager_gender: String = "male"
var manager_name: String = "Manager"

var _viewport: SubViewport
var _overlay: Control
var _world: Node3D
var _camera: Camera3D
var _sun: DirectionalLight3D
var _environment: Environment
var _searchlight: SpotLight3D
var _player: ToyCharacter
var _manager: ToyCharacter
var _manager_position := Vector3.ZERO

var _time: float = 0.0
var _spotted_flash: float = 0.0
var _shake: float = 0.0
var _manager_reaction: float = 0.0
## "intro" (before SNEAK OUT), "play", or "ending".
var _camera_mode: String = "intro"
var _camera_position := Vector3.ZERO
var _camera_target := Vector3.ZERO

# Things that change during play.
var _window_materials: Array[StandardMaterial3D] = []
var _vision_material: StandardMaterial3D
var _vision_cone: MeshInstance3D
var _next_ring: MeshInstance3D
var _clock_minute: Node3D
var _monitor_screen: StandardMaterial3D
var _monitor_label: Label3D
var _printer: Node3D
var _printer_light: StandardMaterial3D
var _printer_label: Label3D
var _printer_shake: float = 0.0
var _paper_burst: CPUParticles3D
var _jam_papers: Node3D
var _decaf_sticker: Node3D
var _coffee_steam: CPUParticles3D
var _email_stream: CPUParticles3D
var _mug_label: Label3D
var _door_pivot: Node3D
var _confetti: CPUParticles3D
var _plant_leaves: Node3D


func _ready() -> void:
	clip_contents = true
	# The 3D world is drawn into a SubViewport; the container shows it here.
	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(container)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true # Keep this 3D world separate from other screens.
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.gui_disable_input = true
	container.add_child(_viewport)
	# 2D drawings on top of the 3D (bubbles, stars, prank ring).
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)


func setup(level_rules: EscapeRules, gender: String, display_name: String) -> void:
	rules = level_rules
	manager_gender = gender
	manager_name = display_name
	_world = Node3D.new()
	_viewport.add_child(_world)
	_build_lighting()
	_build_room()
	_build_manager_office()
	for i in rules.level.spots.size():
		_build_spot(i)
	_build_route()
	_build_characters()
	_build_effects()

	_camera = Camera3D.new()
	# Keep the room's WIDTH on screen on any phone shape (portrait!).
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.fov = PLAY_FOV
	_world.add_child(_camera)
	_camera.make_current()
	var intro := _intro_shot()
	_camera_position = intro[0]
	_camera_target = intro[1]
	_camera.look_at_from_position(_camera_position, _camera_target)

	rules.prank_completed.connect(_on_prank_completed)
	rules.level_finished.connect(_on_level_finished)


## SNEAK OUT was pressed: sweep from the manager to the gameplay view.
func start_camera() -> void:
	_camera_mode = "play"


## A red flash and a camera shake when the manager spots the player.
func flash_spotted() -> void:
	_spotted_flash = 1.0
	_shake = maxf(_shake, 0.8)


func _process(delta: float) -> void:
	if rules == null:
		return
	_time += delta
	_spotted_flash = move_toward(_spotted_flash, 0.0, delta * 2.0)
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	_manager_reaction = maxf(_manager_reaction - delta, 0.0)
	_update_player(delta)
	_update_manager()
	_update_props(delta)
	_update_camera(delta)
	_overlay.queue_redraw()


# --- Input ---

func _gui_input(event: InputEvent) -> void:
	var mouse_button := event as InputEventMouseButton
	if mouse_button == null or not mouse_button.pressed or mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return
	var index := spot_index_at(mouse_button.position)
	if index != -1:
		spot_tapped.emit(index)
		accept_event()


## Which spot (if any) is under this point? -1 = none.
func spot_index_at(point: Vector2) -> int:
	if rules == null:
		return -1
	var best := -1
	var best_distance := TAP_RADIUS
	for i in rules.level.spots.size():
		var distance := point.distance_to(spot_tap_point(i))
		if distance < best_distance:
			best_distance = distance
			best = i
	return best


## Where spot [param index] appears on screen (in this control's pixels).
func spot_tap_point(index: int) -> Vector2:
	return _screen_point(_spot_world(index) + Vector3(0, 0.5, 0))


# --- Per-frame updates ---

func _update_player(delta: float) -> void:
	var index := rules.current_spot
	var target_position := _hide_position(index)
	var look_direction := _peek_direction(index)
	var pose := "hide"
	var expression := "scared" if rules.attention.is_looking() else "sneaky"
	if rules.is_finished:
		if rules.outcome == EscapeRules.OUTCOME_ESCAPED:
			pose = "cheer"
			expression = "happy"
			look_direction = Vector3.BACK
		else:
			pose = "scared"
			expression = "scared"
			target_position = _player.position
			look_direction = _manager_position - _player.position
	elif rules.is_dashing():
		var from := _hide_position(rules.current_spot)
		var to := _hide_position(rules.target_spot)
		target_position = from.lerp(to, smoothstep(0.0, 1.0, rules.dash_progress))
		look_direction = to - from
		pose = "dash"
		expression = "scared" if rules.is_seen() else "focused"
	elif rules.is_pranking:
		target_position = _prank_position(index)
		look_direction = _spot_world(index) - target_position
		pose = "prank"
		expression = "scared" if rules.is_seen() else "focused"
	elif index == 0 and not rules.is_finished and rules.elapsed == 0.0:
		pose = "hide"
	var speed := 30.0 if rules.is_dashing() else 10.0
	_player.position = _player.position.lerp(target_position, 1.0 - exp(-speed * delta))
	_player.face_direction(look_direction)
	_player.pose = pose
	_player.expression = expression


func _update_manager() -> void:
	_manager.meltdown = rules.meltdown / rules.level.max_meltdown
	_manager.head_turn = 0.0
	var to_player := _player.position - _manager_position
	var to_floor := Vector3(-2.4, 0, 1.4)
	if rules.is_finished:
		if rules.outcome == EscapeRules.OUTCOME_ESCAPED:
			_manager.pose = "tantrum"
			_manager.expression = "fuming"
			_manager.face_direction(Vector3.BACK)
		else:
			_manager.pose = "point"
			_manager.expression = "smug"
			_manager.face_direction(to_player)
	elif rules.is_seen():
		_manager.pose = "point"
		_manager.expression = "shouting"
		_manager.face_direction(to_player)
	elif _manager_reaction > 0.0:
		_manager.pose = "tantrum"
		_manager.expression = "fuming"
		_manager.face_direction(Vector3.BACK)
	else:
		match rules.attention.state:
			ManagerAttention.State.WARNING:
				_manager.pose = "stand"
				_manager.expression = "suspicious"
				_manager.face_direction(Vector3.BACK.lerp(to_floor.normalized(), 0.5))
			ManagerAttention.State.LOOKING:
				_manager.pose = "look"
				_manager.expression = "looking"
				_manager.face_direction(to_floor)
				_manager.head_turn = sin(_time * 1.7) * 0.6
			_:
				_manager.pose = "typing"
				_manager.expression = "busy"
				_manager.face_direction(Vector3.BACK)


func _update_props(delta: float) -> void:
	var day := 1.0 - rules.time_left / rules.level.time_limit_seconds
	var sky := SKY_SUNSET.lerp(SKY_NIGHT, day)
	for material in _window_materials:
		material.albedo_color = sky
		material.emission = sky
	_sun.light_color = Color("ffd9a8").lerp(Color("9aa6ff"), day)
	_sun.light_energy = lerpf(1.15, 0.75, day)
	_clock_minute.rotation.z = -(59.0 + day) / 60.0 * TAU

	# The manager's searchlight look and the "danger zone" on the floor.
	var state := rules.attention.state
	var looking := state == ManagerAttention.State.LOOKING and not rules.is_finished
	var warning := state == ManagerAttention.State.WARNING and not rules.is_finished
	_vision_cone.visible = looking or warning
	if looking:
		_vision_material.albedo_color = Color(1.0, 0.1, 0.15, 0.3 + 0.06 * sin(_time * 6.0))
		_searchlight.light_color = Color(1.0, 0.25, 0.2)
		_searchlight.light_energy = 6.0
	elif warning:
		_vision_material.albedo_color = Color(1.0, 0.8, 0.1, 0.1 + 0.1 * absf(sin(_time * 14.0)))
		_searchlight.light_color = Color(1.0, 0.85, 0.3)
		_searchlight.light_energy = 1.5 + absf(sin(_time * 14.0)) * 1.5
	else:
		_searchlight.light_energy = 0.0
	var sweep := sin(_time * 1.7) * 0.5 if looking else 0.0
	_searchlight.look_at_from_position(_manager_position + Vector3(-0.3, 2.0, 0.2),
		Vector3(-1.2, 0, 1.8) + Vector3(sweep * 3.0, 0, -sweep * 2.0))

	# "Tap here" ring on the next spot.
	var next := rules.current_spot + 1
	_next_ring.visible = not rules.is_finished and not rules.is_dashing() and next < rules.level.spots.size()
	if _next_ring.visible:
		_next_ring.position = _hide_position(next) + Vector3(0, 0.03, 0)
		var pulse := 1.0 + sin(_time * 5.0) * 0.12
		_next_ring.scale = Vector3(pulse, 1.0, pulse)

	_plant_leaves.rotation.z = sin(_time * 1.3) * 0.04
	if rules.is_dashing() and (rules.current_spot == 1 or rules.target_spot == 1):
		_plant_leaves.rotation.z += sin(_time * 25.0) * 0.06 # rustle as you brush past

	if _printer_shake > 0.0:
		_printer_shake = maxf(_printer_shake - delta, 0.0)
		_printer.position.x = _spot_world_by_kind(HidingSpot.Kind.PRINTER).x + sin(_time * 60.0) * 0.03 * _printer_shake
	if _is_prank_done(HidingSpot.Kind.PRINTER):
		_printer_light.emission = Color.RED if sin(_time * 8.0) > 0.0 else Color("550000")
		_printer_light.albedo_color = _printer_light.emission

	if rules.is_finished and rules.outcome == EscapeRules.OUTCOME_ESCAPED:
		_door_pivot.rotation.y = lerp_angle(_door_pivot.rotation.y, -1.9, 1.0 - exp(-4.0 * delta))


func _update_camera(delta: float) -> void:
	var desired_position := _camera_position
	var desired_target := _camera_target
	var desired_fov := PLAY_FOV
	var speed := 2.0
	match _camera_mode:
		"intro":
			var shot := _intro_shot()
			desired_position = shot[0]
			desired_target = shot[1]
			desired_fov = 40.0
		"ending":
			var shot := _ending_shot()
			desired_position = shot[0]
			desired_target = shot[1]
			desired_fov = 40.0
			speed = 2.5
		_:
			# Drift a little towards the player, and lean in when it's tense.
			var follow := Vector3(_player.position.x * 0.08, 0, (_player.position.z - PLAY_CAMERA_TARGET.z) * 0.08)
			desired_target = PLAY_CAMERA_TARGET + follow
			desired_position = desired_target + PLAY_CAMERA_OFFSET
			if rules.is_seen():
				desired_fov = PLAY_FOV - 6.0
			elif rules.attention.state == ManagerAttention.State.LOOKING:
				desired_fov = PLAY_FOV - 4.0
			elif rules.attention.state == ManagerAttention.State.WARNING:
				desired_fov = PLAY_FOV - 2.0
			speed = 2.4
	var blend := 1.0 - exp(-speed * delta)
	_camera_position = _camera_position.lerp(desired_position, blend)
	_camera_target = _camera_target.lerp(desired_target, blend)
	_camera.fov = lerpf(_camera.fov, desired_fov, blend)
	var shake := Vector3.ZERO
	if _shake > 0.0:
		var strength := _shake * _shake * 0.25
		shake = Vector3(sin(_time * 47.0), sin(_time * 39.0 + 1.3), sin(_time * 53.0 + 2.1)) * strength
	_camera.look_at_from_position(_camera_position + shake, _camera_target + shake * 0.5)


## Close on the manager's office (shown behind the intro panel).
func _intro_shot() -> Array[Vector3]:
	var target := _manager_position + Vector3(-0.6, 1.2, 0.6)
	return [target + Vector3(-2.2, 2.4, 4.6), target]


func _ending_shot() -> Array[Vector3]:
	if rules.outcome == EscapeRules.OUTCOME_ESCAPED:
		var target := _spot_world(rules.level.spots.size() - 1) + Vector3(0, 1.0, 0.4)
		return [target + Vector3(1.4, 2.4, 4.4), target]
	# From the manager's side, looking down at the busted employee.
	var to_manager := _manager_position - _player.position
	to_manager.y = 0.0
	var side := to_manager.normalized().cross(Vector3.UP)
	var eye := _player.position + to_manager * 0.5 + side * 0.4 + Vector3(0, 3.4, 0)
	return [eye, _player.position + Vector3(0, 0.5, 0)]


func _on_prank_completed(spot_index: int) -> void:
	_manager_reaction = 1.4
	_shake = maxf(_shake, 0.35)
	match rules.level.spots[spot_index].kind:
		HidingSpot.Kind.DESK:
			_monitor_screen.albedo_color = Color("ff5a5f")
			_monitor_screen.emission = Color("ff5a5f")
			_monitor_label.text = "DECLINED"
		HidingSpot.Kind.PRINTER:
			_printer_shake = 1.2
			_printer_label.text = "JAM!"
			_jam_papers.visible = true
			_paper_burst.restart()
		HidingSpot.Kind.COFFEE:
			_decaf_sticker.visible = true
			_coffee_steam.restart()
			_mug_label.text = "DECAF"
		HidingSpot.Kind.COOLER:
			_email_stream.emitting = true


func _on_level_finished(_result: Dictionary) -> void:
	_camera_mode = "ending"
	if rules.outcome == EscapeRules.OUTCOME_ESCAPED:
		_confetti.restart()
	else:
		_shake = 1.0


# --- 2D overlay (drawn on top of the 3D picture) ---

func _draw_overlay() -> void:
	if rules == null or _camera == null:
		return
	var u := minf(_overlay.size.y / 1000.0, _overlay.size.x / 700.0)
	var spots := rules.level.spots
	for i in spots.size():
		if not spots[i].has_prank():
			continue
		var at := _screen_point(_spot_world(i) + Vector3(0, _object_height(spots[i].kind) + 0.35, 0))
		if rules.pranks_done[i]:
			CharacterPainter.circle(_overlay, at, 13 * u, UiStyle.GOOD)
			_overlay.draw_polyline(CharacterPainter.pts([at + Vector2(-6, 0) * u, at + Vector2(-1, 5) * u, at + Vector2(7, -6) * u]), Color.WHITE, 3.5 * u)
		else:
			at.y += sin(_time * 4.0 + i) * 4.0 * u
			CharacterPainter.shape(_overlay, _star_points(at, 16 * u, 7 * u), UiStyle.ACCENT)

	if not rules.is_finished and not rules.is_dashing():
		var next := rules.current_spot + 1
		if rules.current_spot == 0 and next < spots.size():
			var below := _screen_point(_hide_position(next)) + Vector2(-60, 34 * u)
			_overlay.draw_string(ThemeDB.fallback_font, below, "TAP!", HORIZONTAL_ALIGNMENT_CENTER, 120.0,
				maxi(int(26 * u), 12), Color.WHITE)
		var show_ring := rules.is_pranking or (rules.current_prank_ratio() > 0.0 and rules.can_prank())
		if show_ring:
			var ring_center := _screen_point(_player.head_top_position() + Vector3(0, 0.6, 0))
			_overlay.draw_circle(ring_center, 30 * u, Color(UiStyle.INK, 0.7))
			_overlay.draw_arc(ring_center, 23 * u, -PI / 2.0, -PI / 2.0 + TAU * rules.current_prank_ratio(), 40, UiStyle.ACCENT, 10 * u, true)

	_draw_manager_bubble(u)
	if _spotted_flash > 0.0:
		_overlay.draw_rect(Rect2(Vector2.ZERO, _overlay.size), Color(1.0, 0.1, 0.1, 0.28 * _spotted_flash))


func _draw_manager_bubble(u: float) -> void:
	var tip := _screen_point(_manager.head_top_position()) + Vector2(-10, -4) * u
	var s := u * 1.15
	if rules.is_finished:
		var escaped := rules.outcome == EscapeRules.OUTCOME_ESCAPED
		CharacterPainter.draw_bubble(_overlay, tip, s, "#@!" if escaped else "!",
			UiStyle.DANGER if escaped else UiStyle.ACCENT, Color.WHITE if escaped else UiStyle.INK)
	elif rules.is_seen():
		CharacterPainter.draw_bubble(_overlay, tip, s * 1.2, "!", UiStyle.DANGER, Color.WHITE)
	elif _manager_reaction > 0.0:
		CharacterPainter.draw_bubble(_overlay, tip, s, "#@!", UiStyle.DANGER, Color.WHITE)
	else:
		match rules.attention.state:
			ManagerAttention.State.WARNING:
				CharacterPainter.draw_bubble(_overlay, tip, s * (1.0 + 0.08 * sin(_time * 20.0)), "?", UiStyle.ACCENT)
			ManagerAttention.State.LOOKING:
				CharacterPainter.draw_bubble(_overlay, tip, s, "eye", Color("ffb3b3"))
			_:
				CharacterPainter.draw_bubble(_overlay, tip, s * 0.8, "...", Color.WHITE)


# --- Building the world ---

func _build_lighting() -> void:
	var world_environment := WorldEnvironment.new()
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = UiStyle.BACKGROUND
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color("fff0e0")
	_environment.ambient_light_energy = 0.55
	world_environment.environment = _environment
	_world.add_child(world_environment)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-55, -25, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 30.0
	_world.add_child(_sun)

	_searchlight = SpotLight3D.new()
	_searchlight.spot_range = 14.0
	_searchlight.spot_angle = 26.0
	_searchlight.light_energy = 0.0
	_world.add_child(_searchlight)


func _build_room() -> void:
	# Checkered carpet: a 2x2-pixel texture repeated across the floor.
	var checker := Image.create(2, 2, false, Image.FORMAT_RGB8)
	checker.set_pixel(0, 0, CARPET_A)
	checker.set_pixel(1, 1, CARPET_A)
	checker.set_pixel(1, 0, CARPET_B)
	checker.set_pixel(0, 1, CARPET_B)
	var carpet := Toy3D.toon_unique(Color.WHITE, false)
	carpet.albedo_texture = ImageTexture.create_from_image(checker)
	carpet.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	carpet.uv1_scale = Vector3(FLOOR_WIDTH * 0.75, (FRONT_Z - WALL_Z) * 0.75, 1)
	var floor_depth := FRONT_Z - WALL_Z
	var floor_mesh := Toy3D.box(_world, Vector3(FLOOR_WIDTH, 0.2, floor_depth), Vector3(0, -0.1, WALL_Z + floor_depth * 0.5), carpet)
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A thick base under the floor makes it look like a toy diorama.
	Toy3D.box(_world, Vector3(FLOOR_WIDTH + 0.3, 0.5, floor_depth + 0.3), Vector3(0, -0.45, WALL_Z + floor_depth * 0.5), Toy3D.toon(Color("5b4b8a")))

	var wall := Toy3D.toon(WALL, false)
	Toy3D.box(_world, Vector3(FLOOR_WIDTH + 0.3, WALL_HEIGHT, 0.2), Vector3(0, WALL_HEIGHT * 0.5, WALL_Z - 0.1), wall)
	Toy3D.box(_world, Vector3(FLOOR_WIDTH + 0.3, 0.18, 0.05), Vector3(0, 0.09, WALL_Z + 0.02), Toy3D.toon(WALL_TRIM, false))
	for side: float in [-1.0, 1.0]:
		Toy3D.box(_world, Vector3(0.15, 0.6, floor_depth), Vector3(side * (FLOOR_WIDTH * 0.5 + 0.075), 0.3, WALL_Z + floor_depth * 0.5), wall)

	# Sunset windows (the sun sets as time runs out).
	for window_x: float in [-2.65, 1.35, 2.65]:
		Toy3D.box(_world, Vector3(1.05, 1.25, 0.05), Vector3(window_x, 2.05, WALL_Z + 0.03), Toy3D.toon(Toy3D.INK, false))
		var glass := Toy3D.glow(SKY_SUNSET, 0.8)
		_window_materials.append(glass)
		Toy3D.box(_world, Vector3(0.92, 1.12, 0.04), Vector3(window_x, 2.05, WALL_Z + 0.05), glass)
		Toy3D.box(_world, Vector3(0.05, 1.12, 0.05), Vector3(window_x, 2.05, WALL_Z + 0.08), Toy3D.toon(Toy3D.INK, false))

	# Office clock: 4:59, ticking towards 5:00.
	var clock := Toy3D.pivot(_world, Vector3(-1.5, 2.55, WALL_Z + 0.05))
	var face := Toy3D.cylinder(clock, 0.28, 0.28, 0.05, Vector3.ZERO, Toy3D.toon(Color.WHITE))
	face.rotation.x = PI / 2.0
	var hour := Toy3D.pivot(clock, Vector3(0, 0, 0.04))
	hour.rotation.z = -(4.98 / 12.0) * TAU
	Toy3D.box(hour, Vector3(0.04, 0.15, 0.02), Vector3(0, 0.07, 0), Toy3D.toon(Toy3D.INK, false))
	_clock_minute = Toy3D.pivot(clock, Vector3(0, 0, 0.05))
	Toy3D.box(_clock_minute, Vector3(0.03, 0.22, 0.02), Vector3(0, 0.1, 0), Toy3D.toon(UiStyle.DANGER, false))

	# Everyone else already left. Of course they did.
	for desk_spot: Vector2 in [Vector2(0.73, 0.79), Vector2(0.86, 0.93)]:
		var desk := _build_desk(_to_world(desk_spot))
		var note := Toy3D.box(desk, Vector3(0.36, 0.2, 0.02), Vector3(-0.1, 1.15, -0.15), Toy3D.toon(Color("fff176")))
		note.rotation.z = 0.08
		Toy3D.label(desk, "4:30 BYE", Vector3(-0.1, 1.15, -0.135), 0.07, UiStyle.INK, Color(0, 0, 0, 0))


func _build_manager_office() -> void:
	var left := (MANAGER_OFFICE.position.x - 0.5) * FLOOR_WIDTH
	var right := (MANAGER_OFFICE.end.x - 0.5) * FLOOR_WIDTH
	var front := (MANAGER_OFFICE.end.y - 0.5) * FLOOR_DEPTH
	var width := right - left
	var depth := front - WALL_Z
	var center_x := (left + right) * 0.5
	var center_z := (front + WALL_Z) * 0.5
	# Low, frameless glass so no bar ever crosses the manager's face on screen.
	var glass_height := 1.6
	_manager_position = _to_world(MANAGER_SPOT)

	Toy3D.box(_world, Vector3(width, 0.02, depth), Vector3(center_x, 0.01, center_z), Toy3D.toon(Color("a8744c"), false))
	var frame := Toy3D.toon(Color("e8e8f0"))
	Toy3D.box(_world, Vector3(0.08, glass_height, 0.08), Vector3(left, glass_height * 0.5, front), frame)
	Toy3D.box(_world, Vector3(width, 0.1, 0.08), Vector3(center_x, 0.05, front), frame)
	Toy3D.box(_world, Vector3(0.08, 0.1, depth), Vector3(left, 0.05, center_z), frame)

	# Self-awarded certificate.
	Toy3D.box(_world, Vector3(0.7, 0.5, 0.04), Vector3(right - 0.55, 2.3, WALL_Z + 0.03), Toy3D.toon(Color("fff8e1")))
	Toy3D.label(_world, "WORLD'S", Vector3(right - 0.55, 2.38, WALL_Z + 0.06), 0.09, UiStyle.INK, Color(0, 0, 0, 0))
	Toy3D.label(_world, "BEST BOSS", Vector3(right - 0.55, 2.24, WALL_Z + 0.06), 0.09, UiStyle.DANGER, Color(0, 0, 0, 0))

	# Big desk (hides the legs), laptop, and the famous mug.
	var desk := Toy3D.pivot(_world, _manager_position + Vector3(0, 0, 0.6))
	Toy3D.box(desk, Vector3(1.5, 0.08, 0.7), Vector3(0, 0.78, 0), Toy3D.toon(WOOD))
	Toy3D.box(desk, Vector3(1.46, 0.74, 0.06), Vector3(0, 0.38, 0.3), Toy3D.toon(WOOD_DARK))
	Toy3D.box(desk, Vector3(0.42, 0.03, 0.3), Vector3(-0.3, 0.835, -0.05), Toy3D.toon(METAL))
	var laptop_screen := Toy3D.box(desk, Vector3(0.42, 0.28, 0.02), Vector3(-0.3, 0.98, 0.1), Toy3D.toon(METAL_DARK))
	laptop_screen.rotation.x = -0.25
	Toy3D.cylinder(desk, 0.075, 0.075, 0.16, Vector3(0.45, 0.9, 0.05), Toy3D.toon(Color.WHITE))
	_mug_label = Toy3D.label(desk, "#1", Vector3(0.45, 0.9, 0.13), 0.06, UiStyle.DANGER, Color(0, 0, 0, 0))
	# Executive chair.
	var chair := Toy3D.pivot(_world, _manager_position + Vector3(0, 0, -0.55))
	Toy3D.box(chair, Vector3(0.6, 0.1, 0.5), Vector3(0, 0.5, 0), Toy3D.toon(Color("3a2e4f")))
	Toy3D.box(chair, Vector3(0.62, 0.85, 0.1), Vector3(0, 1.0, -0.25), Toy3D.toon(Color("3a2e4f")))

	# Nameplate on the glass, so the player remembers whose weekend this is.
	var plate := Toy3D.pivot(_world, Vector3(center_x, 0.45, front + 0.06))
	plate.rotation.x = -0.35
	Toy3D.box(plate, Vector3(1.7, 0.42, 0.05), Vector3.ZERO, Toy3D.toon(Color("e9c46a")))
	Toy3D.label(plate, manager_name.to_upper(), Vector3(0, 0.06, 0.03), 0.17, UiStyle.INK, Color(0, 0, 0, 0))
	Toy3D.label(plate, "HEAD OF SYNERGY", Vector3(0, -0.12, 0.03), 0.075, Color(UiStyle.INK, 0.8), Color(0, 0, 0, 0))

	# Glass walls last: they're see-through, so they're drawn over the rest.
	var glass := Toy3D.glass(Color(0.75, 0.9, 1.0, 0.16))
	var front_glass := Toy3D.box(_world, Vector3(width, glass_height, 0.04), Vector3(center_x, glass_height * 0.5, front), glass)
	front_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var side_glass := Toy3D.box(_world, Vector3(0.04, glass_height, depth), Vector3(left, glass_height * 0.5, center_z), glass)
	side_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# The danger zone on the floor while the manager looks out.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apex := Vector3(left + 0.2, 0.03, _manager_position.z)
	var corners: Array[Vector3] = [
		Vector3(-FLOOR_WIDTH * 0.5, 0.03, WALL_Z + 0.3),
		Vector3(-FLOOR_WIDTH * 0.5, 0.03, FRONT_Z),
		Vector3(left, 0.03, FRONT_Z),
	]
	for i in corners.size() - 1:
		surface.add_vertex(apex)
		surface.add_vertex(corners[i])
		surface.add_vertex(corners[i + 1])
	_vision_material = Toy3D.flat(Color(1, 0.2, 0.2, 0.16))
	_vision_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_vision_cone = MeshInstance3D.new()
	_vision_cone.mesh = surface.commit()
	_vision_cone.material_override = _vision_material
	_vision_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vision_cone.visible = false
	_world.add_child(_vision_cone)


func _build_spot(index: int) -> void:
	var spot := rules.level.spots[index]
	var at := _spot_world(index)
	match spot.kind:
		HidingSpot.Kind.DESK:
			var desk := _build_desk(at)
			_monitor_screen = Toy3D.glow(SCREEN_BLUE, 0.7)
			Toy3D.box(desk, Vector3(0.54, 0.32, 0.02), Vector3(0.1, 1.15, -0.165), _monitor_screen)
			_monitor_label = Toy3D.label(desk, "QUICK SYNC?", Vector3(0.1, 1.15, -0.15), 0.06, Color.WHITE, Toy3D.INK)
		HidingSpot.Kind.PLANT:
			Toy3D.cylinder(_world, 0.3, 0.22, 0.45, at + Vector3(0, 0.225, 0), Toy3D.toon(POT))
			Toy3D.cylinder(_world, 0.27, 0.27, 0.03, at + Vector3(0, 0.44, 0), Toy3D.toon(Color("5d4037"), false))
			_plant_leaves = Toy3D.pivot(_world, at + Vector3(0, 0.45, 0))
			for i in 8:
				var angle := TAU * i / 8.0
				var leaf_pivot := Toy3D.pivot(_plant_leaves)
				leaf_pivot.rotation = Vector3(0.0, angle, 0.0)
				var leaf := Toy3D.sphere(leaf_pivot, 0.25, Vector3(0, 0.3, 0.16), Toy3D.toon(LEAF if i % 2 == 0 else Color("3f9e48")), Vector3(0.45, 1.25, 0.14))
				leaf.rotation.x = 0.55
		HidingSpot.Kind.PRINTER:
			_printer = Toy3D.pivot(_world, at)
			Toy3D.box(_printer, Vector3(0.9, 0.6, 0.62), Vector3(0, 0.3, 0), Toy3D.toon(METAL))
			Toy3D.box(_printer, Vector3(0.84, 0.24, 0.56), Vector3(0, 0.72, 0), Toy3D.toon(Color("eceff4")))
			Toy3D.box(_printer, Vector3(0.5, 0.04, 0.3), Vector3(0, 0.62, 0.38), Toy3D.toon(Color.WHITE))
			Toy3D.box(_printer, Vector3(0.3, 0.12, 0.02), Vector3(0.2, 0.74, 0.29), Toy3D.toon(Color("1b1b2f"), false))
			_printer_label = Toy3D.label(_printer, "OK", Vector3(0.2, 0.74, 0.305), 0.07, Color("7cff9e"), Color(0, 0, 0, 0))
			_printer_light = Toy3D.glow(Color("43c97a"), 1.5)
			Toy3D.sphere(_printer, 0.035, Vector3(-0.3, 0.76, 0.29), _printer_light)
			_jam_papers = Toy3D.pivot(_world, at)
			for i in 6:
				var paper := Toy3D.box(_jam_papers, Vector3(0.22, 0.01, 0.3), Vector3(-0.5 + i * 0.2, 0.01, 0.5 + sin(i * 2.3) * 0.25), Toy3D.toon(Color.WHITE))
				paper.rotation.y = i * 0.9
			_jam_papers.visible = false
			_paper_burst = _make_burst(at + Vector3(0, 0.8, 0.2), 24, Vector3(0.14, 0.005, 0.19), Color.WHITE, 3.0)
		HidingSpot.Kind.COFFEE:
			var machine := Toy3D.pivot(_world, at)
			Toy3D.box(machine, Vector3(0.56, 1.1, 0.46), Vector3(0, 0.55, 0), Toy3D.toon(Color("5d3a29")))
			Toy3D.box(machine, Vector3(0.44, 0.36, 0.04), Vector3(0, 0.88, 0.23), Toy3D.toon(Color("2b1d16")))
			Toy3D.label(machine, "COFFEE", Vector3(0, 0.88, 0.255), 0.075, Color("ffd6a5"), Color(0, 0, 0, 0))
			Toy3D.box(machine, Vector3(0.36, 0.04, 0.16), Vector3(0, 0.3, 0.27), Toy3D.toon(METAL_DARK))
			Toy3D.cylinder(machine, 0.06, 0.05, 0.12, Vector3(0, 0.38, 0.28), Toy3D.toon(Color.WHITE))
			_decaf_sticker = Toy3D.pivot(machine, Vector3(0, 0.6, 0.245))
			var sticker := Toy3D.box(_decaf_sticker, Vector3(0.34, 0.14, 0.02), Vector3.ZERO, Toy3D.toon(UiStyle.ACCENT))
			sticker.rotation.z = -0.15
			var decaf := Toy3D.label(_decaf_sticker, "DECAF", Vector3(0, 0, 0.015), 0.08, UiStyle.INK, Color(0, 0, 0, 0))
			decaf.rotation.z = -0.15
			_decaf_sticker.visible = false
			_coffee_steam = _make_burst(at + Vector3(0, 1.15, 0), 16, Vector3(0.1, 0.1, 0.1), Color(1, 1, 1, 0.8), 1.2)
		HidingSpot.Kind.COOLER:
			Toy3D.box(_world, Vector3(0.44, 0.84, 0.44), at + Vector3(0, 0.42, 0), Toy3D.toon(Color("f4f6fb")))
			Toy3D.cylinder(_world, 0.18, 0.18, 0.44, at + Vector3(0, 1.06, 0), Toy3D.glass(Color(0.45, 0.75, 1.0, 0.7)))
			Toy3D.sphere(_world, 0.18, at + Vector3(0, 1.28, 0), Toy3D.glass(Color(0.45, 0.75, 1.0, 0.7)), Vector3(1, 0.5, 1))
			Toy3D.sphere(_world, 0.035, at + Vector3(-0.08, 0.6, 0.23), Toy3D.toon(UiStyle.DANGER))
			Toy3D.sphere(_world, 0.035, at + Vector3(0.08, 0.6, 0.23), Toy3D.toon(UiStyle.CALM_BLUE))
			_email_stream = _make_burst(at + Vector3(0, 1.2, 0), 10, Vector3(0.16, 0.01, 0.11), Color.WHITE, 1.8)
			_email_stream.one_shot = false
			_email_stream.explosiveness = 0.0
		HidingSpot.Kind.EXIT:
			var door_x := at.x
			Toy3D.box(_world, Vector3(1.0, 2.0, 0.02), Vector3(door_x, 1.0, WALL_Z + 0.01), Toy3D.glow(Color("fff3b0"), 1.2))
			var frame := Toy3D.toon(Color("4a4063"))
			Toy3D.box(_world, Vector3(0.1, 2.1, 0.12), Vector3(door_x - 0.55, 1.05, WALL_Z + 0.06), frame)
			Toy3D.box(_world, Vector3(0.1, 2.1, 0.12), Vector3(door_x + 0.55, 1.05, WALL_Z + 0.06), frame)
			Toy3D.box(_world, Vector3(1.2, 0.1, 0.12), Vector3(door_x, 2.1, WALL_Z + 0.06), frame)
			_door_pivot = Toy3D.pivot(_world, Vector3(door_x - 0.5, 0, WALL_Z + 0.05))
			Toy3D.box(_door_pivot, Vector3(1.0, 2.0, 0.06), Vector3(0.5, 1.0, 0), Toy3D.toon(Color("9aa0b5")))
			Toy3D.sphere(_door_pivot, 0.05, Vector3(0.85, 1.0, 0.06), Toy3D.toon(UiStyle.ACCENT))
			Toy3D.box(_world, Vector3(0.7, 0.26, 0.06), Vector3(door_x, 2.45, WALL_Z + 0.04), Toy3D.glow(EXIT_GREEN, 0.9))
			Toy3D.label(_world, "EXIT", Vector3(door_x, 2.45, WALL_Z + 0.08), 0.16, Color.WHITE, Color(0, 0, 0, 0))


## A desk facing the camera: table, monitor and a chair.
func _build_desk(at: Vector3) -> Node3D:
	var desk := Toy3D.pivot(_world, at)
	Toy3D.box(desk, Vector3(1.3, 0.08, 0.7), Vector3(0, 0.74, 0), Toy3D.toon(WOOD))
	for x: float in [-0.58, 0.58]:
		for z: float in [-0.28, 0.28]:
			Toy3D.box(desk, Vector3(0.07, 0.7, 0.07), Vector3(x, 0.35, z), Toy3D.toon(WOOD_DARK))
	Toy3D.box(desk, Vector3(0.08, 0.2, 0.08), Vector3(0.1, 0.88, -0.2), Toy3D.toon(METAL_DARK))
	Toy3D.box(desk, Vector3(0.62, 0.4, 0.06), Vector3(0.1, 1.15, -0.2), Toy3D.toon(Color("3a3550")))
	Toy3D.box(desk, Vector3(0.4, 0.02, 0.14), Vector3(0.1, 0.79, 0.05), Toy3D.toon(Color("eceff4")))
	Toy3D.cylinder(desk, 0.055, 0.055, 0.12, Vector3(-0.42, 0.84, 0.05), Toy3D.toon(Color("ffd166")))
	Toy3D.box(desk, Vector3(0.5, 0.08, 0.45), Vector3(0.05, 0.48, 0.62), Toy3D.toon(Color("4b4f7a")))
	Toy3D.box(desk, Vector3(0.5, 0.5, 0.08), Vector3(0.05, 0.75, 0.86), Toy3D.toon(Color("4b4f7a")))
	return desk


func _build_route() -> void:
	var dash_material := Toy3D.flat(Color(1, 1, 1, 0.75))
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(0.08, 0.01, 0.2)
	for i in rules.level.spots.size() - 1:
		var from := _hide_position(i)
		var to := _hide_position(i + 1)
		var length := from.distance_to(to)
		var count := int(length / 0.4)
		for step in count:
			var mark := MeshInstance3D.new()
			mark.mesh = dash_mesh
			mark.material_override = dash_material
			mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mark.position = from.lerp(to, (step + 0.5) / count) + Vector3(0, 0.012, 0)
			_world.add_child(mark)
			mark.look_at(to + Vector3(0, 0.012, 0), Vector3.UP)

	_next_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.54
	_next_ring.mesh = ring
	_next_ring.material_override = Toy3D.flat(Color(UiStyle.ACCENT, 0.9))
	_next_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(_next_ring)


func _build_characters() -> void:
	_manager = ToyCharacter.create_manager(manager_gender)
	_manager.head_tilt_up = 0.15
	_world.add_child(_manager)
	_manager.position = _manager_position
	_manager.set_facing_now(Vector3.BACK)

	_player = ToyCharacter.create_employee()
	_player.head_tilt_up = 0.3
	_world.add_child(_player)
	_player.position = _hide_position(0)
	_player.set_facing_now(_peek_direction(0))


func _build_effects() -> void:
	var exit_spot := _spot_world(rules.level.spots.size() - 1)
	_confetti = _make_burst(exit_spot + Vector3(0, 1.6, 0.6), 70, Vector3(0.07, 0.07, 0.015), Color.WHITE, 4.0)
	# Each piece picks a random color from this palette.
	var palette := Gradient.new()
	palette.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	palette.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	palette.colors = PackedColorArray([UiStyle.DANGER, UiStyle.ACCENT, UiStyle.GOOD, UiStyle.CALM_BLUE, Color("c77dff")])
	_confetti.color_initial_ramp = palette
	_confetti.lifetime = 2.4


## A one-shot particle burst (papers, steam, confetti...). Call restart() to fire.
func _make_burst(at: Vector3, amount: int, piece_size: Vector3, color: Color, speed: float) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.amount = amount
	particles.lifetime = 1.6
	var piece := BoxMesh.new()
	piece.size = piece_size
	var material := Toy3D.flat(color)
	material.vertex_color_use_as_albedo = true
	piece.material = material
	particles.mesh = piece
	particles.direction = Vector3.UP
	particles.spread = 55.0
	particles.initial_velocity_min = speed * 0.6
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0, -4.0, 0)
	particles.angular_velocity_min = -360.0
	particles.angular_velocity_max = 360.0
	particles.particle_flag_rotate_y = true
	particles.position = at
	_world.add_child(particles)
	return particles


# --- Geometry helpers ---

## Level layout fractions (0..1) to a 3D point on the floor.
func _to_world(floor_fraction: Vector2) -> Vector3:
	return Vector3((floor_fraction.x - 0.5) * FLOOR_WIDTH, 0.0, (floor_fraction.y - 0.5) * FLOOR_DEPTH)


func _spot_world(index: int) -> Vector3:
	return _to_world(rules.level.spots[index].position)


func _spot_world_by_kind(kind: int) -> Vector3:
	for i in rules.level.spots.size():
		if rules.level.spots[i].kind == kind:
			return _spot_world(i)
	return Vector3.ZERO


## Where the player crouches: on the far side of the object from the
## manager, so the object blocks the manager's view.
func _hide_position(index: int) -> Vector3:
	var at := _spot_world(index)
	var kind := rules.level.spots[index].kind
	if kind == HidingSpot.Kind.EXIT:
		return at + Vector3(0, 0, 0.15)
	var away := at - _manager_position
	away.y = 0.0
	return at + away.normalized() * _object_radius(kind)


## Where the player stands while pranking: in front of the object (exposed!).
func _prank_position(index: int) -> Vector3:
	var at := _spot_world(index)
	return at + Vector3(0, 0, _object_radius(rules.level.spots[index].kind) + 0.05)


## Hiding players peek towards the manager, turned a bit to the camera.
func _peek_direction(index: int) -> Vector3:
	var to_manager := (_manager_position - _hide_position(index)).normalized()
	return to_manager + Vector3(0, 0, 2.2)


func _object_radius(kind: int) -> float:
	match kind:
		HidingSpot.Kind.DESK:
			return 0.85
		HidingSpot.Kind.PLANT:
			return 0.5
		HidingSpot.Kind.PRINTER:
			return 0.65
		HidingSpot.Kind.COFFEE:
			return 0.5
		HidingSpot.Kind.COOLER:
			return 0.45
	return 0.3


func _object_height(kind: int) -> float:
	match kind:
		HidingSpot.Kind.DESK:
			return 1.35
		HidingSpot.Kind.PRINTER:
			return 0.85
		HidingSpot.Kind.COFFEE:
			return 1.1
		HidingSpot.Kind.COOLER:
			return 1.35
	return 1.2


func _is_prank_done(kind: int) -> bool:
	for i in rules.level.spots.size():
		if rules.level.spots[i].kind == kind and rules.pranks_done[i]:
			return true
	return false


## A 3D point to this control's pixels (the overlay uses the same space).
func _screen_point(world_point: Vector3) -> Vector2:
	return _camera.unproject_position(world_point)


func _star_points(center: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var radius := outer if i % 2 == 0 else inner
		var angle := -PI / 2.0 + i * PI / 5.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
