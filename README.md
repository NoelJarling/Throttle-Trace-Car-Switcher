# Throttle Trace Car Switcher

⚠️ Use this mod with caution as it changes gameplay aspects of the game ⚠️

Class performance values only apply to single player career and quick races. Time trials and multiplayer races only change the look of the cars. Carefully test the mod after every game update.

Please also treat it more like a tech demo. I might deprecate this mod at any time.

The mod is kept intentionally simple. Replays get random cars from the race's class and don't show the same model as the AI / player in a race.

An unofficial mod for [Throttle Trace](https://store.steampowered.com/app/4535730/) that replaces the game's car model with other car models and lets you race a class of cars in quick races. Specific car models can also be assigned to teams in career mode.

- **`mods/car_switcher/mod.gd`** is the entry point. It loads the cars and settings and hooks the game's car model.
- **`car_model_switch.gd`** extends the game's car model script and swaps the model of every car (quick races, career, time trial, multiplayer, replays, ghosts).
- **`race_setup.gd`** decides which car each model becomes and applies a class's performance values per session.
- **`car_library.gd`**, **`car_shaders.gd`** and **`quick_race_rows.gd`** load the cars and settings, patch the game's car shaders and add the quick race rows.
- **`mods/car_switcher/settings.cfg`** holds the performance values per class, the class for each career series, the car for each career team and the cars for time trials and multiplayer.

Only the look of the cars changes. Physics, collisions and sound stay the game's own, apart from the class performance values.

The class performance uses the gameplay car performance settings for a race and does not implement custom physics.

Built for Throttle Trace v0.42.0 (Godot 4.6). Game updates may break it.

**No cars are included.** Car models are not part of this repository; the mod needs your own models in the `cars/` folder (see [Cars](#cars)). Without any, every car keeps the game's model.

## Install

### 1. Install the mod loader

The game has no built-in mod support. Install the [Throttle Trace Mod Loader](https://github.com/NoelJarling/Throttle-Trace-Mod-Loader) first, including the `--enable-mods` launch option.

Version 1.2.0 of the mod loader is required.

### 2. Copy `mods/` into the game's user data folder

| OS      | User data folder                                    |
|---------|-----------------------------------------------------|
| Linux   | `~/.local/share/godot/app_userdata/Throttle Trace/` |
| Windows | `%APPDATA%\Godot\app_userdata\Throttle Trace\`      |

Afterwards the user data folder should look like this:

```
Throttle Trace/            (user data folder)
├── mod_loader/
│   └── mod_loader.gd
├── mods/
│   └── car_switcher/
│       ├── mod.gd
│       ├── car_library.gd
│       ├── car_model_switch.gd
│       ├── car_shaders.gd
│       ├── quick_race_rows.gd
│       ├── race_setup.gd
│       ├── settings.cfg
│       └── cars/
│           └── <car>/
│               ├── car.glb
│               └── car.cfg
```

## Usage

1. Open a quick race. Under **Laps** there are two new rows:
   - **Class**: the cars of this class make up the field. **None** = the game's own car for everyone.
   - **Your Car**: your car from the class. **Random** = a random car from the class.
2. Press **Start race**. The choice holds for this race and its restarts. Leaving the track resets it.

Career teams listed in `settings.cfg` `[teams]` always drive their own car.

Time trials and multiplayer races have no popup rows: their cars come from [`[time_trial]`](#time_trial) and [`[multiplayer]`](#multiplayer) in `settings.cfg`.

The cars and `settings.cfg` are read once at game start. Restart the game after changing them.

## Cars

Each car is a folder in `mods/car_switcher/cars/`. The folder name is the car's id.

### `car.glb`

A glTF binary in the game's car model space: metres, +Y up, +Z towards the nose, +X to the car's left, origin and ground level as in the game's own car model. Its top-level nodes replace the game's parts of the same name:

| Node | Required | Content |
|---|---|---|
| `Chassis` | yes | the body |
| `FrontWing` | yes | front wing |
| `RearWing` | yes | rear wing (the game retires a car without one) |
| `FrontLeft`, `FrontRight`, `RearLeft`, `RearRight` | no | wheels, placed at the node position. Surface 0 = tyre (gets the game's tyre material, so compound and wear colours work), further surfaces keep their own materials |
| `Glass` | no | see-through glass, drawn alpha-blended |

`Chassis`, `FrontWing` and `RearWing` have one surface each and share one texture atlas (the base colour texture of the `Chassis` material). Texels with alpha below 0.5 are cut out. An optional metallic-roughness texture on the `Chassis` material sets the gloss: R clearcoat, G roughness, B metallic, A specular.

The game's suspension, steering wheel, number and driver are hidden.

### `car.cfg` (optional)

- `name`: shown in the **Your Car** dropdown. Default: the folder name.
- `classes`: the classes the car belongs to. Every class of any car appears in the **Class** dropdown.

## Settings

`mods/car_switcher/settings.cfg`:

```ini
[time_trial]
car="f1_26_rb"

[multiplayer]
class="F1 2026"
car="f1_26_rb"

[performance]
"GT3"={"engine_power": 0.363, "drag_coefficient": 0.0055, "braking_power": 0.42, "base_cornering_speed": 0.514}

[series]
"Vroomula 1"="GT3"

[teams]
"Red Bull Racing"="f1_26_rb"
```

### `[time_trial]`

`car="<car folder>"`: your car and the ghost cars in time trials. Empty = the game's own car. Only the look changes; time trials always use the game's performance.

### `[multiplayer]`

- `class`: the class whose cars the other drivers get (random, every car of the class once before repeats). Empty = the game's own car.
- `car`: your own car. Empty = a random car from `class`.

Only the look changes; multiplayer races always use the game's performance. The cars are not synced: every player picks their own cars for the others, so each player may see different cars. Co-op career sessions use [`[teams]`](#teams) like any career, but without the class performance.

### `[performance]`

Values for single player races whose field is set to that class in the quick race popup, or career sessions of a series mapped to that class in [`[series]`](#series) (class names are not case sensitive). Not used in time trials, editor test races, co-op career or multiplayer.

Each key is a float field of the game's gameplay settings (`engine_power`, `drag_coefficient`, `drag_exponent`, `braking_power`, `engine_braking`, `base_cornering_speed`, ...). The values are set for this race on a copy of the gameplay settings; the gameplay tab's own values stay as they are. Unknown keys are reported in the game log.

The former `gravity`, `drs` and `ers` keys are gone: since the game's 2026-12-07 update its own slope gravity is real (9.81 m/s²) and wheelspin no longer needs scaling, so the mod only sets gameplay settings. Remove these keys from older `settings.cfg` files.

The values in `settings.cfg` are fitted to real lap times at Laguna Seca for GT3, Hypercar / LMDh / LMH and MX5 Cup.

### `[series]`

`"<career series name>"="<class>"`: career sessions of that series use the class's `[performance]` values. The series name is the series "name" in the career database (default database: `Vroomula 1`, `Vroomula 2`) and is not case sensitive. Series not listed race with the game's own performance.

This sets only the performance. The cars of career teams come from `[teams]`.

### `[teams]`

`"<career team name>"="<car folder>"`: every driver of that team drives this car. Your own team's car replaces **Your Car**. Team names come from the career database and are not case sensitive.

## Uninstall

Delete `mods/car_switcher/` from the user data folder.
