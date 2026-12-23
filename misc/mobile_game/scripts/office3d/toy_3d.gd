class_name Toy3D
extends RefCounted
## Building blocks for the "toy diorama" 3D look, made only from Godot's
## built-in shapes (no model files):
##   - toon(): a cartoon material (hard light/shadow edge) with an ink outline
##   - box(), sphere(), capsule(), cylinder(): add a shape to a parent node
##   - label(): 3D text (signs, nameplates, monitor screens)
##
## The outline trick: a second "pass" draws the same shape slightly bigger
## (grow), only its inside faces (cull front), in flat ink color. From the
## camera that looks like a cartoon outline around every shape.

const INK := Color("2b2340")
const OUTLINE_GROW := 0.022

static var _outline_material: StandardMaterial3D
static var _toon_cache: Dictionary = {}


static func outline_material() -> StandardMaterial3D:
	if _outline_material == null:
		_outline_material = StandardMaterial3D.new()
		_outline_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline_material.albedo_color = INK
		_outline_material.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline_material.grow = true
		_outline_material.grow_amount = OUTLINE_GROW
	return _outline_material


## A cartoon material. Shared (cached) per color, so never edit the result;
## use toon_unique() for materials you want to change while playing.
static func toon(color: Color, outlined: bool = true) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), outlined]
	if not _toon_cache.has(key):
		_toon_cache[key] = toon_unique(color, outlined)
	return _toon_cache[key]


static func toon_unique(color: Color, outlined: bool = true) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material.specular_mode = BaseMaterial3D.SPECULAR_TOON
	material.roughness = 0.75
	material.rim_enabled = true
	material.rim = 0.25
	material.rim_tint = 0.6
	if outlined:
		material.next_pass = outline_material()
	return material


## Ignores lighting: always exactly this color (route marks, highlights).
static func flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


## Glows by itself (screens, windows, lamps). Each call makes a new material,
## so its color can be changed later.
static func glow(color: Color, energy: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.next_pass = outline_material()
	return material


static func glass(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.1
	material.metallic_specular = 0.8
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


# --- Shapes. Each returns the new MeshInstance3D, already added to parent. ---

static func box(parent: Node3D, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, position, material)


static func sphere(parent: Node3D, radius: float, position: Vector3, material: Material,
		scale: Vector3 = Vector3.ONE, hemisphere: bool = false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	# A full sphere is 2 radii tall; Godot's hemisphere needs height == radius.
	mesh.height = radius if hemisphere else radius * 2.0
	mesh.is_hemisphere = hemisphere
	mesh.radial_segments = 32
	mesh.rings = 16
	var instance := _add(parent, mesh, position, material)
	instance.scale = scale
	return instance


## A pill shape standing upright. height includes the round ends.
static func capsule(parent: Node3D, radius: float, height: float, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.0)
	mesh.radial_segments = 24
	return _add(parent, mesh, position, material)


## A cylinder (or a cone, if one radius is 0).
static func cylinder(parent: Node3D, top_radius: float, bottom_radius: float, height: float,
		position: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 24
	return _add(parent, mesh, position, material)


## 3D text facing +Z. letter_height is in meters.
static func label(parent: Node3D, text: String, position: Vector3, letter_height: float,
		color: Color = Color.WHITE, outline_color: Color = INK) -> Label3D:
	var text_node := Label3D.new()
	text_node.text = text
	text_node.font_size = 64
	text_node.pixel_size = letter_height / 64.0
	text_node.modulate = color
	text_node.outline_modulate = outline_color
	text_node.outline_size = 12 if outline_color.a > 0.0 else 0
	text_node.position = position
	parent.add_child(text_node)
	return text_node


## An empty node to group or rotate other shapes around a point (a "pivot").
static func pivot(parent: Node, position: Vector3 = Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = position
	parent.add_child(node)
	return node


static func _add(parent: Node3D, mesh: Mesh, position: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance
