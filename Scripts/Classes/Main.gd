class_name MainApplication extends TextureRect

@onready var source_path := %SourcePath
@onready var export_path := %ExportPath

@onready var create_button := $CreateObject
@onready var export_single_btn := $ExportSingleObject

@onready var source_warning := %SourceWarning
@onready var objects_path_warning := %ObjectsFolderWarning

@onready var source_error := %SourceError
@onready var object_file_missing_error := %ObjectFileError
@onready var object_zip_error := %ZipExportError
@onready var object_import_error := %ZipImportError
@onready var scene_missing_error := %SceneMissingError

signal process_error(code: SourceCodeHandler.SourceError)

static func force_error(code: SourceCodeHandler.SourceError) -> void:
	var main := SourceCodeHandler.get_tree().current_scene
	if (main is MainApplication):
		main.process_error.emit(code)
		
		await NetworkHandler.found_version
		
		main.process_error.emit(code)

func _ready() -> void:
	process_error.connect(handle_error_warning)
	source_path.text = SourceCodeHandler.directory.to_upper()
	export_path.text = ObjectsHandler.export_path.to_upper()
	
	%ObjectCreating.visible = SourceCodeHandler.is_valid
	%SetSource.visible = !%ObjectCreating.visible
	
	%ObjectExporting.visible = ObjectsHandler.export_path != ""
	%SetExport.visible = !%ObjectExporting.visible

func create_new_object_pressed() -> void:
	if (!SourceCodeHandler.is_valid):
		process_error.emit(SourceCodeHandler.SourceError.MISSING_VERSION_FILE)
		return
	create_button.popup_centered()

func handle_error_warning(code := SourceCodeHandler.SourceError.VERSION_MISMATCH, object_name := "", mod_file_cause := "") -> void:
	match code:
		SourceCodeHandler.SourceError.OK:
			print("Selected source code is valid and up to date.")
		SourceCodeHandler.SourceError.VERSION_NOT_FOUND:
			print("Selected source code is valid, but cannot be compared to the latest version, since the latest wasn't found.")
		SourceCodeHandler.SourceError.EMPTY_OBJECTS_FOLDER:
			print("Objects Folder is empty, nothing to export.")
			objects_path_warning.popup_centered()
		SourceCodeHandler.SourceError.VERSION_MISMATCH:
			print("Selected source code goes by an outdated version: %s\n the latest is: %s" % [SourceCodeHandler.source_version, NetworkHandler.server_version])
			source_warning.popup_centered()
		SourceCodeHandler.SourceError.OBJECT_FILE_MISSING:
			var big_name = object_file_missing_error.get_node("PanelContainer/MarginContainer/ScrollContainer/VBoxContainer/Label").text
			
			object_file_missing_error.get_node("PanelContainer/MarginContainer/ScrollContainer/VBoxContainer/Label").text = big_name.replace("{OBJECT_NAME}", object_name.get_basename())
			object_file_missing_error.get_node("PanelContainer/MarginContainer/ScrollContainer/VBoxContainer/Label").text = big_name.replace("{OBJECT_FILE}", mod_file_cause.get_basename())
			object_file_missing_error.popup_centered()
		SourceCodeHandler.SourceError.SCENE_FILE_MISSING:
			var big_name = scene_missing_error.get_node("PanelContainer/MarginContainer/ScrollContainer/VBoxContainer/Label").text
			
			scene_missing_error.get_node("PanelContainer/MarginContainer/ScrollContainer/VBoxContainer/Label").text = big_name.replace("{OBJECT_NAME}", object_name.get_basename())
			scene_missing_error.get_node("PanelContainer/MarginContainer/ScrollContainer/VBoxContainer/Label").text = big_name.replace("{OBJECT_FILE}", mod_file_cause.get_basename())
			scene_missing_error.popup_centered()
		SourceCodeHandler.SourceError.ZIP_NOT_CREATED:
			var big_name = object_zip_error.get_node("PanelContainer/MarginContainer/ScrollContainer/VBoxContainer/Label").text
			
			object_zip_error.get_node("PanelContainer/MarginContainer/ScrollContainer/VBoxContainer/Label").text = big_name.replace("{OBJECT_NAME}", object_name.get_basename())
			object_zip_error.popup_centered()
		SourceCodeHandler.SourceError.ZIP_NOT_EXTRACTED:
			object_import_error.popup_centered()
		_:
			printerr("Selected folder is not the game's source code.")
			source_error.popup_centered()

func on_source_code_selected(dir := "") -> void:
	var error := SourceCodeHandler.is_valid_source_code(dir)
	
	if (error <= SourceCodeHandler.SourceError.VERSION_MISMATCH):
		SourceCodeHandler.directory = dir
		source_path.text = SourceCodeHandler.directory.to_upper()
		
		%ObjectCreating.visible = SourceCodeHandler.is_valid
		%SetSource.visible = !%ObjectCreating.visible
		
		Settings.save_settings()
	
	process_error.emit(error)

func zip_for_importing_selected(path: String) -> void:
	var error := ObjectsHandler.import_object_from_zip(path, SourceCodeHandler.directory)
	
	if (error != SourceCodeHandler.SourceError.OK):
		process_error.emit(error)

func on_export_path_selected(dir: String) -> void:
	ObjectsHandler.export_path = dir
	export_path.text = ObjectsHandler.export_path.to_upper()
	
	Settings.save_settings()
	
	%ObjectExporting.visible = ObjectsHandler.export_path != ""
	%SetExport.visible = !%ObjectExporting.visible

func on_single_export_pressed() -> void:
	# Opens a popup that displays the mod directory names in the mods-unpacked directory
	export_single_btn.clear_directory_list()
	export_single_btn.generate_dir_buttons(SourceCodeHandler.directory.path_join("custom_objects-unpacked"))
	export_single_btn.popup_centered()

func _is_mod_dir_valid() -> bool:
	# Check if mod dir exists
	if not DirAccess.dir_exists_absolute(ObjectsHandler.export_path):
		printerr("Mod folder %s does not exist" % ObjectsHandler.export_path)
		process_error.emit(SourceCodeHandler.SourceError.NO_EXPORT_PATH)
		return false
	
	return true

func export_selected(dir_path: String) -> void:
	if _is_mod_dir_valid():
		var zip_name := dir_path.split('/')[-1] + ".zip"
		var error := ModTool.build_zip(dir_path, zip_name, ModTool.Open.FILE)
		
		if error[0] != SourceCodeHandler.SourceError.OK:
			process_error.emit(error)
	else:
		print("mod not valid")

func export_all_selected() -> void:
	export_all_objects_in_folder(SourceCodeHandler.directory.path_join("custom_objects-unpacked"))
	
func export_all_objects_in_folder(dir_path := "") -> void:
	if (!DirAccess.dir_exists_absolute(dir_path)):
		DirAccess.make_dir_absolute(dir_path)
	
	var is_empty := DirAccess.get_directories_at(dir_path).is_empty()
	
	if (is_empty):
		process_error.emit(SourceCodeHandler.SourceError.EMPTY_OBJECTS_FOLDER)
		return
	
	var dir_paths := ModTool.get_dir_paths_in_dir(dir_path)
	
	for i in dir_paths.size():
		var path = dir_paths[i]
		var zip_name = path.split('/')[-1] + ".zip"
		if _is_mod_dir_valid():
			var error: Array
			if (path == dir_paths.back()):
				error = ModTool.build_zip(dir_paths[i], zip_name, ModTool.Open.FOLDER)
			else:
				error = ModTool.build_zip(dir_paths[i], zip_name)
			
			if error[0] != SourceCodeHandler.SourceError.OK:
				process_error.emit(error)
		else:
			print("mod %s not valid, not exported" % zip_name)

func open_export_folder() -> void:
	if (ObjectsHandler.export_path != ""):
		OS.shell_open(ObjectsHandler.export_path)

func open_source_folder() -> void:
	if (SourceCodeHandler.directory != ""):
		OS.shell_open(SourceCodeHandler.directory)
