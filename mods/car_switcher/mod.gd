## Swaps the game's car model for Gran Turismo 4 / F1 25 / Assetto Corsa / Project Motor Racing cars.
##   car_library.gd      settings.cfg + cars/ (read at game start)
##   race_setup.gd       which car each model becomes, class performance per session
##   car_model_switch.gd the game's CarModel with the car's parts
##   car_shaders.gd      the game's car shaders drawing the car's own textures
##   quick_race_rows.gd  Class / Your Car in the quick race popup
extends Node

const CarLibrary := preload("user://mods/car_switcher/car_library.gd")
const RaceSetup := preload("user://mods/car_switcher/race_setup.gd")
const QuickRaceRows := preload("user://mods/car_switcher/quick_race_rows.gd")

const CAR_MODEL_SCENES := ["res://assets/models/car_model.tscn"]
const QUICK_RACE_SCENE := "res://ui/ui_quick_race/ui_quick_race"


func _ready() -> void:
	# load settings and cars/classes
	CarLibrary.load_all()

	# Hook the car_model script (to replace the model as determined by the race setup session)
	get_parent().extend_script("user://mods/car_switcher/car_model_switch.gd", CAR_MODEL_SCENES)

	# Add rows to the quick race popup once it is visible
	get_tree().node_added.connect(_on_node_added)

	# Determine which classes and cars to use for a session
	while Main.router == null:  # set by the main scene, after the autoloads
		await get_tree().process_frame
	Main.router.route_changed.connect(_on_route_changed)


func _on_node_added(node: Node) -> void:
	if node.scene_file_path.get_basename() == QUICK_RACE_SCENE:
		QuickRaceRows.add_to(node)


func _on_route_changed(route_name: String) -> void:
	if route_name == "track_loading":
		RaceSetup.start_session()
