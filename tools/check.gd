extends SceneTree
func _initialize() -> void:
	await process_frame
	var files := []
	_walk("res://scripts", files)
	_walk("res://tools", files)
	for f in files:
		var s = load(f)
		if s == null or not (s as Script).can_instantiate():
			print("FAIL ", f)
	print("checked ", files.size())
	quit()
func _walk(dir: String, out: Array) -> void:
	for d in DirAccess.get_directories_at(dir):
		_walk(dir + "/" + d, out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and f != "check.gd":
			out.append(dir + "/" + f)
