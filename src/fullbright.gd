extends RefCounted

const Shaders := preload("fullbright_shaders.gd")
const FLIGHT_VIEWPORT := ^"CanvasLayer/MainViewport/SubViewportContainer/SubViewport"
const MIN_AMBIENT_ENERGY := 0.5

var enabled := false
var _shaders := Shaders.new()
var _viewport: SubViewport
var _camera: Camera3D
var _original: Environment
var _source: Environment
var _override: Environment


func refresh(scene: Node) -> void:
	var viewport: SubViewport
	if enabled and is_instance_valid(scene):
		viewport = scene.get_node_or_null(FLIGHT_VIEWPORT) as SubViewport
	_viewport = viewport
	update_camera()


func update_camera() -> void:
	var camera: Camera3D
	if is_instance_valid(_viewport):
		camera = _viewport.get_camera_3d()

	if not is_instance_valid(camera):
		_restore_camera()
		return
	if not is_instance_valid(_camera) or _camera != camera:
		_restore_camera()
		_camera = camera
		_shaders.set_active(true)

	if _override == null or camera.environment != _override:
		_original = camera.environment
	var source := _original
	if source == null:
		var world := camera.get_world_3d()
		if world != null:
			source = world.environment if world.environment != null else world.fallback_environment
	if _override != null and camera.environment == _override and source == _source:
		return

	_source = source
	_override = source.duplicate() as Environment if source != null else Environment.new()
	var ambient_luminance := _override.ambient_light_color.srgb_to_linear().get_luminance()
	var energy := _override.ambient_light_energy * ambient_luminance
	if _override.ambient_light_source != Environment.AMBIENT_SOURCE_COLOR or energy < MIN_AMBIENT_ENERGY:
		_override.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_override.ambient_light_color = Color.WHITE
		_override.ambient_light_energy = MIN_AMBIENT_ENERGY
		_override.ambient_light_sky_contribution = 0.0
	if _override.tonemap_mode == Environment.TONE_MAPPER_LINEAR:
		_override.tonemap_mode = Environment.TONE_MAPPER_AGX
	camera.environment = _override


func release() -> void:
	_restore_camera()
	_shaders.release()


func _restore_camera() -> void:
	if _override != null and is_instance_valid(_camera) and _camera.environment == _override:
		_camera.environment = _original
	_camera = null
	_original = null
	_source = null
	_override = null
	_shaders.set_active(false)
