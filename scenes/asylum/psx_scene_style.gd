@tool
extends Node

@export var breathe := 0.0
@export var snap_grid := Vector2(140.0, 78.75)
@export var warm_tint := Color(0.84, 0.81, 0.78, 1.0)
@export_range(0.0, 1.0) var color_saturation := 0.78
@export var fog_start := 6.0
@export var fog_end := 20.0
@export var rescan_interval := 0.5

const SHADER := preload("res://assets/environment/wrong_house/shaders/psx_scene.gdshader")
const WRONG_HOUSE_MATERIAL := preload("res://assets/environment/wrong_house/psx_material.tres")
var _white: Texture2D
var _rescan := 0.0

func _ready() -> void:
	var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	_white = ImageTexture.create_from_image(image)
	call_deferred("_apply_to_scene")

func _process(delta: float) -> void:
	_rescan -= delta
	if _rescan <= 0.0:
		_rescan = rescan_interval
		_apply_to_scene()

func _apply_to_scene() -> void:
	var scene := get_tree().edited_scene_root if Engine.is_editor_hint() else get_tree().current_scene
	if scene:
		_visit(scene)

func _visit(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh:
			var is_wrong_house := _from_wrong_house(node)
			for surface in range(mesh_node.mesh.get_surface_count()):
				var current := mesh_node.get_active_material(surface)
				if is_wrong_house:
					var source: Material = mesh_node.mesh.surface_get_material(surface)
					if source == null:
						source = current
					var texture: Texture2D
					var tint := Color.WHITE
					if source is StandardMaterial3D:
						var original := source as StandardMaterial3D
						texture = original.albedo_texture
						tint = original.albedo_color
					var wrong_mat: ShaderMaterial
					if current is ShaderMaterial and (current as ShaderMaterial).shader == WRONG_HOUSE_MATERIAL.shader:
						wrong_mat = current as ShaderMaterial
					else:
						wrong_mat = WRONG_HOUSE_MATERIAL.duplicate() as ShaderMaterial
					wrong_mat.set_shader_parameter("use_atlas", texture == null)
					if texture:
						wrong_mat.set_shader_parameter("albedo_tex", texture)
						wrong_mat.set_shader_parameter("albedo_tint", tint)
					wrong_mat.set_shader_parameter("breathe", 0.0)
					wrong_mat.set_shader_parameter("snap_grid", snap_grid)
					wrong_mat.set_shader_parameter("color_gain", 1.25)
					wrong_mat.set_shader_parameter("ambient_lift", 1.00)
					wrong_mat.set_shader_parameter("color_saturation", 0.48)
					wrong_mat.set_shader_parameter("color_tint", Color(0.94, 0.81, 0.724, 1.0))
					wrong_mat.set_shader_parameter("fog_start", fog_start)
					wrong_mat.set_shader_parameter("fog_end", fog_end)
					wrong_mat.set_shader_parameter("fog_color", Color(0.045, 0.03, 0.045, 1.0))
					mesh_node.set_surface_override_material(surface, wrong_mat)
					continue
				if current is ShaderMaterial and (current as ShaderMaterial).shader == SHADER:
					var existing_style := current as ShaderMaterial
					existing_style.set_shader_parameter("warm_tint", warm_tint)
					existing_style.set_shader_parameter("color_saturation", color_saturation)
					existing_style.set_shader_parameter("color_gain", 0.60)
					existing_style.set_shader_parameter("ambient_lift", 1.00)
					existing_style.set_shader_parameter("breathe", 0.0)
					existing_style.set_shader_parameter("snap_grid", snap_grid)
					existing_style.set_shader_parameter("fog_start", fog_start)
					existing_style.set_shader_parameter("fog_end", fog_end)
					existing_style.set_shader_parameter("fog_color", Color(0.045, 0.03, 0.045, 1.0))
					continue
				# If a wrong_house override is present, recover the GLB's imported material
				# so its own texture is preserved under the shared scene shader.
				var source: Material = current
				if current is ShaderMaterial:
					source = mesh_node.mesh.surface_get_material(surface)
				var material := ShaderMaterial.new()
				material.shader = SHADER
				var texture: Texture2D = _white
				var tint := Color.WHITE
				if source is StandardMaterial3D:
					var old := source as StandardMaterial3D
					texture = old.albedo_texture if old.albedo_texture else _white
					tint = old.albedo_color
				material.set_shader_parameter("albedo_tex", texture)
				material.set_shader_parameter("albedo_tint", tint)
				material.set_shader_parameter("warm_tint", warm_tint)
				material.set_shader_parameter("color_saturation", color_saturation)
				material.set_shader_parameter("color_gain", 0.60)
				material.set_shader_parameter("ambient_lift", 1.00)
				material.set_shader_parameter("breathe", 0.0)
				material.set_shader_parameter("snap_grid", snap_grid)
				material.set_shader_parameter("fog_start", fog_start)
				material.set_shader_parameter("fog_end", fog_end)
				material.set_shader_parameter("fog_color", Color(0.045, 0.03, 0.045, 1.0))
				mesh_node.set_surface_override_material(surface, material)
	for child in node.get_children():
		_visit(child)

func _from_wrong_house(node: Node) -> bool:
	var current: Node = node
	while current:
		if current.scene_file_path.begins_with("res://assets/environment/wrong_house/"):
			return true
		current = current.get_parent()
	return false
