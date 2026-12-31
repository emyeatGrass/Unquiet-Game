extends CharacterBody3D

signal interaction_message(message: String)

const SPEED := 4.2
const JUMP_VELOCITY := 5.6
const GRAVITY := 17.0
const LOOK_SENSITIVITY := 0.0022

var talking := false
var _pitch := 0.0
@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
	if camera:
		camera.current = true
	if has_node("PlayerSilhouette"):
		$PlayerSilhouette.visible = false
	Dialogic.timeline_started.connect(_on_timeline_started)
	Dialogic.timeline_ended.connect(_on_timeline_ended)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump") and not talking:
		velocity.y = JUMP_VELOCITY
	if talking:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, SPEED * 10.0 * delta)
	else:
		var input_vector := Input.get_vector("left", "right", "forward", "backward")
		var right := global_transform.basis.x
		var forward := -global_transform.basis.z
		right.y = 0.0
		forward.y = 0.0
		var direction := (right.normalized() * input_vector.x + forward.normalized() * -input_vector.y).normalized()
		if direction.length_squared() > 0.001:
			velocity.x = direction.x * SPEED
			velocity.z = direction.z * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0.0, SPEED * 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, SPEED * 8.0 * delta)
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * LOOK_SENSITIVITY)
		_pitch = clampf(_pitch - event.relative.y * LOOK_SENSITIVITY, deg_to_rad(-72), deg_to_rad(72))
		camera.rotation.x = _pitch
	if event.is_action_pressed("interact") and not talking:
		_interact_nearby()

func _interact_nearby() -> void:
	var nearest: Node3D = null
	var best_distance := 2.7
	for node in get_tree().get_nodes_in_group("interactable"):
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var target := node as Node3D
		var delta := target.global_position - global_position
		var horizontal_distance := Vector2(delta.x, delta.z).length()
		if absf(delta.y) < 2.8 and horizontal_distance < best_distance:
			nearest = target
			best_distance = horizontal_distance
	if nearest == null:
		return
	var action_id := String(nearest.get_meta("action_id", ""))
	if action_id == "light_candle":
		var candle_light := nearest.get_node_or_null("CandleLight") as OmniLight3D
		if candle_light:
			candle_light.visible = not candle_light.visible
			interaction_message.emit("You light the candle. The room settles into a small circle of gold." if candle_light.visible else "You extinguish the candle.")
		return
	var timeline_id := String(nearest.get_meta("timeline_id", ""))
	if not timeline_id.is_empty() and Dialogic.timeline_exists(timeline_id):
		Dialogic.start(timeline_id)
	else:
		interaction_message.emit(String(nearest.get_meta("locked_message", "There is nothing to do here.")))

func _on_timeline_started() -> void:
	talking = true

func _on_timeline_ended() -> void:
	talking = false
