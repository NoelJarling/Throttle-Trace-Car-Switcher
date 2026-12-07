extends RefCounted


const DIR := "user://mods/car_switcher/"
const REQUIRED_PARTS := ["Chassis", "FrontWing", "RearWing"]
const TEXTURES := ["albedo_texture", "roughness_texture", "metallic_texture"]


static var teams := {}  # career team name = car
static var series := {}  # career series name = class
static var performance := {}  # class = {gameplay setting: value}
static var time_trial_car := ""
static var multiplayer := {}  # {"class", "car"}
static var names := {}  # car -> car.cfg name
static var _classes := {}  # class -> {"name", "cars"}
static var _cars := {}  # car -> glb scene (top-level nodes = parts), null if unusable


static func load_all() -> void:
	# Load settings file values
	var settings := ConfigFile.new()
	settings.load(DIR + "settings.cfg")
	teams = _section(settings, "teams")
	series = _section(settings, "series")
	performance = _section(settings, "performance")
	time_trial_car = str(settings.get_value("time_trial", "car", "")).strip_edges()
	multiplayer = _session_cars(settings, "multiplayer")

	# Load car and class names from the "cars" folder in this mod
	for car in DirAccess.get_directories_at(DIR + "cars"):
		if FileAccess.file_exists(_path(car, "car.glb")):
			_add_car(car)

	# Sort classes alphanumerically
	_sort_classes()


static func class_names() -> Array:
	return _classes.values().map(func(car_class): return car_class.name)


static func class_cars(car_class: String) -> Array:
	return _classes.get(car_class.to_lower(), {"cars": []}).cars


## Loaded on first use.
static func get_car(car: String) -> Node3D:
	if not _cars.has(car):
		_cars[car] = _load_car(car)
	return _cars[car]


static func _section(settings: ConfigFile, section: String) -> Dictionary:
	var values := {}
	if settings.has_section(section):
		for key in settings.get_section_keys(section):
			var value = settings.get_value(section, key)
			values[key.to_lower()] = value.strip_edges() if value is String else value
	return values


static func _session_cars(settings: ConfigFile, section: String) -> Dictionary:
	return {
		"class": str(settings.get_value(section, "class", "")).strip_edges(),
		"car": str(settings.get_value(section, "car", "")).strip_edges(),
	}


static func _path(car: String, file: String) -> String:
	return DIR + "cars/" + car + "/" + file


## Classes and their cars by name.
static func _sort_classes() -> void:
	var sorted := _classes.values()
	sorted.sort_custom(func(a, b): return a.name.naturalnocasecmp_to(b.name) < 0)
	_classes.clear()
	for car_class in sorted:
		car_class.cars.sort_custom(func(a, b): return names[a].naturalnocasecmp_to(names[b]) < 0)
		_classes[car_class.name.to_lower()] = car_class


static func _add_car(car: String) -> void:
	var config := ConfigFile.new()
	config.load(_path(car, "car.cfg"))
	names[car] = str(config.get_value("car", "name", car))
	var car_classes = config.get_value("car", "classes", [])
	for car_class in (car_classes if car_classes is Array else [car_classes]):
		car_class = str(car_class).strip_edges()
		if not car_class.is_empty():
			_classes.get_or_add(car_class.to_lower(), {"name": car_class, "cars": []}).cars.append(car)


static func _load_car(car: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(_path(car, "car.glb"), state) != OK:
		push_error("[CarSwitcher] can't read " + _path(car, "car.glb"))
		return null
	var scene := document.generate_scene(state)
	for part in REQUIRED_PARTS:
		if not scene.get_node_or_null(part) is MeshInstance3D:
			push_error("[CarSwitcher] %s has no %s mesh" % [car, part])
			scene.free()
			return null
	if body_material(scene).albedo_texture == null:
		push_error("[CarSwitcher] %s: the Chassis has no texture" % car)
		scene.free()
		return null

	_add_mipmaps(scene)
	var glass := scene.get_node_or_null("Glass") as MeshInstance3D
	if glass != null:
		var material := glass.mesh.surface_get_material(0) as BaseMaterial3D
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # the import's depth pre-pass hides what's behind
		material.cull_mode = BaseMaterial3D.CULL_BACK  # like the body
	return scene


static func body_material(scene: Node3D) -> BaseMaterial3D:
	return scene.get_node("Chassis").mesh.surface_get_material(0) as BaseMaterial3D


## Textures loaded at run time have no mipmaps (shimmer far away). The parts share the atlases.
static func _add_mipmaps(scene: Node3D) -> void:
	var copies := {}
	for part in scene.get_children():
		if not (part is MeshInstance3D and part.mesh != null):
			continue
		for surface in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(surface) as BaseMaterial3D
			if material == null:
				continue
			for property in TEXTURES:
				var texture: Texture2D = material.get(property)
				if texture != null:
					if not copies.has(texture):
						copies[texture] = _with_mipmaps(texture)
					material.set(property, copies[texture])


static func _with_mipmaps(texture: Texture2D) -> Texture2D:
	var image := texture.get_image()
	if image == null or image.has_mipmaps():
		return texture
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
