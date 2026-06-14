extends Node

var TEMPLATE_FOLDER_PATH = get_local_folder_dir("ObjectTemplate")

var JSON_TEMPLATE := {
	"scene": "MainScene.tscn",
	"offset": [0, 0],
	"group": "",
	
	"properties": {
		"name" : "ExampleObject",
		"description" : "Example Description. Hi!",
		"type" : "entity",
		"icon": {
			"texture": "res://Assets/Sprites/Blocks/BubbleNoteBlock.json",
			"region_override": [0, 0, 16, 16]
		},
		"secondary_icon": {
			"texture": "Assets/Sprites/Blocks/Crate.json",
			"region_override": [0, 0, 16, 16]
		}
	},
	"tile": {
		"source_id": 0,
		"terrain_id": 0,
		"tile_coords": 0,
		"flip_h": 0,
		"flip_v": 0
	},
	"metadata": {"comment": "Here are things that sets what an object can be used to, like being able to be stored inside a block."
		
	}
}

var excluded_file_extensions: PackedStringArray = [".csv.import"]

var export_path := ""

func get_local_folder_dir(path_join := "") -> String:
	var exe_path := OS.get_executable_path()
	var exe_dir  := exe_path.get_base_dir()

	# Test that exe dir is writeable, if not fallback to user://
	var test_file = exe_dir.path_join("test.txt")
	var f = FileAccess.open(test_file, FileAccess.WRITE)
	if f:
		f.close()
		var dir = DirAccess.open(exe_dir)
		if dir:
			dir.remove(test_file.get_file())
		return exe_dir.path_join(path_join)
	else:
		push_warning("Mods can't be loaded on portable mode, falling back to \"user://\".")
		return "res://".path_join(path_join)

func import_object_from_zip(zip_path := "", destination_dir := SourceCodeHandler.directory) -> SourceCodeHandler.SourceError:
	var reader := ZIPReader.new()
	var error = reader.open(zip_path)
	
	if (error != OK):
		printerr("Failed to import ZIP file.")
		return SourceCodeHandler.SourceError.ZIP_NOT_EXTRACTED
	
	var files := reader.get_files()
	
	var has_info := false
	for file_path in files:
		if (file_path.get_file() == "ObjectInfo.json"):
			has_info = true
			break
	
	if (!has_info):
		printerr("Failed to import ZIP file. Not valid.")
		return SourceCodeHandler.SourceError.ZIP_NOT_EXTRACTED
	
	for file_path in files:
		var target_file_path := destination_dir.path_join(file_path)
		
		create_subdirectories(file_path, destination_dir)
		
		var data = reader.read_file(file_path)
		var file = FileAccess.open(target_file_path, FileAccess.WRITE)
		
		if file != null:
			file.store_buffer(data)
	
	OS.shell_open(SourceCodeHandler.directory.path_join("custom_objects-unpacked"))
	
	return SourceCodeHandler.SourceError.OK

func create_subdirectories(file_path := "", destination_dir := "") -> void:
	var sub_dir := file_path.get_base_dir()
	var target_sub_dir := destination_dir.path_join(sub_dir)
	
	if (sub_dir != ""):
		create_subdirectories(sub_dir, destination_dir)
		
	if (!DirAccess.dir_exists_absolute(target_sub_dir)):
		DirAccess.make_dir_recursive_absolute(target_sub_dir)
