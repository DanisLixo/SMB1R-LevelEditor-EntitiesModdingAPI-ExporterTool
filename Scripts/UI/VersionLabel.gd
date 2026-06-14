extends Label

var current_text := "Looking for current game version."
var source_text := ""

var found := false

var paused := false
signal unpaused

func _ready() -> void:
	owner.process_error.connect(handle_error_messages)
	NetworkHandler.found_version.connect(handle_found_version_text)

func _process(_delta: float) -> void:
	if (!found):
		handle_loading_text_animation()
	if (!NetworkHandler.found_server_version()):
		NetworkHandler.get_server_version()
		await NetworkHandler.found_version

var animation_started := false
func handle_loading_text_animation() -> void:
	if (animation_started): return
	
	var anim_text := current_text
	
	animation_started = true
	for i in 3:
		if (found): break
		
		if (paused): 
			await unpaused
			
			text = current_text + source_text
			animation_started = false
			return
		
		if (i == 2):
			anim_text = current_text
		else:
			anim_text += "."
		
		text = anim_text + source_text
		await get_tree().create_timer(0.5).timeout
	animation_started = false

func handle_found_version_text() -> void:
	found = true
	
	var found_version := NetworkHandler.found_server_version()
	
	if (found_version):
		current_text = "Found it! Current game version is: %s" % NetworkHandler.server_version
	else:
		current_text = "Oops... Something went wrong. Current game version not found..."
		
	text = current_text + source_text

func handle_error_messages(code: SourceCodeHandler.SourceError) -> void:
	match code:
		SourceCodeHandler.SourceError.OK:
			source_text = "\nThe selected source code version is: %s" % [SourceCodeHandler.source_version]
		SourceCodeHandler.SourceError.VERSION_NOT_FOUND:
			source_text = "\nThe selected source code version is: %s" % [SourceCodeHandler.source_version]
		SourceCodeHandler.SourceError.VERSION_MISMATCH:
			source_text = "\nThe selected source code version is: %s" % [SourceCodeHandler.source_version]
		_:
			source_text = "\nThe selected source code is not valid."
			pause()
		
	text = current_text + source_text

func pause(timer := 1.0) -> void:
	paused = true
	
	await get_tree().create_timer(timer).timeout
	
	paused = false
	unpaused.emit()
