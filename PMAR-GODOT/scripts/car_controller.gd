extends CharacterBody3D
class_name PMARCar

@export var acceleration := 24.0
@export var reverse_power := 11.0
@export var max_speed := 52.0
@export var steering_power := 1.65
@export var drag := 5.5

var speed := 0.0
var steering := 0.0
var camera_pivot: Node3D
var camera: Camera3D
var wheel_nodes: Array[Node3D] = []

func _ready() -> void:
	_build_car()
	_build_camera()

func _physics_process(delta: float) -> void:
	var throttle := Input.get_action_strength("accelerate")
	var brake_input := Input.get_action_strength("brake")
	var steer_input := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	if throttle > 0.0:
		speed = move_toward(speed, max_speed, acceleration * delta)
	elif brake_input > 0.0:
		if speed > 1.0:
			speed = move_toward(speed, 0.0, acceleration * 1.7 * delta)
		else:
			speed = move_toward(speed, -max_speed * 0.28, reverse_power * delta)
	else:
		speed = move_toward(speed, 0.0, drag * delta)
	if Input.is_action_pressed("handbrake"):
		speed = move_toward(speed, 0.0, 25.0 * delta)
	steering = move_toward(steering, steer_input, 4.0 * delta)
	var steer_factor := clamp(absf(speed) / 10.0, 0.0, 1.0)
	rotate_y(-steering * steering_power * steer_factor * delta * signf(speed if absf(speed) > 0.1 else 1.0))
	var forward := -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	velocity.y -= 24.0 * delta
	move_and_slide()
	_update_wheels(delta)

func _build_car() -> void:
	var collision := CollisionShape3D.new()
	var collision_box := BoxShape3D.new()
	collision_box.size = Vector3(2.0, 1.15, 4.25)
	collision.shape = collision_box
	collision.position = Vector3(0, 0.78, 0)
	add_child(collision)
	var body_mat := _mat(Color(0.035, 0.22, 0.52), 0.22, 0.72)
	var glass_mat := _mat(Color(0.035, 0.075, 0.095), 0.12, 0.48)
	var rubber_mat := _mat(Color(0.012, 0.014, 0.016), 0.94, 0.0)
	var rim_mat := _mat(Color(0.55, 0.61, 0.65), 0.24, 0.88)
	_add_box(self, Vector3(2.05, 0.48, 4.35), Vector3(0, 0.78, 0), body_mat)
	_add_box(self, Vector3(1.72, 0.62, 2.0), Vector3(0, 1.27, -0.22), glass_mat)
	_add_box(self, Vector3(1.9, 0.18, 0.18), Vector3(0, 0.62, -2.2), _mat(Color(0.015,0.02,0.025),0.35,0.4))
	for x in [-1.04, 1.04]:
		for z in [-1.42, 1.42]:
			var wheel := Node3D.new()
			wheel.position = Vector3(x, 0.48, z)
			add_child(wheel)
			var tire := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.43
			cyl.bottom_radius = 0.43
			cyl.height = 0.28
			tire.mesh = cyl
			tire.rotation.z = PI / 2.0
			tire.material_override = rubber_mat
			wheel.add_child(tire)
			var rim := MeshInstance3D.new()
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = 0.25
			rim_mesh.bottom_radius = 0.25
			rim_mesh.height = 0.295
			rim.mesh = rim_mesh
			rim.rotation.z = PI / 2.0
			trim.material_override = rim_mat
			wheel.add_child(trim)
			wheel_nodes.append(wheel)
	for x in [-0.68, 0.68]:
		var lamp_material := _mat(Color(0.82,0.94,1.0),0.16,0.15)
		lamp_material.emission_enabled = true
		lamp_material.emission = Color(0.55,0.78,1.0)
		lamp_material.emission_energy_multiplier = 1.3
		_add_box(self, Vector3(0.42,0.12,0.07), Vector3(x,0.86,-2.19), lamp_material)
	_add_box(self, Vector3(0.42,0.1,0.07), Vector3(-0.68,0.83,2.19), _mat(Color(0.8,0.025,0.018),0.25,0.1))
	_add_box(self, Vector3(0.42,0.1,0.07), Vector3(0.68,0.83,2.19), _mat(Color(0.8,0.025,0.018),0.25,0.1))

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 2.5, 0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 4.0, 9.5)
	camera.rotation_degrees.x = -15.0
	camera.fov = 72.0
	camera.current = true
	camera_pivot.add_child(camera)

func _process(delta: float) -> void:
	if camera_pivot:
		camera_pivot.global_position = camera_pivot.global_position.lerp(global_position + Vector3.UP * 1.8, 1.0 - exp(-5.0 * delta))
		camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y, rotation.y, 1.0 - exp(-4.0 * delta))

func _update_wheels(delta: float) -> void:
	for wheel in wheel_nodes:
		wheel.rotate_x(-speed * delta / 0.43)

func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh
