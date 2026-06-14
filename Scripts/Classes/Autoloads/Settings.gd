extends Node

var file := {
	"main":
	{
		"source_code_path": "",
		"export_path": ""
	}
}

func _enter_tree() -> void:
	load_settings()

func save_settings() -> void:
	var cfg_file = ConfigFile.new()
	cfg_file.set_value("main", "source_code_path", SourceCodeHandler.directory)
	cfg_file.set_value("main", "export_path", ObjectsHandler.export_path)
	cfg_file.save("user://settings.cfg")

func load_settings() -> void:
	if FileAccess.file_exists("user://settings.cfg") == false:
		save_settings()
	var cfg_file = ConfigFile.new()
	cfg_file.load("user://settings.cfg")
	
	SourceCodeHandler.directory = cfg_file.get_value("main", "source_code_path")
	ObjectsHandler.export_path = cfg_file.get_value("main", "export_path")
