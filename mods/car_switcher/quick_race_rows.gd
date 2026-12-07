## Class and Your Car rows in the quick race popup, under Laps, built from the game's own row scenes.
extends RefCounted

const CarLibrary := preload("user://mods/car_switcher/car_library.gd")
const RaceSetup := preload("user://mods/car_switcher/race_setup.gd")

const ROW_SCENE := "res://ui/ui_settings/ui_settings_item/ui_settings_item.tscn"
const OPTION_SCENE := "res://ui/ui_option_button/ui_option_button.tscn"


## Called before the popup is ready, so its settings group wires the rows' descriptions like its own.
static func add_to(quick_race: Node) -> void:
	var laps := quick_race.find_child("LapCountSpin", true, false)
	var form = quick_race.get("form")
	if laps == null or form == null or not form.has_signal("confirmed"):
		push_error("[CarSwitcher] quick race popup changed (no LapCountSpin / form.confirmed): no car rows")
		return
	form.confirmed.connect(_on_start_race)

	var class_option := _add_row(laps.get_parent(), "Class",
			"Sets the cars used for this race. Some classes have different car performance.")
	var car_option := _add_row(class_option.get_parent(), "Your Car",
			"Select your car. Random assigns a car from the class.")
	_add_item(class_option, "None", "")
	for car_class in CarLibrary.class_names():
		_add_item(class_option, car_class, car_class, car_class == RaceSetup.chosen_class)
	_fill_cars(car_option)

	class_option.item_selected.connect(func(index: int):
		RaceSetup.chosen_class = class_option.get_item_metadata(index)
		_fill_cars(car_option))
	car_option.item_selected.connect(func(index: int):
		RaceSetup.chosen_car = car_option.get_item_metadata(index))


## Start race builds the race's TrackParams, then loads the "track_loading" route.
static func _on_start_race(_config) -> void:
	Main.router.route_changed.connect(_on_route_changed, CONNECT_ONE_SHOT)


static func _on_route_changed(route_name: String) -> void:
	if route_name == "track_loading":
		RaceSetup.start_quick_race()


## Styled like the Weather row.
static func _add_row(after: Node, text: String, description: String) -> OptionButton:
	var row = load(ROW_SCENE).instantiate()
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"HeaderSmall"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var option = load(OPTION_SCENE).instantiate()
	option.custom_minimum_size = Vector2(200, 38)
	option.size_flags_horizontal = Control.SIZE_FILL
	option.clip_text = true
	option.fit_to_longest_item = false
	option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	option.set("shape", 3)
	row.add_child(label)
	row.add_child(option)
	row.set("description_text", description)
	row.set("label", label)
	row.set("input", option)
	after.add_sibling(row)
	row.owner = after.owner  # the settings group finds its rows with find_children(): owned nodes only
	return option


static func _fill_cars(car_option: OptionButton) -> void:
	var cars := CarLibrary.class_cars(RaceSetup.chosen_class)
	if not RaceSetup.chosen_car in cars:
		RaceSetup.chosen_car = ""
	car_option.clear()
	_add_item(car_option, "Random", "")
	for car in cars:
		_add_item(car_option, CarLibrary.names[car], car, car == RaceSetup.chosen_car)


static func _add_item(option: OptionButton, text: String, value: String, selected := false) -> void:
	option.add_item(text)
	option.set_item_metadata(option.item_count - 1, value)
	if selected:
		option.select(option.item_count - 1)
