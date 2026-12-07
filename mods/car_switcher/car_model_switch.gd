## The game's CarModel with another car's parts: glb nodes replace the same-named nodes before the game's
## _ready() caches them (wings, wheels, steering wheel). Extra meshes (Glass, CockpitCut) go under the Chassis.
extends "res://assets/models/car_model.gd"

const CarLibrary := preload("user://mods/car_switcher/car_library.gd")
const CarShaders := preload("user://mods/car_switcher/car_shaders.gd")
const RaceSetup := preload("user://mods/car_switcher/race_setup.gd")

# Onboard near clip in model metres, for cars with their own camera anchors
const T_CAM_NEAR := 0.23  # F1 25's T-Cam value: the airbox and fairing in front of the eye
const COCKPIT_NEAR := 0.02  # the halo's side tubes pass close to the eye
const DEFAULT_NEAR := 0.05  # Godot's default (the game never sets it)
const TELEPORT_DISTANCE := 5.0  # model metres in one step: a reset or pit teleport, the wheels don't spin

var _cockpit_cut: MeshInstance3D  # hidden in the game's cockpit view, like its halo cut
var _own_cameras := false
var _wheel_radius := {}
var _last_position := Vector3.INF  # the first step moves "infinitely": no spin


func _ready() -> void:
	var car := CarLibrary.get_car(RaceSetup.car_for(self))
	if car != null:
		_switch_to(car)
	super()
	set_physics_process(not _wheel_radius.is_empty())
	process_physics_priority = 1000  # after the car moved


func set_onboard_view(enabled: bool, cut_halo: = false) -> void:
	super(enabled, cut_halo)
	if _cockpit_cut != null:
		_cockpit_cut.visible = not (enabled and cut_halo)
	if _own_cameras:
		var near := (COCKPIT_NEAR if cut_halo else T_CAM_NEAR) * global_basis.get_scale().x
		get_viewport().get_camera_3d().near = near if enabled else DEFAULT_NEAR


# Rotate the cars wheels every physics tick
func _physics_process(_delta: float) -> void:
	var forward := (global_basis.inverse() * (global_position - _last_position)).z
	_last_position = global_position
	if absf(forward) < TELEPORT_DISTANCE:
		for wheel in _wheel_radius:
			wheel.rotation.x = wrapf(wheel.rotation.x + forward / _wheel_radius[wheel], -PI, PI)


func _switch_to(car: Node3D) -> void:
	var body := CarLibrary.body_material(car)
	if not CarShaders.paint_car([mat, damage_mat], body):
		push_error("[CarSwitcher] the game's car shader changed in an update, keeping the game's car")
		return
	CarShaders.paint_outline(highlight_mat, body)
	mat.set_shader_parameter("halo_cut_min", Vector3.ONE * 100.0)  # an empty box: ours is the CockpitCut mesh
	mat.set_shader_parameter("halo_cut_max", Vector3.ONE * -100.0)

	for part in sprung_mass.get_children():
		if part is MeshInstance3D and not car.has_node(NodePath(part.name)):
			part.hide()  # suspension, number
	if driver != null:
		driver.hide()
		driver = null  # else the game shows it again when leaving the onboard view

	for part in car.get_children():
		var target := find_child(part.name, true, false) as Node3D
		if target != null:
			_place(part, target)
		elif part is MeshInstance3D:
			_add_to_chassis(part, car.get_node("Chassis").position)
	_own_cameras = car.has_node("TCamAnchor")


## Parts are in model space.
func _place(part: Node3D, target: Node3D) -> void:
	var position := part.position
	if target.get_parent() == sprung_mass:
		position = sprung_mass.transform.affine_inverse() * position
	if not (part is MeshInstance3D and target is MeshInstance3D):
		target.position = position  # camera anchors
		return
	target.mesh = part.mesh
	target.transform = Transform3D(Basis.IDENTITY, position)
	if target in [fl_wheel, fr_wheel, rl_wheel, rr_wheel]:
		if part.mesh.get_aabb().size.y > 0.1:
			_wheel_radius[target] = part.mesh.get_aabb().size.y / 2.0
		return
	target.set_instance_shader_parameter("car_cut", 1.0)
	if target == steering_wheel:
		target.set_surface_override_material(0, mat)  # the game's has its own grey


func _add_to_chassis(part: MeshInstance3D, chassis_position: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = "CarSwitcher" + part.name
	mesh.mesh = part.mesh
	mesh.position = part.position - chassis_position
	if part.name == "CockpitCut":
		mesh.set_surface_override_material(0, mat)
		_cockpit_cut = mesh
	else:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # Glass
	chassis.add_child(mesh)
