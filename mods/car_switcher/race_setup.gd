## Which car each model becomes, and the class performance of a session.
## A session's cars are metas on its TrackParams: car_switcher_class ("" = the game's car) and
## car_switcher_player ("" = random from the class). Career teams use their [teams] car.
extends RefCounted

const CarLibrary := preload("user://mods/car_switcher/car_library.gd")

## The quick race popup's choice.
static var chosen_class := ""
static var chosen_car := ""

static var _field := []  # what's left of the shuffled class: every car once before repeats
static var _first_round := true


## Every session (quick race, career, duel, time trial, multiplayer, restarts) loads through "track_loading"
## before its track and cars are built.
static func start_session() -> void:
	_field.clear()
	_first_round = true
	var params = _loading_params()
	if params == null:
		return
	var series_class = _series_class(params)
	if series_class != null: # Career series
		if not params.is_multiplayer:
			_apply_performance(params, series_class)
	elif params.is_multiplayer:
		_tag(params, CarLibrary.multiplayer)
	elif params.session != null and params.session.type == Session.Type.TimeTrial:
		_tag(params, {"class": "", "car": CarLibrary.time_trial_car})


## The quick race popup's Start race (its route change comes after start_session).
static func start_quick_race() -> void:
	var params = _loading_params()
	if params != null:
		_tag(params, {"class": chosen_class, "car": chosen_car})
		_apply_performance(params, chosen_class)


## Race cars: their career team's car, else the player's choice, else the class field. Ghosts: the player's
## choice. Replays: the class field. Outside a track (menus): "" = the game's car.
static func car_for(model: Node3D) -> String:
	var params = _track_params(model)
	if params == null:
		return ""
	var player: String = params.get_meta("car_switcher_player", "")
	var holder := model.get_parent()  # race cars: Car > CarModelPositioner > CarModel
	if holder is GhostCar and not player.is_empty():
		return player
	var car := holder.get_parent()
	if "player_controller" in car and "driver" in car:
		var team = car.get("team")
		var team_car: String = CarLibrary.teams.get(str(team.get("team_name")).to_lower(), "") if team != null else ""
		if not team_car.is_empty():
			return team_car
		if car.get("player_controller") != null and not player.is_empty():
			return player
	return _next_from_field(params)


static func _tag(params: Object, cars: Dictionary) -> void:
	params.set_meta("car_switcher_class", cars.class)
	params.set_meta("car_switcher_player", cars.car)


static func _next_from_field(params: Object) -> String:
	var cars := CarLibrary.class_cars(params.get_meta("car_switcher_class", ""))
	if cars.is_empty():
		return ""
	if _field.is_empty():
		_field = cars.duplicate()
		_field.shuffle()
		if _first_round and _field.size() > 1:
			_field.erase(params.get_meta("car_switcher_player", ""))
		_first_round = false
	return _field.pop_back()


## A copy of the session's gameplay settings (the career's or the popup's, both saved) with the class's
## [performance] values.
static func _apply_performance(params: Object, car_class: String) -> void:
	if params.has_meta("car_switcher_performance"):
		return  # a restart
	var values = CarLibrary.performance.get(car_class.to_lower())
	if not values is Dictionary:
		return
	var settings: Object = params.gameplay_settings.get_script().new()
	settings.load_data(params.gameplay_settings.get_save_data())
	for key in values:
		if settings.get(key) is float:
			settings.set(key, float(values[key]))
		else:
			push_error("[CarSwitcher] settings.cfg [performance]: no gameplay setting " + str(key))
	params.gameplay_settings = settings
	params.set_meta("car_switcher_performance", true)


## A career session's class from [series] ("" if its series has none), null outside careers.
static func _series_class(params: Object):
	for car in params.cars:
		var team = car.get("team") if car is Dictionary else null
		var series = team.get("series") if team is Object and team.get("series_id") != null else null
		if series is Object:
			return CarLibrary.series.get(str(series.get("series_name")).to_lower(), "")
	return null


static func _loading_params():
	var route_params = Main.router.get("current_params")
	var params = route_params.get("params") if route_params is Dictionary else null
	return params if params is Object else null


static func _track_params(node: Node):
	while node != null and not node is Track:
		node = node.get_parent()
	return node.get("params") if node != null else null
