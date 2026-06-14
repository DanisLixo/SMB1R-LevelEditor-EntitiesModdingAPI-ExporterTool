class_name ObjectExporter extends Window

signal dir_selected(dir_path)

@onready var directory_list: VBoxContainer = $"%DirectoryList"

func generate_dir_buttons(dir_path: String) -> void:
	if (!DirAccess.dir_exists_absolute(dir_path)):
		DirAccess.make_dir_absolute(dir_path)
	
	var dir_paths := ModTool.get_dir_paths_in_dir(dir_path)
	
	for path in dir_paths:
		var dir_name: String = path.split('/')[-1]

		var dir_btn := Button.new()
		dir_btn.text = dir_name
		
		%NoObjectsFound.hide()
		
		directory_list.add_child(dir_btn)
		dir_btn.pressed.connect(_on_dir_btn_dir_selected.bind(path))

func clear_directory_list() -> void:
	%NoObjectsFound.show()
	
	for child in directory_list.get_children():
		if (child is not Button):
			continue
		directory_list.remove_child(child)
		child.queue_free()

func _on_dir_btn_dir_selected(path: String) -> void:
	dir_selected.emit(path)
	hide()
