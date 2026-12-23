class_name CharacterStage
extends Control
## A small "stage" showing the 3D toy employee and/or manager, with the
## manager's nameplate. Used by the menu, manager setup, intro panel and
## results screen. Other scripts just set the properties below; the stage
## builds and animates the characters itself.
##
## How it works: the backdrop is drawn in 2D (_draw), the characters live in
## a small 3D world inside a transparent SubViewport on top of it, and the
## nameplate is drawn in 2D on top of everything.

@export var show_employee: bool = true
@export var show_manager: bool = true
@export var show_nameplate: bool = true

var manager_gender: String = "male"
var manager_name: String = ""
var manager_mood: String = "smug"
var manager_pose: String = "stand"
var manager_meltdown: float = 0.0
## If not empty, the manager cycles through these moods (setup preview).
var manager_mood_cycle: Array[String] = []
var employee_pose: String = "idle"
var employee_expression: String = "sneaky"

const EMPLOYEE_X := -0.85
const MANAGER_X := 0.85

var _time: float = 0.0
var _backdrop := UiStyle.box(Color("ffe8c2"), 26, 5, UiStyle.INK, 0.0)
var _floor := UiStyle.box(Color("d9d3ea"), 0, 0, Color.TRANSPARENT, 0.0)
var _world: Node3D
var _camera: Camera3D
var _overlay: Control
var _employee: ToyCharacter
var _manager: ToyCharacter
var _built_gender: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor.corner_radius_bottom_left = 22
	_floor.corner_radius_bottom_right = 22

	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.offset_left = 5
	container.offset_top = 5
	container.offset_right = -5
	container.offset_bottom = -5
	add_child(container)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true # Each stage has its own little 3D world.
	viewport.transparent_bg = true # The 2D backdrop shows through.
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.gui_disable_input = true
	container.add_child(viewport)

	_world = Node3D.new()
	viewport.add_child(_world)
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("fff0e0")
	environment.ambient_light_energy = 0.6
	world_environment.environment = environment
	_world.add_child(world_environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -30, 0)
	light.light_color = Color("fff4e0")
	_world.add_child(light)

	_camera = Camera3D.new()
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.fov = 33.0
	_world.add_child(_camera)
	_camera.look_at_from_position(Vector3(0, 1.35, 4.9), Vector3(0, 0.85, 0))
	_camera.make_current()

	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)


func _process(delta: float) -> void:
	_time += delta
	_sync_characters()
	_overlay.queue_redraw()


## Creates/removes characters to match the settings and passes on poses.
func _sync_characters() -> void:
	if show_employee and _employee == null:
		_employee = ToyCharacter.create_employee()
		_employee.add_blob_shadow()
		_world.add_child(_employee)
	if _employee != null:
		_employee.visible = show_employee
		_employee.position = Vector3(EMPLOYEE_X, 0, 0)
		_employee.pose = employee_pose
		_employee.expression = employee_expression
		_employee.face_direction(Vector3(0.45 + sin(_time * 0.9) * 0.15, 0, 1))

	# A new gender means a new body and outfit: rebuild the manager.
	if show_manager and (_manager == null or _built_gender != manager_gender):
		if _manager != null:
			_manager.queue_free()
		_manager = ToyCharacter.create_manager(manager_gender)
		_manager.add_blob_shadow()
		_world.add_child(_manager)
		_built_gender = manager_gender
	if _manager != null:
		_manager.visible = show_manager
		var x := MANAGER_X if show_employee else 0.0
		_manager.position = Vector3(x, 0, 0)
		var mood := manager_mood
		if not manager_mood_cycle.is_empty():
			mood = manager_mood_cycle[int(_time / 1.6) % manager_mood_cycle.size()]
		var pose := manager_pose
		if pose == "stand" and mood == "fuming":
			pose = "tantrum"
		elif pose == "stand" and mood == "looking":
			pose = "look"
		_manager.pose = pose
		_manager.expression = mood
		_manager.meltdown = manager_meltdown
		var turn := 0.0
		if show_employee:
			# Pointing: turn far enough that the arm visibly aims at the employee.
			turn = -1.1 if pose == "point" else -0.45
		_manager.face_direction(Vector3(turn + sin(_time * 0.8 + 1.0) * 0.15, 0, 1))


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	draw_style_box(_backdrop, Rect2(Vector2.ZERO, size))
	var floor_top := h * 0.70
	draw_style_box(_floor, Rect2(5, floor_top, w - 10, h - floor_top - 5))
	draw_line(Vector2(5, floor_top), Vector2(w - 5, floor_top), Color(UiStyle.INK, 0.25), 3.0)


func _draw_overlay() -> void:
	if not show_manager or not show_nameplate or _manager == null or size.y <= 0.0:
		return
	# The SubViewport sits 5 px inside the stage border.
	var feet := _camera.unproject_position(_manager.position) + Vector2(5, 5)
	_draw_nameplate(feet + Vector2(0, 6), size.y / 215.0)


func _draw_nameplate(top_center: Vector2, s: float) -> void:
	var display_name := manager_name if manager_name != "" else "???"
	var font := ThemeDB.fallback_font
	var name_size := maxi(int(15.0 * s), 10)
	var title_size := maxi(int(8.5 * s), 8)
	var width := maxf(font.get_string_size(display_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x + 24.0 * s, 90.0 * s)
	var plate := Rect2(top_center.x - width * 0.5, top_center.y, width, 30.0 * s)
	CharacterPainter.rounded_rect(_overlay, plate, 6.0 * s, Color("e9c46a"))
	_overlay.draw_string(font, Vector2(plate.position.x, plate.position.y + 15.0 * s), display_name.to_upper(),
		HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, name_size, UiStyle.INK)
	_overlay.draw_string(font, Vector2(plate.position.x, plate.position.y + 26.0 * s), "HEAD OF SYNERGY",
		HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, title_size, Color(UiStyle.INK, 0.75))
