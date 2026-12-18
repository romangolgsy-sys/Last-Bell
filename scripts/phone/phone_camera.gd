extends Node
class_name PhoneCamera

## Камера телефона: делает скриншот в user://photos/ и кладёт запись в PhoneData.

@export var flash_color: Color = Color(1, 1, 1)
@export var photo_dir: String = "user://photos/"

func _ready() -> void:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(photo_dir)):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(photo_dir))

func take_photo(pm: PhoneManager, camera: Camera3D = null) -> bool:
	if pm == null:
		return false
	if camera == null:
		camera = get_viewport().get_camera_3d()
	if camera == null:
		return false
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return false
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace(" ", "_")
	var filename := "photo_%s.png" % stamp
	var path := photo_dir + filename
	var err := img.save_png(path)
	if err != OK:
		return false
	var entry := {
		"file": path,
		"time": TimeManager.time_string(),
		"position": camera.global_position,
		"weather": TimeManager.current_weather
	}
	pm.data.photos.append(entry)
	pm.photo_taken.emit(entry)
	_flash(camera)
	return true

func _flash(camera: Camera3D) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 99
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color(flash_color.r, flash_color.g, flash_color.b, 0.8)
	rect.anchor_right = 1.0
	rect.anchor_bottom = 1.0
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	var t := create_tween()
	t.tween_property(rect, "color:a", 0.0, 0.2)
	t.tween_callback(func():
		if is_instance_valid(layer):
			layer.queue_free()
	)
