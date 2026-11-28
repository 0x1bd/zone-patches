extends CanvasLayer

const Fullbright := preload("fullbright.gd")
const MENU_KEY := KEY_F8

var _fullbright := Fullbright.new()
var _panel: PanelContainer
var _toggle: CheckButton
var _mouse_mode := Input.MOUSE_MODE_VISIBLE
var _mouse_scene_id := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_build_menu()
	set_process(false)
	get_tree().scene_changed.connect(_on_scene_changed)
	print("[ZonePatches] Loaded.")


func _exit_tree() -> void:
	_fullbright.release()
	_restore_mouse()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	if event.keycode == MENU_KEY or (_panel.visible and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if not event.echo:
			_set_menu_visible(not _panel.visible)
	elif _panel.visible and _toggle.has_focus() and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		if not event.echo:
			_toggle.button_pressed = not _toggle.button_pressed


func _process(_delta: float) -> void:
	_fullbright.update_camera()


func _on_scene_changed() -> void:
	_set_menu_visible(false)
	_fullbright.refresh(get_tree().current_scene)


func _set_fullbright(enabled: bool) -> void:
	_fullbright.enabled = enabled
	set_process(enabled)
	_fullbright.refresh(get_tree().current_scene)


func _set_menu_visible(visible: bool) -> void:
	if _panel.visible == visible:
		return
	_panel.visible = visible
	if visible:
		_mouse_mode = Input.mouse_mode
		if _mouse_mode in [Input.MOUSE_MODE_CAPTURED, Input.MOUSE_MODE_HIDDEN,
				Input.MOUSE_MODE_CONFINED_HIDDEN]:
			_mouse_scene_id = _current_scene_id()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_toggle.grab_focus()
	else:
		_restore_mouse()


func _restore_mouse() -> void:
	if _mouse_scene_id != 0 and _mouse_scene_id == _current_scene_id():
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = _mouse_mode
	_mouse_scene_id = 0


func _current_scene_id() -> int:
	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		return tree.current_scene.get_instance_id()
	return 0


func _build_menu() -> void:
	_panel = PanelContainer.new()
	_panel.name = "ModMenu"
	_panel.hide()
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = -156
	_panel.offset_right = -12
	_panel.offset_top = 12

	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.08, 0.08, 0.08, 0.92)
	background.set_corner_radius_all(4)
	background.content_margin_left = 10
	background.content_margin_right = 10
	background.content_margin_top = 4
	background.content_margin_bottom = 4
	_panel.add_theme_stylebox_override("panel", background)

	_toggle = CheckButton.new()
	_toggle.name = "Fullbright"
	_toggle.text = "Fullbright"
	_toggle.toggled.connect(_set_fullbright)
	_panel.add_child(_toggle)
