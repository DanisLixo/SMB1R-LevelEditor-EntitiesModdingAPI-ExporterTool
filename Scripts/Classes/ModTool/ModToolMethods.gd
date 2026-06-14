class_name ModTool extends Node

## Used methods from the Mod Tool and the Mod Loader.

enum Open {NOTHING, FOLDER, FILE}

static func get_dir_paths_in_dir(src_dir_path: String) -> Array:
	var dir_paths := []

	var dir := DirAccess.open(src_dir_path)

	if dir == null:
		printerr("Encountered an error (%s) when attempting to open a directory, with the path: %s" % [error_string(DirAccess.get_open_error()), src_dir_path])
		return dir_paths

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while (file_name != ""):
		if file_name == "." or file_name == "..":
			file_name = dir.get_next()
			continue
		if dir.current_is_dir():
			dir_paths.push_back(src_dir_path.path_join(file_name))
		file_name = dir.get_next()

	return dir_paths

static func is_file_extension(path: String, excluded_extensions: PackedStringArray) -> bool:
	var is_extension := false

	for extension in excluded_extensions:
		var file_name := path.get_file()
		if(extension in file_name):
			is_extension = true
			break
		else:
			is_extension = false

	return is_extension

static func get_flat_view_dict(p_dir := "res://", p_match := "", p_match_file_extensions: Array[StringName] = [], p_match_is_regex := false, include_empty_dirs := false, ignored_dirs: Array[StringName] = []) -> PackedStringArray:
	var data: PackedStringArray = []
	var regex: RegEx

	if p_match_is_regex:
		regex = RegEx.new()
		var _compile_error: int = regex.compile(p_match)
		if not regex.is_valid():
			return data

	var dirs := [p_dir]
	var first := true
	while not dirs.is_empty():
		var dir_name : String = dirs.back()
		var dir := DirAccess.open(dir_name)
		dirs.pop_back()

		if dir_name.lstrip("res://").get_slice("/", 0) in ignored_dirs:
			continue

		if dir:
			var _dirlist_error: int = dir.list_dir_begin()
			var file_name := dir.get_next()
			if include_empty_dirs and not dir_name == p_dir:
				data.append(dir_name)
			while file_name != "":
				if not dir_name == "res://":
					first = false
				# ignore hidden, temporary, or system content
				if not file_name.begins_with(".") and not file_name.get_extension() == "tmp":
					# If a directory, then add to list of directories to visit
					if dir.current_is_dir():
						dirs.push_back(dir.get_current_dir() + "/" + file_name)
					# If a file, check if we already have a record for the same name
					else:
						var path := dir.get_current_dir() + ("/" if not first else "") + file_name
						# grab all
						if not p_match and not p_match_file_extensions:
							data.append(path)
						# grab matching strings
						elif not p_match_is_regex and p_match and file_name.contains(p_match):
							data.append(path)
						# garb matching file extension
						elif p_match_file_extensions and file_name.get_extension() in p_match_file_extensions:
							data.append(path)
						# grab matching regex
						elif p_match_is_regex:
							var regex_match := regex.search(path)
							if regex_match != null:
								data.append(path)
				# Move on to the next file in this directory
				file_name = dir.get_next()
			# We've exhausted all files in this directory. Close the iterator.
			dir.list_dir_end()
	return data

static func file_copy(src: String, dst: String) -> void:
	var dst_dir := dst.get_base_dir()

	if not DirAccess.dir_exists_absolute(dst_dir):
		DirAccess.make_dir_recursive_absolute(dst_dir)

	DirAccess.copy_absolute(src, dst)

static func build_zip(source_dir_path: String = "", obj_zip_name: String = "", open := Open.NOTHING) -> Array:
	var obj_zip_path := ObjectsHandler.export_path.path_join(obj_zip_name)
	print("started")
	
	var writer := ZIPPacker.new()
	var err := writer.open(obj_zip_path)
	if not err == OK:
		printerr("Couldn't make zip file: %s" % obj_zip_path)
		writer.close_file()
		writer.close()
		DirAccess.remove_absolute(obj_zip_path)
		
		return [SourceCodeHandler.SourceError.ZIP_NOT_CREATED, obj_zip_name]
	
	# Get all file paths inside the mod folder
	var path_obj_files = ModTool.get_flat_view_dict(source_dir_path)
	
	# Loop over each file path
	for i in path_obj_files.size():
		var path_obj_file := path_obj_files[i] as String
		# Check for excluded file extensions
		if ModTool.is_file_extension(path_obj_file, ObjectsHandler.excluded_file_extensions):
			# Dont add files with unwanted extensions to the zip
			path_obj_files.remove_at(i)
			continue
		
		if (path_obj_file.get_file().to_lower() == "objectinfo.json"):
			var file = FileAccess.open(path_obj_file, FileAccess.READ)
			var json: Dictionary = JSON.parse_string(file.get_as_text())
			file.close()
			
			var scene_path: String = json.get("scene", null)
			
			if (scene_path == null):
				printerr("Object info is missing crucial info, regenerate it.")
				writer.close_file()
				writer.close()
				DirAccess.remove_absolute(obj_zip_path)
				
				return [SourceCodeHandler.SourceError.OBJECT_FILE_MISSING, obj_zip_name, "Scene inside ObjectInfo couldn't be found, are you using 'res://'?"]
			
			if (scene_path.contains("res://")):
				scene_path = scene_path.replace("res:/", SourceCodeHandler.directory)
			else:
				scene_path = source_dir_path.path_join(scene_path)
			
			if (!FileAccess.file_exists(scene_path)):
				printerr("Scene for current object %s does not exists." % obj_zip_name.get_basename())
				writer.close_file()
				writer.close()
				DirAccess.remove_absolute(obj_zip_path)
				
				return [SourceCodeHandler.SourceError.SCENE_FILE_MISSING, obj_zip_name, scene_path]
			
		# If it's a .import file
		if path_obj_file.get_extension() == "import":
			# Get the path to the imported file
			var path_imported_file := _get_imported_file_path(path_obj_file)
			# And add it to the mod file paths
			if not path_imported_file == "":
				path_obj_files.append(path_imported_file)

	# Add each file to the mod zip
	for i in path_obj_files.size():
		var path_file_from_folder: String = path_obj_files[i]
		var path_obj_file_data := FileAccess.open(path_file_from_folder, FileAccess.READ)
		
		if (path_obj_file_data == null):
			printerr("Something went wrong with a file (%s), reopen the source code project and try again." % path_file_from_folder.get_file())
			
			writer.close_file()
			writer.close()
			DirAccess.remove_absolute(obj_zip_path)
			
			return [SourceCodeHandler.SourceError.OBJECT_FILE_MISSING, obj_zip_name, path_file_from_folder]
		
		var path_obj_file_length := path_obj_file_data.get_length()
		var path_obj_file_buffer := path_obj_file_data.get_buffer(path_obj_file_length)
		
		var path_file_to_zip: String = ""
		var found_res_path := false
		
		var sliced_path_arr := path_file_from_folder.split("/")
		for path_idx in sliced_path_arr:
			var path_slice: String = path_idx
			if (str(path_slice) == "custom_objects-unpacked" || str(path_slice) == ".godot"):
				found_res_path = true
			
			if (!found_res_path): continue
			
			path_file_to_zip = path_file_to_zip.path_join(path_slice)

		writer.start_file(path_file_to_zip) # path inside the zip file
		writer.write_file(path_obj_file_buffer)
		writer.close_file()

	writer.close()
	
	match(open):
		Open.FILE:
			# Open the export dir
			var file_manager_path: String = obj_zip_path
			if OS.has_feature("macos"):
				file_manager_path = "file://" + file_manager_path
			OS.shell_open(file_manager_path)
		Open.FOLDER:
			OS.shell_open(ObjectsHandler.export_path)
	
	return [SourceCodeHandler.SourceError.OK, obj_zip_name, ""]

static func _get_imported_file_path(import_file_path: String) -> String:
	var config := ConfigFile.new()

	# Open file
	var error := config.load(import_file_path)
	if error != OK:
		printerr("Failed to load import file -> " + str(error))

	# Get the path to the imported file
	# Imported file example path:
	# res://.godot/imported/ImportedPNG.png-eddc81c8e2d2fc90950be5862656c2b5.stex
	var imported_file_path := config.get_value('remap', 'path', '') as String

	if imported_file_path == '':
		printerr("No remap path found in import file -> " + import_file_path)
		return ''
	
	var imported_file_from_source := imported_file_path.replace("res:/", SourceCodeHandler.directory)
	
	return imported_file_from_source
