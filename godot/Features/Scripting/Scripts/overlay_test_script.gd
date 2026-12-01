class_name OverlayTestScript
extends Node

func run( script_manager: ScriptManager ) -> bool:
	# Manual test: a person looks at each overlay and steps on with N, so give them the longest timeout.
	script_manager.set_wait_timeout( ScriptManager.MAX_WAIT_TIMEOUT_SECONDS )
	while true:
		await script_manager.enable_overlay( "overlay-00-title_with_markers.png", "FullRect" )
		await script_manager.wait_for_key_press_and_release( KEY_N )
		script_manager.clear_overlays()

		await script_manager.enable_overlay( "overlay-01-explore.png", "NW" )
		await script_manager.enable_overlay( "overlay-01-explore.png", "NE" )
		await script_manager.enable_overlay( "overlay-01-explore.png", "SE" )
		await script_manager.enable_overlay( "overlay-01-explore.png", "SW" )
		await script_manager.wait_for_key_press_and_release( KEY_N )
		script_manager.clear_overlays()

	return true
