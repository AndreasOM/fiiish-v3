extends Node

signal game_state_changed( state: Game.State )
signal zone_changed( zone: NewZone )
signal zone_finished
signal settings_changed
signal cheats_changed
signal pause_state_changed( state: PauseManager.PauseState, reason: PauseManager.PauseReason )
signal player_pause_toggle_requested

signal zone_edit_enabled
signal zone_edit_disabled
signal zone_test_enabled( filename: String )
signal zone_test_disabled

signal global_message( text: String )
signal achievement_completed( id: String )
signal reward_received( amount: int, icon: Texture, extra: String )
signal queue_toast( toast: Control )

signal log_event( text: String )

signal kids_mode_changed( enabled: bool )

signal player_changed( player: Player )

signal dialog_opening( id: DialogIds.Id )
signal dialog_opened( id: DialogIds.Id )
signal dialog_closing( id: DialogIds.Id )
signal dialog_closed( id: DialogIds.Id )

signal developer_message( msg: DeveloperMessage )

signal action_set_changed( old_name: String, new_name: String )

func broadcast_game_state_changed( state: Game.State ) -> void:
	game_state_changed.emit( state )

func broadcast_zone_changed( zone ) -> void:
	zone_changed.emit( zone )
	
func broadcast_zone_finished() -> void:
	zone_finished.emit()

func broadcast_settings_changed( ) -> void:
	settings_changed.emit()

func broadcast_cheats_changed( ) -> void:
	cheats_changed.emit()

func broadcast_pause_state_changed( state: PauseManager.PauseState, reason: PauseManager.PauseReason ) -> void:
	pause_state_changed.emit( state, reason )

func broadcast_player_pause_toggle_requested() -> void:
	player_pause_toggle_requested.emit()

func broadcast_zone_edit_enabled( ) -> void:
	zone_edit_enabled.emit()

func broadcast_zone_edit_disabled( ) -> void:
	zone_edit_disabled.emit()

func broadcast_zone_test_enabled( filename: String ) -> void:
	zone_test_enabled.emit( filename )

func broadcast_zone_test_disabled( ) -> void:
	zone_test_disabled.emit()

func broadcast_global_message( text: String ) -> void:
	self.global_message.emit( text )

func broadcast_achievement_completed( id: String ) -> void:
	self.achievement_completed.emit( id )

func broadcast_reward_received( amount: int, icon: Texture, extra: String ) -> void:
	self.reward_received.emit( amount, icon, extra )
	
func broadcast_queue_toast( toast: Control ) -> void:
	self.queue_toast.emit( toast )
	
func broadcast_kids_mode_changed( enabled: bool ) -> void:
	self.kids_mode_changed.emit( enabled )

func broadcast_log_event( text: String ) -> void:
	self.log_event.emit( text )

func broadcast_player_changed( player: Player ) -> void:
	self.player_changed.emit( player )

func broadcast_dialog_opening( id: DialogIds.Id ) -> void:
	self.dialog_opening.emit( id )

func broadcast_dialog_opened( id: DialogIds.Id ) -> void:
	self.dialog_opened.emit( id )
	
func broadcast_dialog_closing( id: DialogIds.Id ) -> void:
	self.dialog_closing.emit( id )

func broadcast_dialog_closed( id: DialogIds.Id ) -> void:
	self.dialog_closed.emit( id )
	
func broadcast_developer_message( msg: DeveloperMessage ) -> void:
	self.developer_message.emit( msg )
	
func broadcast_action_set_changed( old_name: String, new_name: String ) -> void:
	self.action_set_changed.emit( old_name, new_name )
