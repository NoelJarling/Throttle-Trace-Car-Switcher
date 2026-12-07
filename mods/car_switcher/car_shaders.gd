## The game's car shaders, patched to draw the car's own texture instead of the livery mask in team colours.
## Each key is a line of the game's shader, replaced by its value.
extends RefCounted

## All lines must be found, else the car isn't switched.
const CAR_PATCHES := {
	"uniform sampler2D base_texture: source_color;": """uniform sampler2D base_texture: source_color;
uniform sampler2D car_texture: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D car_surface: hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool car_surface_on = false;""",

	# alpha < 0.5 = cut-out. Mask red: the game's paint code treats the whole car as paint.
	"vec3 tex_rgb = texture(base_texture, UV).rgb;": """vec4 car_tex = texture(car_texture, UV);
	if (car_tex.a < 0.5) { discard; }
	vec3 car_rgb = car_tex.rgb;
	vec3 tex_rgb = vec3(1.0, 0.0, 0.0);""",

	"ALBEDO = mix(painted_albedo, fabric_albedo, fabric_mask);": "ALBEDO = car_rgb;",
}

## Cosmetic, skipped if missing: flat paint instead of metal grain and carbon weave. With a surface atlas:
## R clearcoat, G roughness, B metallic, A specular.
const PAINT_PATCHES := {
	"NORMAL_MAP = mix(texture(metal_normal, metal_uv).rgb, texture(fabric_normal, fabric_uv).rgb, fabric_mask);": "",
	"ROUGHNESS = mix(texture(metal_roughness, metal_uv).r, texture(fabric_roughness, fabric_uv).r, fabric_mask);": "ROUGHNESS = mix(mix(0.5, 0.12, (1.0 - tinted) * lit), 0.85, fabric_mask);",
	"METALLIC = mix(texture(metal_metallic, metal_uv).r, fabric_metallic, fabric_mask);": """METALLIC = 0.0;
	if (car_surface_on) {
		vec4 car_surf = texture(car_surface, UV);
		CLEARCOAT = car_surf.r;
		CLEARCOAT_ROUGHNESS = car_surf.g;
		ROUGHNESS = car_surf.g;
		METALLIC = car_surf.b;
		SPECULAR = car_surf.a;
	}""",
}

## Cosmetic, skipped if missing: the highlight outline (replays, incidents) skips cut-out texels on parts
## with instance uniform car_cut (else GT4 cut-outs show as slabs).
const OUTLINE_PATCHES := {
	"uniform vec3 color : source_color = vec3(1.0, 1.0, 1.0);": """uniform vec3 color : source_color = vec3(1.0, 1.0, 1.0);
uniform sampler2D car_texture: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float car_cut = 0.0;""",
	"ALBEDO = color;": """if (car_cut > 0.5 && texture(car_texture, UV).a < 0.5) { discard; }
	ALBEDO = color;""",
}

static var _patched := {}  # game shader -> patched shader, null if a line is missing


## False (nothing changed) if the game's shaders changed in an update.
static func paint_car(materials: Array, body: BaseMaterial3D) -> bool:
	var shaders := materials.map(func(material): return _patch(material.shader, CAR_PATCHES, PAINT_PATCHES))
	if shaders.has(null):
		return false
	for i in materials.size():
		materials[i].shader = shaders[i]
		materials[i].set_shader_parameter("car_texture", body.albedo_texture)
		materials[i].set_shader_parameter("car_surface", body.roughness_texture)
		materials[i].set_shader_parameter("car_surface_on", body.roughness_texture != null)
	return true


static func paint_outline(outline: ShaderMaterial, body: BaseMaterial3D) -> void:
	outline.render_priority = -1  # before the car glass, else the cage outline shows over window banners
	var shader := _patch(outline.shader, OUTLINE_PATCHES)
	if shader != null:
		outline.shader = shader
		outline.set_shader_parameter("car_texture", body.albedo_texture)


static func _patch(original: Shader, required: Dictionary, optional := {}) -> Shader:
	if not _patched.has(original):
		_patched[original] = _patched_code(original.code, required, optional)
	return _patched[original]


static func _patched_code(code: String, required: Dictionary, optional: Dictionary) -> Shader:
	if not required.keys().all(func(line): return line in code):
		return null
	for patches in [required, optional]:
		for line in patches:
			code = code.replace(line, patches[line])
	var shader := Shader.new()
	shader.code = code
	return shader
