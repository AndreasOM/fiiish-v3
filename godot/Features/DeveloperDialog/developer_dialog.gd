class_name DeveloperDialog
extends FiiishDialog


func open( duration: float) -> void:
	var _desktop_only: Array [ Control ] = [
		%"1920x1080TextureButton",
		%"960x540TextureButton",
	]
	
	match OS.get_name():
		"Android", "iOS", "Web":
			for e in _desktop_only:
				var c: Control = e
				if c != null:
					c.visible = false
		_:
			pass
	fade_in( duration )

func _on_enable_kids_mode_texture_button_pressed() -> void:
	if self._dialog_manager.game.is_in_kids_mode():
		self._dialog_manager.game.leave_kids_mode()
	else:
		self._dialog_manager.open_dialog( DialogIds.Id.KIDS_MODE_ENABLE_DIALOG, 0.3 )


func _on_x_1080_texture_button_pressed() -> void:
	get_window().size = Vector2i( 1920, 1080 )


func _on_x_540_texture_button_pressed() -> void:
	get_window().size = Vector2i( 960, 540 )
