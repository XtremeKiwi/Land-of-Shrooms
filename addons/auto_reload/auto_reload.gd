@tool
extends EditorPlugin
## Reloads open scenes when another program changes their files.
## Never saves anything. Scenes with unsaved changes are left alone, with a warning.

const CHECK_INTERVAL := 1.0

## Scene path -> hash of the file version that the editor has open.
var _known: Dictionary[String, String] = {}
## Scene path -> hash of a changed file, waiting to be handled.
var _changed: Dictionary[String, String] = {}


func _enter_tree() -> void:
	scene_saved.connect(_on_scene_saved)
	var timer := Timer.new()
	timer.wait_time = CHECK_INTERVAL
	timer.autostart = true
	timer.timeout.connect(_check)
	add_child(timer)


## Saving from the editor is not an outside change.
func _on_scene_saved(path: String) -> void:
	_known[path] = FileAccess.get_md5(path)
	_changed.erase(path)


func _check() -> void:
	var files := EditorInterface.get_resource_filesystem()
	if files.is_scanning() or EditorInterface.is_playing_scene():
		return

	var open_scenes := EditorInterface.get_open_scenes()
	for path: String in _known.keys():
		if path not in open_scenes:
			_known.erase(path)
			_changed.erase(path)

	var found_new_change := false
	for path in open_scenes:
		var file_hash := FileAccess.get_md5(path)
		if path.is_empty() or file_hash.is_empty():
			continue
		if path not in _known:
			_known[path] = file_hash
		elif file_hash != _known[path] and file_hash != _changed.get(path, ""):
			_changed[path] = file_hash
			found_new_change = true

	if found_new_change:
		# Let Godot find new files and scripts first. Handle the scenes at the next check,
		# which also gives the other program time to finish writing.
		files.scan()
	elif _changed:
		_handle_changes()


func _handle_changes() -> void:
	var unsaved := EditorInterface.get_unsaved_scenes()
	for path: String in _changed.keys():
		_known[path] = _changed[path]
		if path in unsaved:
			_notify("%s was changed outside Godot, but you have unsaved changes, so it was not reloaded. Saving will overwrite the outside change." % path.get_file(), true)
		else:
			EditorInterface.reload_scene_from_path(path)
			_notify("Reloaded %s" % path.get_file(), false)
	_changed.clear()


func _notify(message: String, is_warning: bool) -> void:
	var severity := EditorToaster.SEVERITY_WARNING if is_warning else EditorToaster.SEVERITY_INFO
	EditorInterface.get_editor_toaster().push_toast(message, severity)
	print("Auto Reload: ", message)
