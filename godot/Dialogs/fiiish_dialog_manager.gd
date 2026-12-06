extends DialogManager
class_name FiiishDialogManager

@export var game: Game = null

@export var steam_leaderboard_manager: SteamLeaderboardManager = null

func _init() -> void:
	var dialog_scenes: Dictionary = {
		DialogIds.Id.RESULT_DIALOG: preload("res://Dialogs/result_dialog.tscn"),
#		DialogIds.Id.SETTING_DIALOG: preload("res://Dialogs/setting_dialog.tscn"),
		DialogIds.Id.SKILL_UPGRADE_DIALOG: preload("res://Dialogs/skill_upgrade_dialog.tscn"),
		DialogIds.Id.SKILL_RESET_CONFIRMATION_DIALOG: preload("res://Dialogs/fiiish_confirmation_dialog.tscn"),
		DialogIds.Id.SKILL_NOT_AFFORDABLE_DIALOG: preload("res://Dialogs/fiiish_confirmation_dialog.tscn"),
		DialogIds.Id.SETTING_DIALOG: preload("res://Dialogs/setting_dialog.tscn"),
		DialogIds.Id.DEVELOPER_CONSOLE_DIALOG: preload("res://Dialogs/developer_console_dialog.tscn"),
		DialogIds.Id.MAIN_MENU_DIALOG: preload("res://Dialogs/main_menu_dialog.tscn"),
		DialogIds.Id.CREDITS_DIALOG: preload("res://Dialogs/credits_dialog.tscn"),
		DialogIds.Id.LEADERBOARD_DIALOG: preload("res://Dialogs/leaderboard_dialog.tscn"),
		DialogIds.Id.ZONE_EDITOR_MENU_DIALOG: preload("res://Dialogs/zone_editor_menu_dialog.tscn"),
		DialogIds.Id.MINI_MAP_DIALOG: preload("res://Dialogs/mini_map_dialog.tscn"),
		DialogIds.Id.ZONE_SELECT_DIALOG: preload("res://Dialogs/zone_select_dialog.tscn"),
		DialogIds.Id.ZONE_EDITOR_TOOLS_DIALOG: preload("res://Dialogs/ZoneEditor/zone_editor_tools_dialog.tscn"),
		DialogIds.Id.ZONE_PROPERTY_DIALOG: preload("res://Dialogs/ZoneEditor/zone_property_dialog.tscn"),
		DialogIds.Id.IN_GAME_PAUSE_DIALOG: preload("res://Scenes/in_game_pause_menu.tscn"),
		DialogIds.Id.ACHIEVEMENTS_DIALOG: preload("res://Features/Achievements/Dialogs/achievement_dialog.tscn"),
#		DialogIds.Id.ACHIEVEMENTS_DIALOG: preload("res://Features/Achievements/Dialogs/achievement_dialog_v1.tscn"),
		DialogIds.Id.TOAST_DIALOG: preload("res://Features/Toasts/Dialogs/toast_dialog.tscn"),
		DialogIds.Id.DEVELOPER_DIALOG: preload("res://Features/DeveloperDialog/developer_dialog.tscn"),
		DialogIds.Id.KIDS_MODE_ENABLE_DIALOG: preload("res://Features/KidsMode/kidsmode_enable_dialog.tscn"),
		DialogIds.Id.ABOUT_DEMO_DIALOG: preload("res://Dialogs/fiiish_confirmation_dialog.tscn"),
		DialogIds.Id.DEVELOPER_OVERLAY_DIALOG: preload("res://Dialogs/DeveloperOverlay/developer_overlay_dialog.tscn"),
	}
	for id in dialog_scenes:
		var scene: PackedScene = dialog_scenes[ id ]
		self.register_dialog_scene( id, scene )

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	super._ready()

	Events.zone_edit_enabled.connect( _on_zone_edit_enabled )
	Events.zone_edit_disabled.connect( _on_zone_edit_disabled )

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("Menu_Cancel"):
		self.cancel_dialogs()
	elif event.is_action_pressed("Menu_Confirm"):
		self.confirm_dialogs()

func _setup_dialog( dialog: Dialog ) -> void:
	if dialog.has_method( "set_game" ):
		dialog.set_game( game );
	var id: DialogIds.Id = dialog.id as DialogIds.Id
	var id_name: String = DialogIds.id_to_name( id )
	print( "DIALOG_MANAGER: dialog instantiated %d -> %s" % [ id, id_name ] )

func _dialog_closing( dialog: Dialog ) -> void:
	print( "DIALOG_MANAGER: on_dialog_closing %s" % dialog.name )

func _dialog_closed( dialog: Dialog ) -> void:
	print( "DIALOG_MANAGER: on_dialog_closed %s" % dialog.name )
	dialog.visible = false
	var id: DialogIds.Id = dialog.id as DialogIds.Id
	Events.broadcast_dialog_closed( id )

func _dialog_opening( dialog: Dialog ) -> void:
	print( "DIALOG_MANAGER: on_dialog_opening %s" % dialog.name )
	dialog.visible = true

func _dialog_opened( dialog: Dialog ) -> void:
	print( "DIALOG_MANAGER: on_dialog_opened %s" % dialog.name )
	var id: DialogIds.Id = dialog.id as DialogIds.Id
	Events.broadcast_dialog_opened( id )


func _on_skills_upgrade_button_pressed() -> void:
	print("DIALOG_MANAGER: Skills upgrade button pressed")
	open_dialog( DialogIds.Id.SKILL_UPGRADE_DIALOG, 0.3 )

func is_dialog_closed( id: DialogIds.Id ) -> bool:
	return !self.is_dialog_open( id )

func get_dialog( id: DialogIds.Id ) -> Dialog:
	var dialog = _dialogs.get( id ) as Dialog
	if dialog == null:
		push_warning("DIALOG_MANAGER: Dialog %d not found" % id )
		return null

	return dialog

func _on_game_state_changed(state: Game.State) -> void:
	print("DIALOG_MANAGER: _on_game_state_changed %d -> %s" % [ state, Game.state_to_name( state ) ] )
	match state:
		# Game.State.DYING:
		Game.State.DEAD:
#			close_dialog( DialogIds.Id.SKILL_UPGRADE_DIALOG, 0.3 )
#			open_dialog( DialogIds.Id.RESULT_DIALOG, 0.3 )
			pass
		Game.State.RESULT:
			close_dialog( DialogIds.Id.SKILL_UPGRADE_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.ACHIEVEMENTS_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.LEADERBOARD_DIALOG, 0.3 )
			open_dialog( DialogIds.Id.RESULT_DIALOG, 0.3 )
		Game.State.PREPARING_FOR_START:
			close_dialog( DialogIds.Id.SKILL_UPGRADE_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.ACHIEVEMENTS_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.LEADERBOARD_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.RESULT_DIALOG, 0.3 )
		Game.State.WAITING_FOR_START:
			close_dialog( DialogIds.Id.SKILL_UPGRADE_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.ACHIEVEMENTS_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.LEADERBOARD_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.RESULT_DIALOG, 0.3 )
		Game.State.SWIMMING:
			close_dialog( DialogIds.Id.SKILL_UPGRADE_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.ACHIEVEMENTS_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.LEADERBOARD_DIALOG, 0.3 )
			close_dialog( DialogIds.Id.RESULT_DIALOG, 0.3 )
		_:
			pass

func _on_zone_edit_enabled() -> void:
	# %InGamePauseMenu.visible = false
	self.close_dialog( DialogIds.Id.IN_GAME_PAUSE_DIALOG, 0.3 )

	var dialog = self.open_dialog( DialogIds.Id.ZONE_EDITOR_TOOLS_DIALOG, 0.3 )
	var tools_dialog = dialog as ZoneEditorToolsDialog
	if tools_dialog != null:
		var tid = tools_dialog.last_selected_tool_id
		self._on_zone_editor_tool_selected( tid )
		tools_dialog.tool_selected.connect( _on_zone_editor_tool_selected )
		tools_dialog.undo_pressed.connect( _on_zoned_editor_undo_pressed )
		tools_dialog.redo_pressed.connect( _on_zoned_editor_redo_pressed )
		tools_dialog.spawn_entity_changed.connect( _on_zone_editor_spawn_entity_changed )
		self.game.zone_editor_manager.command_history_size_changed.connect( _on_zone_editor_manager_command_history_size_changed )

	self.open_dialog( DialogIds.Id.ZONE_EDITOR_MENU_DIALOG, 0.3 )

	var zone_property_dialog = self.open_dialog( DialogIds.Id.ZONE_PROPERTY_DIALOG, 0.3 ) as ZonePropertyDialog
	if zone_property_dialog != null:
		zone_property_dialog.set_stop_testing_enabled( false )
		zone_property_dialog.zone_editing_enabled = true
		
		zone_property_dialog.zone_name_submitted.connect( self.game.zone_editor_manager.on_zone_name_submitted )
		self.game.zone_editor_manager.zone_name_changed.connect( zone_property_dialog.on_zone_name_changed )
		zone_property_dialog.on_zone_name_changed( self.game.zone_editor_manager.get_zone_name() )
		
		zone_property_dialog.difficulty_changed.connect( self.game.zone_editor_manager.on_zone_difficulty_changed )
		self.game.zone_editor_manager.zone_difficulty_changed.connect( zone_property_dialog.on_zone_difficulty_changed )
		zone_property_dialog.on_zone_difficulty_changed( self.game.zone_editor_manager.get_zone_difficulty() )
	
		zone_property_dialog.zone_width_changed.connect( self.game.zone_editor_manager.on_zone_width_changed )
		self.game.zone_editor_manager.zone_width_changed.connect( zone_property_dialog.on_zone_width_changed )
		zone_property_dialog.on_zone_width_changed( self.game.zone_editor_manager.get_zone_width() )

func _on_zone_edit_disabled() -> void:
	# %InGamePauseMenu.visible = true
	self.open_dialog( DialogIds.Id.IN_GAME_PAUSE_DIALOG, 0.3 )

	self.close_dialog( DialogIds.Id.ZONE_EDITOR_MENU_DIALOG, 0.3 )
	self.close_dialog( DialogIds.Id.ZONE_EDITOR_TOOLS_DIALOG, 0.3 )
	
	if !self.game.get_game_manager().has_test_zone():
		self.close_dialog( DialogIds.Id.ZONE_PROPERTY_DIALOG, 0.3 )
	else:
		var dialog = _dialogs.get( DialogIds.Id.ZONE_PROPERTY_DIALOG ) as Dialog
		var zone_property_dialog = dialog as ZonePropertyDialog
		if zone_property_dialog != null:
			zone_property_dialog.set_stop_testing_enabled( true )
			zone_property_dialog.zone_editing_enabled = false

func _on_zone_editor_tool_selected( tool_id: ZoneEditorToolIds.Id ) -> void:
	self.game._on_zone_editor_tool_selected( tool_id )

func _on_zoned_editor_undo_pressed() -> void:
	self.game._on_zone_editor_undo_pressed()

func _on_zoned_editor_redo_pressed() -> void:
	self.game._on_zone_editor_redo_pressed()

func _on_zone_editor_manager_command_history_size_changed( history_size: int, future_size: int ) -> void:
	var tools_dialog = _dialogs.get( DialogIds.Id.ZONE_EDITOR_TOOLS_DIALOG ) as ZoneEditorToolsDialog
	if tools_dialog != null:
		tools_dialog.on_command_history_size_changed( history_size, future_size )

func _on_zone_editor_spawn_entity_changed( id: EntityId.Id ) -> void:
	self.game._on_zone_editor_spawn_entity_changed( id )
