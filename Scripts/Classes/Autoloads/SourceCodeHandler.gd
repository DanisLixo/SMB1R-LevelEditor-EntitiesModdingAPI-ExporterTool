extends Node

enum SourceError {
	OK, 
	VERSION_NOT_FOUND, VERSION_MISMATCH, 
	EMPTY_OBJECTS_FOLDER, MISSING_FOLDERS, MISSING_VERSION_FILE,
	NO_EXPORT_PATH, ZIP_NOT_CREATED, OBJECT_FILE_MISSING, SCENE_FILE_MISSING, ZIP_NOT_EXTRACTED
}

var source_version := ""

var is_valid := false

var changing_directories := false
signal directory_changed

var first_open := true
var directory := "":
	set(value):
		directory = value
		changing_directories = true
		directory_changed.emit()
		changing_directories = false
		
		if (value != "" && first_open):
			MainApplication.force_error(is_valid_source_code(value))
			first_open = false

var FOLDER_VALIDATION_LIST := ["addons", "assets", "godotgif", "resources", "scenes", "scripts"]

func is_valid_source_code(dir := "") -> SourceError:
	is_valid = false
	
	var folder_validation := FOLDER_VALIDATION_LIST.size()
	for folder in DirAccess.get_directories_at(dir):
		var folder_name := str(folder.to_lower())
		if (folder_name.to_lower() in FOLDER_VALIDATION_LIST 
		&& (!DirAccess.get_directories_at(dir.path_join(folder)).is_empty() || !DirAccess.get_files_at(dir.path_join(folder)).is_empty())):
			folder_validation -= 1
	
	if (folder_validation > 0):
		printerr("Folders not found.")
		return SourceError.MISSING_FOLDERS
	
	var version = FileAccess.open(dir.path_join("version.txt"), FileAccess.READ)
	if (FileAccess.file_exists(dir.path_join("snapshot_version.txt"))):
		version = FileAccess.open(dir.path_join("snapshot_version.txt"), FileAccess.READ)
	
	if (version == null):
		printerr("Version not found.")
		return SourceError.MISSING_VERSION_FILE
	
	source_version = version.get_as_text().replace("\n", "")
	
	is_valid = true
	
	return is_current_version()

func is_current_version() -> SourceError:
	if (!NetworkHandler.found_server_version()):
		printerr("Took to long to find version. No warning will be shown.")
		return SourceError.VERSION_NOT_FOUND
	
	var is_equal := NetworkHandler.server_version == source_version
	
	if (is_equal):
		print("Current Server version (%s) is equal to used source code version (%s)." % [NetworkHandler.server_version, source_version])
		return SourceError.OK
	else:
		printerr("Current Server version (%s) is different to used source code version (%s)." % [NetworkHandler.server_version, source_version])
		return SourceError.VERSION_MISMATCH
