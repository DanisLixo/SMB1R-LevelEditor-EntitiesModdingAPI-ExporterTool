class_name ObjectCreator extends Window

func _ready() -> void:
	for i in $PanelContainer/MarginContainer/Settings/VBox.get_children():
		if (i is ModToolInterfaceInput):
			i.show_error_if_not(false)
			i.is_valid = true
			if (!i is ModToolInterfaceInputOptions):
				i.key = i.input_text

func add_object() -> void:
	var object_name: String = %Name.key
	for i in "<>:?!/ ":
		object_name = object_name.replace(i, "")
	object_name.to_pascal_case()
	
	var object_path := SourceCodeHandler.directory.path_join("custom_objects-unpacked/" + object_name)
	
	%Warning.visible = DirAccess.dir_exists_absolute(object_path)
	if (DirAccess.dir_exists_absolute(object_path)):
		print("Object with that name already exists.")
		return
	
	var error := DirAccess.make_dir_recursive_absolute(object_path)
	if (error != Error.OK):
		printerr("Something went wrong while creating the objects folder for the current source code.")
		return
		
	var template_paths := ModTool.get_flat_view_dict(ObjectsHandler.TEMPLATE_FOLDER_PATH, "", [], false, true)
	# Copy current selected template dir files and folders to res://mods-unpacked
	for path in template_paths:
		var template_local_path := path.trim_prefix(ObjectsHandler.TEMPLATE_FOLDER_PATH) as String
		if FileAccess.file_exists(path):
			ModTool.file_copy(path, object_path.path_join(template_local_path))
		else:
			DirAccess.make_dir_recursive_absolute(object_path.path_join(template_local_path))
	var JSON_PATH := object_path.path_join("ObjectInfo.json")
	var object_info_json := ObjectsHandler.JSON_TEMPLATE.duplicate_deep()
	
	object_info_json["properties"]["name"] = %Name.key
	object_info_json["properties"]["description"] = %Description.key
	object_info_json["properties"]["type"] = %Type.key
	object_info_json["group"] = %Group.key
	
	var file = FileAccess.open(JSON_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(object_info_json, "\t", false))
	file.close()
	
	if (%ObjectFolder.button_pressed):
		OS.shell_open(object_path)
	
	hide()

func name_changed(new_value: Variant, input_node: ModToolInterfaceInput) -> void:
	if (new_value is int):
		match(new_value):
			0:
				input_node.key = "Entity"
			1:
				input_node.key = "Tile"
			2:
				input_node.key = "Terrain"
		return
	
	input_node.key = new_value
	input_node.is_valid = true
