extends RefCounted

const UNIFORM := &"zonepatches_fullbright"
const MAP_SHADERS := [
	"res://materials/alpha_pbr.gdshader",
	"res://materials/brick_shader_graffitti.gdshader",
	"res://materials/default_pbr.gdshader",
	"res://materials/glass.gdshader",
	"res://materials/treeleaf.gdshader",
	"res://materials2/custom_material/custom_material.gdshader",
	"res://materials2/custom_material/custom_material_alpha.gdshader",
	"res://materials2/z_shaders/rainbow.gdshader",
]

var _original_sources: Dictionary[Shader, String] = {}
var _installed := false
var _active := false


func set_active(active: bool) -> void:
	if active and not _installed and DisplayServer.get_name() != "headless":
		_install()
	if _installed and active != _active:
		RenderingServer.global_shader_parameter_set(UNIFORM, active)
		_active = active


func release() -> void:
	if not _installed:
		return
	for shader in _original_sources:
		shader.code = _original_sources[shader]
	_original_sources.clear()
	RenderingServer.global_shader_parameter_remove(UNIFORM)
	_installed = false
	_active = false


func _install() -> void:
	RenderingServer.global_shader_parameter_add(UNIFORM, RenderingServer.GLOBAL_VAR_TYPE_BOOL, false)
	_installed = true

	for path in MAP_SHADERS:
		var shader := load(path) as Shader
		if shader == null:
			continue
		var source := shader.code
		var patched := _patch(source, path)
		if patched.is_empty():
			push_warning("[ZonePatches] Could not patch map shader " + path)
			continue
		_original_sources[shader] = source
		shader.code = patched


func _patch(source: String, path: String) -> String:
	var patched := source.replace("AO = baked_ao(lightmap);", """
		AO = baked_ao(lightmap);
		if (zonepatches_fullbright) {
			AO += 0.12 * (1.0 - smoothstep(0.0, 0.40, AO));
		}""".strip_edges())
	if path == "res://materials/treeleaf.gdshader":
		patched = source.replace("ALBEDO = vec3(0.0);",
			"ALBEDO = zonepatches_fullbright ? ALBEDO * 0.12 : vec3(0.0);")
	if patched == source or not source.begins_with("shader_type spatial;"):
		return ""
	return patched.replace("shader_type spatial;",
		"shader_type spatial;\nglobal uniform bool zonepatches_fullbright;")
