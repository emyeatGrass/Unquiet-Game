extends Node
## Builds collision for floors, walls, stairs and doors when the scene starts.

@export var skip_doors := false   # true = no collision on doors (walk through them)
@export var skip_stairs := false  # true = you are placing your own ramps


func _ready() -> void:
	var root := get_parent()

	# One static body with no scale, kept at the world origin.
	var body := StaticBody3D.new()
	body.name = "GeneratedCollision"
	body.top_level = true
	add_child(body)

	var count := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null or not _wants_collision(root.get_path_to(mesh_instance)):
			continue

		# Apply position, rotation and scale to the vertices themselves,
		# so stretched pieces don't give the physics engine a scaled shape.
		var faces: PackedVector3Array = mesh_instance.global_transform * mesh_instance.mesh.get_faces()
		if faces.is_empty():
			continue

		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true  # flat panels are solid from both sides
		shape.set_faces(faces)

		var collider := CollisionShape3D.new()
		collider.shape = shape
		body.add_child(collider)
		count += 1

	print("Generated collision for %d meshes" % count)


func _wants_collision(path: NodePath) -> bool:
	var in_map := path.get_name(0) == &"Map"
	var is_floor_or_wall := false

	for i in path.get_name_count():
		var part := String(path.get_name(i))
		if part.contains("Door"):
			return not skip_doors
		if part.begins_with("stairs") and skip_stairs:
			return false
		if part == "Floor" or part == "Walls":
			is_floor_or_wall = true

	return in_map and is_floor_or_wall
