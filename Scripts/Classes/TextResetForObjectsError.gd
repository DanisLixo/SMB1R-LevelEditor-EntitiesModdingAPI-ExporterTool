extends Window

@onready var original_text = %Label.text

func _on_close_requested() -> void:
	%Label.text = original_text
