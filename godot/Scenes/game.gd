extends Node
class_name Game

signal new_local_highscore( leaderboard_type: LeaderboardTypes.Type, value: float )

@export var achievement_config_manager: AchievementConfigManager = null
@export var achievement_counter_manager: AchievementCounterManager = null
@export var achievement_manager: AchievementManager = null
@export var fiiish_pause_manager: FiiishPauseManager = null

@onready var game_scaler: GameScaler = %GameScaler
@onready var zone_editor_manager: ZoneEditorManager = %ZoneEditorManager
@onready var entity_config_manager: EntityConfigManager = %EntityConfigManager
@onready var zone_manager: ZoneManager = %ZoneManager
@onready var fish_manager: FishManager = %FishManager
@onready var game_manager: GameManager = %GameManager

enum State {
	INITIAL,
	PREPARING_FOR_START,
	WAITING_FOR_START,
	SWIMMING,
	RESULT,
	DEAD,
	DEAD_AUTORESPAWN, # :HACK:
	GAME_OVER,
	ABORT_SWIM,
}

static func state_to_name( state: Game.State) -> String:
	match state:
		Game.State.INITIAL:
			return "INITIAL"
		Game.State.PREPARING_FOR_START:
			return "PREPARING_FOR_START"
		Game.State.WAITING_FOR_START:
			return "WAITING_FOR_START"
		Game.State.SWIMMING:
			return "SWIMMING"
		Game.State.DEAD:
			return "DEAD"
		Game.State.DEAD_AUTORESPAWN:
			return "DEAD_AUTORESPAWN"
		Game.State.RESULT:
			return "RESULT"
		Game.State.GAME_OVER:
			return "GAME_OVER"
		Game.State.ABORT_SWIM:
			return "ABORT_SWIM"
		_:
			return "[UNKNOWN]"

signal state_changed( state: Game.State )

@export var musicManager: MusicManager = null
@export var soundManager: SoundManager = null

var _player: Player = Player.new()

# Why the current run does not count for the leaderboards. Empty for an honest run.
var _run_taints: Array[ RunTaintIds.Id ] = []
var _result_player: Player = null
var _settings: Settings = Settings.new()

var _skill_config_manager: SkillConfigManager = SkillConfigManager.new()

var _state: Game.State = Game.State.INITIAL


var _mode: GameModes.Mode = GameModes.Mode.CLASSIC

var _is_in_zone_editor: bool = false

var _was_zone_editor_requested: bool = false

const KIDS_MODE_SUFFIX: String = "_kids_mode"

var _active_action_set: String = ""

const QUICK_RESUME_LOCK_SECONDS: float = 3.0

enum QuickResumeLock {
	UNLOCKED,
	TIMED,
	WAITING_FOR_RELEASE,
}

signal quick_resume_unlocked

var _quick_resume_lock: Game.QuickResumeLock = Game.QuickResumeLock.UNLOCKED
var _quick_resume_lock_seconds_left: float = 0.0

func _ready() -> void:
	print("Game - _ready()")

	self._settings = Settings.load()
	musicManager.fade_out( 0.0 )
	if self._settings.is_music_enabled():
		musicManager.fade_in( 0.3 )
	if self._settings.is_sound_enabled():
		soundManager.enable()
	else:
		soundManager.disable( 0.0 )
	
	var suffix = "" if !self._settings.is_kids_mode_enabled() else KIDS_MODE_SUFFIX
	self._player = Player.load_with_suffix( suffix )
	self._player.update_day_streak()
	self._sync_achievements_to_steam()
	Events.broadcast_player_changed( self._player )
			
	Events.cheats_changed.connect( _on_cheats_changed )
	Events.zone_changed.connect( _on_zone_changed )
	self._on_cheats_changed()
	self.fish_manager.last_fish_killed.connect( _on_last_fish_killed )
	self.fish_manager.all_fish_dead.connect( _on_all_fish_dead )
	self.fish_manager.all_fish_waiting_for_start.connect( _on_all_fish_waiting_for_start )
	Events.action_set_changed.connect( _on_action_set_changed )

func _on_cheats_changed() -> void:
	var invicible = self._player.is_cheat_enabled(	CheatIds.Id.INVINCIBLE )
	%GameManager.set_invincible( invicible )
	if invicible:
		self._taint_run( RunTaintIds.Id.CHEAT )

func _on_zone_changed( zone: NewZone ) -> void:
	var zone_config_manager = self.game_manager.get_zone_config_manager()
	if zone_config_manager.is_user_zone( zone ):
		self._taint_run( RunTaintIds.Id.USER_ZONE )

# Marks the current run as not counting for the leaderboards. Stays until the next run starts.
func _taint_run( id: RunTaintIds.Id ) -> void:
	if self._run_taints.has( id ):
		return
	self._run_taints.push_back( id )
	var taint_name = RunTaintIds.get_name_for_id( id )
	print( "Game: run tainted: %s" % [ taint_name ] )

# Forgets the taints of the last run and adds the ones that already hold when a run starts.
func _reset_run_taints() -> void:
	self._run_taints.clear()
	if self._player.is_cheat_enabled( CheatIds.Id.INVINCIBLE ):
		self._taint_run( RunTaintIds.Id.CHEAT )

func is_run_tainted() -> bool:
	return !self._run_taints.is_empty()

func get_run_taints() -> Array[ RunTaintIds.Id ]:
	return self._run_taints

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process( delta: float ) -> void:
#	print_rich("[color=yellow]game - _process ->[/color]")
	self._update_quick_resume_lock( delta )
	match self._state:
		Game.State.INITIAL:
			self._goto_state_waiting_for_start()
		Game.State.RESULT:
			self._goto_state_dead()
		_:
			pass
#	print_rich("[color=yellow]<- game - _process[/color]")

func is_in_zone_editor() -> bool:
	return self._is_in_zone_editor
	
func goto_zone_editor() -> void:
	match self._state:
		Game.State.SWIMMING:
			self._was_zone_editor_requested = true
			self.fish_manager.kill_all_fishes()
			return
		_:
			self.open_zone_editor()
	
func open_zone_editor() -> void:
	if self._is_in_zone_editor:
		push_warning( "Tried to open zone editor from zone editor")
		return
	# NEW PAUSE SYSTEM: Ensure game is unpaused
	if fiiish_pause_manager != null:
		fiiish_pause_manager.get_pause_manager().request_player_resume()
	self._is_in_zone_editor = true
	%DialogManager.open_dialog( DialogIds.Id.MINI_MAP_DIALOG, 1.0 )
	Events.broadcast_zone_edit_enabled()

func close_zone_editor() -> void:
	if !self._is_in_zone_editor:
		push_warning( "Tried to close zone editor without zone editor")
		return
	self._is_in_zone_editor = false
	%DialogManager.close_dialog( DialogIds.Id.MINI_MAP_DIALOG, 1.0 )
	%DialogManager.close_dialog( DialogIds.Id.SETTING_DIALOG, 0.3 )
	Events.broadcast_zone_edit_disabled()
	self.abort_swim()
#	self._goto_state_dead()
#	self._goto_state_dead_autorespawn()
#	self.fish_manager.kill_all_fishes()
	
func get_sound_manager() -> SoundManager:
	return self.soundManager

func get_fiiish_pause_manager() -> FiiishPauseManager:
	return self.fiiish_pause_manager

func get_player() -> Player:
	return _player

# Returns the player that holds the result of the last run.
func get_result_player() -> Player:
	if self._result_player != null:
		return self._result_player
	return self._player
	
func get_settings() -> Settings:
	return self._settings

func get_skill_config_manager() -> SkillConfigManager:
	return _skill_config_manager

func get_world_2d() -> World2D:
	return self.game_scaler.get_world_2d()

func _on_debug_ui_zoom_changed( value: float ) -> void:
	%GameNode2D.scale.x = value
	%GameNode2D.scale.y = value

func _on_debug_ui_goto_next_zone() -> void:
	self._taint_run( RunTaintIds.Id.ZONE_SKIP )
	%GameManager.goto_next_zone()


func get_game_manager() -> GameManager:
	return %GameManager

func get_state() -> Game.State:
	return self._state

func _set_state( state: Game.State ) -> void:
	print("Game: _set_state: %s -> %s" % [state_to_name( self._state ), state_to_name( state )])
	if self._state == state:
		return
	self._state = state
	self.state_changed.emit( state )
	Events.broadcast_game_state_changed( state )
	
func _goto_state_initial() -> void:
	self._set_state( Game.State.INITIAL )

func _goto_state_swimming() -> void:
	self._reset_run_taints()
	self._result_player = null
	self._set_state( Game.State.SWIMMING )
	self.fish_manager.start_swimming()
	var pc = self._player.increase_play_count()
	var acm = self.achievement_counter_manager
	acm.set_counter( AchievementCounterIds.Id.PLAY_COUNT, pc )

func _goto_state_dead() -> void:
	soundManager.trigger_effect( SoundEffects.Id.FISH_DEATH )
	# soundManager.trigger_effect( SoundEffects.Id.BUBBLE_BLAST_LOOP )
	%GameManager.kill_pickups()
	%ScreenShakeNode2D.trigger()
#	if !%GameManager.has_test_zone():
#		_credit_last_swim()
#			else:
#				self.open_zone_editor()
	
	self._set_state( Game.State.DEAD )

func _goto_state_dead_autorespawn() -> void:
	self._set_state( Game.State.DEAD_AUTORESPAWN )
	
func _goto_state_preparing_for_start() -> void:
	soundManager.fade_out_effect( SoundEffects.Id.FISH_DEATH, 0.3 )
	# soundManager.fade_out_effect( SoundEffects.Id.BUBBLE_BLAST_LOOP, 0.3 )
	%GameManager.cleanup()
	%GameManager.prepare_respawn()
	self.fish_manager.respawn_fishes()
	self._set_state( Game.State.PREPARING_FOR_START )

func _goto_state_waiting_for_start() -> void:
	self.apply_skills()
	self._set_state( Game.State.WAITING_FOR_START )
	
func apply_skills() -> void:
	var ses = SkillEffectSet.new()
	ses.apply_skills( _player, _skill_config_manager )
	self.fish_manager.set_skill_effect_set( ses )
	
func _goto_state_result() -> void:
	if !%GameManager.has_test_zone():
		_credit_last_swim()
	self._set_state( Game.State.RESULT )
	
func _goto_state_game_over() -> void:
	self._set_state( Game.State.GAME_OVER )

func _goto_state_abort_swim() -> void:
	%GameManager.pause()
	self._set_state( Game.State.ABORT_SWIM )

func _on_last_fish_killed() -> void:
	if self._state != Game.State.SWIMMING:
		return

	self._lock_quick_resume()

	%GameManager.pause()

	if !%GameManager.has_test_zone():
		self._goto_state_result()
	else:
		self._goto_state_dead()

func _on_all_fish_dead() -> void:
	%GameManager.pause()
	
	if self._was_zone_editor_requested:
		self._was_zone_editor_requested = false
		# self._goto_state_game_over()
		self._goto_state_preparing_for_start()
		self.open_zone_editor()
		return
	
	if !%GameManager.has_test_zone():
		match self._state:
			Game.State.DEAD_AUTORESPAWN:
				self._goto_state_preparing_for_start()
			Game.State.ABORT_SWIM:
				self._goto_state_preparing_for_start()
			_:
				self._goto_state_game_over()
	else:
		self._goto_state_preparing_for_start()
		
func _on_all_fish_waiting_for_start() -> void:
	self._goto_state_waiting_for_start()
	
func _credit_last_swim() -> void:
	var coins = %GameManager.take_coins()
	var distance = %GameManager.take_current_distance_in_meters()

	self.sync_achievements_with_player( _player )

	if self.is_run_tainted():
		var taint_names = self._run_taints.map( RunTaintIds.get_name_for_id )
		var taint_list = ", ".join( taint_names )
		print( "Game: run is tainted (%s), not credited to the player" % [ taint_list ] )
		self._player.save()
		var player_copy: Player = self._player.create_copy()
		self._credit_swim_to_player( player_copy, coins, distance )
		self._result_player = player_copy
		return

	var first_ranks = self._credit_swim_to_player( self._player, coins, distance )
	self._result_player = self._player
	_player.save();
	
	# update scores to steam
	if first_ranks.has( LeaderboardTypes.Type.LOCAL_COINS ):
		self.new_local_highscore.emit( LeaderboardTypes.Type.LOCAL_COINS, coins )

	if first_ranks.has( LeaderboardTypes.Type.LOCAL_DISTANCE ):
		self.new_local_highscore.emit( LeaderboardTypes.Type.LOCAL_DISTANCE, distance )
		
# Gives the coins and the distance of a swim to the player and enters them into the local leaderboards.
# Returns the local leaderboards the swim took the first rank of.
func _credit_swim_to_player( player: Player, coins: int, distance: int ) -> Array[ LeaderboardTypes.Type ]:
	player.give_coins( coins )
	player.apply_distance( distance )
	return player.update_leaderboards( coins, distance )

func mark_achievement_completed( id: String ) -> void:
	self.achievement_manager.mark_achievement_completed( id )

func collect_all_achievements() -> void:
	var player = self.get_player()
	for ca in player.completed_achievements():
		self.collect_achievement( ca )
		
func _sync_achievements_to_steam() -> void:
	if self.achievement_config_manager == null:
		return
	if !SteamWrapper.isSteamRunning():
		return

	var achievements = self.achievement_config_manager.get_keys()
	var player_achievements = self._player.collected_achievements()

	if achievements.size() > 0:
		var synced = 0
		var to_complete_in_player: Array[ String ] = []
		for a in achievements:
			var ac = self.achievement_config_manager.get_config( a )
			if ac == null:
				continue
			var player_state = player_achievements.has( ac.id )
			var ss = SteamWrapper.getAchievement( ac.id )
			var steam_known = ss.get("ret", false)
			if !steam_known:
				var msg = "[color=yellow]STEAM: Achievement not known >%s< - Player: %d" % [ ac.id, int(player_state) ]
				print_rich( msg )
				continue

			var steam_state = ss.get("achieved", false)

			# var msg = "[color=green]STEAM: Achievement >%s<: %d == %d" % [ ac.id, int(steam_state), int(player_state) ]
			# print_rich( msg )

			if player_state && !steam_state:
				# player has achievement locally so send to steam
				if !SteamWrapper.setAchievement( ac.id ):
					var msg = "[color=yellow]STEAM: Failed setting Achievement >%s<" % [ ac.id ]
					print_rich( msg )
				else:
					var msg = "[color=green]STEAM: Set Achievement >%s<" % [ ac.id ]
					print_rich( msg )

				synced += 1
			elif !player_state && steam_state:
				# steam has achievement so mark completed locally
				to_complete_in_player.push_back( ac.id )
				var msg = "[color=green]STEAM: Completing local Achievement >%s<, since it is completed on Steam" % [ ac.id ]
				print_rich( msg )

		if synced > 0:
			if !SteamWrapper.storeStats():
				print_rich("[color=yellow]STEAM: Failed storing stats to steam - %d" % [ synced ])
		
		if !to_complete_in_player.is_empty():
			self._player.add_completed_achievements( to_complete_in_player )

func _unlock_achievement_on_steam( ac: AchievementConfig ) -> void:
	if SteamWrapper.isSteamRunning():
		if !SteamWrapper.setAchievement( ac.id ):
			print_rich("[color=yellow]STEAM: Failed setting achievement - %s" % [ ac.id ])
		if !SteamWrapper.storeStats():
			print_rich("[color=yellow]STEAM: Failed storing stats - %s" % [ ac.id ])

func collect_achievement( id: String ) -> bool:
	var player = self.get_player()
	if !player.collect_achievement( id ):
		return false
	self.achievement_manager.mark_achievement_collected( id )
	
	var ac = self.achievement_config_manager.get_config( id )
	if ac != null:
		self._unlock_achievement_on_steam( ac )
		
		if ac.reward_coins > 0:
			player.give_coins( ac.reward_coins )
			# Events.broadcast_global_message( "Got %d coins" % ac.reward_coins )
			var icon = load("res://Textures/UI/mini_icon_coin.png")
			Events.broadcast_reward_received( ac.reward_coins, icon, "")
			var total_coins = player.total_coins()
			self.achievement_counter_manager.set_counter( AchievementCounterIds.Id.TOTAL_COINS, total_coins )
			var max_coins = player.max_coins()
			self.achievement_counter_manager.set_counter( AchievementCounterIds.Id.MAX_COINS, max_coins )
		if ac.reward_skill_points > 0:
			player.give_skill_points( ac.reward_skill_points, "Achievement Reward %s" % id )
			# Events.broadcast_global_message( "Got %d skill points" % ac.reward_skill_points )
			var icon = load("res://Textures/UI/mini_icon_skill.png")
			Events.broadcast_reward_received( ac.reward_skill_points, icon, "")
		for e in ac.reward_extra:
			Events.broadcast_reward_received( 0, null, e)
			
	player.save()
	return true


func sync_achievements_with_player( player: Player ) -> bool:
	var completed_achievements = self.achievement_manager.get_completed_achievments()
	if completed_achievements.is_empty():
		return false
	
	player.add_completed_achievements( completed_achievements )
	return true

func save_player() -> void:
	_player.save()
	
func enable_music() -> void:
	musicManager.fade_in( 0.3 )
	self._settings.enable_music()
	self._settings.save()
	
func disable_music() -> void:
	musicManager.fade_out( 0.3 )
	self._settings.disable_music()
	self._settings.save()

func enable_sound() -> void:
	soundManager.enable()
	self._settings.enable_sound()
	self._settings.save()
	
func disable_sound() -> void:
	soundManager.disable( 0.3 )
	self._settings.disable_sound()
	self._settings.save()

func is_main_menu_enabled() -> bool:
	return _player.is_main_menu_enabled()
	
func enable_main_menu() -> void:
	_player.enable_main_menu()
	_player.save()
	
func disable_main_menu() -> void:
	_player.disable_main_menu()
	_player.save()


# NEW PAUSE SYSTEM: Use fiiish_pause_manager instead
func is_paused() -> bool:
	if fiiish_pause_manager != null:
		return fiiish_pause_manager.is_paused()
	return get_tree().is_paused()  # Fallback

func _on_game_manager_sound_triggered( soundEffect: SoundEffects.Id ) -> void:
	soundManager.trigger_effect( soundEffect )

func _on_action_set_changed( _old_name: String, new_name: String ) -> void:
	self._active_action_set = new_name
	
func next_game_mode() -> GameModes.Mode:
	self._mode = GameModes.next( self._mode )
	
	return _mode

# Returns true while the quick resume is locked after the death of the last fish.
func is_quick_resume_locked() -> bool:
	match self._quick_resume_lock:
		Game.QuickResumeLock.UNLOCKED:
			return false
		Game.QuickResumeLock.TIMED:
			return true
		Game.QuickResumeLock.WAITING_FOR_RELEASE:
			return true
	return true

# Locks the quick resume for QUICK_RESUME_LOCK_SECONDS.
func _lock_quick_resume() -> void:
	self._quick_resume_lock_seconds_left = Game.QUICK_RESUME_LOCK_SECONDS
	self._quick_resume_lock = Game.QuickResumeLock.TIMED

# Counts the quick resume lock down. Unlocks once the time is over and the quick resume input is released.
func _update_quick_resume_lock( delta: float ) -> void:
	match self._quick_resume_lock:
		Game.QuickResumeLock.UNLOCKED:
			return
		Game.QuickResumeLock.TIMED:
			self._quick_resume_lock_seconds_left -= delta
			if self._quick_resume_lock_seconds_left > 0.0:
				return
			self._quick_resume_lock = Game.QuickResumeLock.WAITING_FOR_RELEASE
		Game.QuickResumeLock.WAITING_FOR_RELEASE:
			pass
	if Input.is_action_pressed("Menu_GotoSwim"):
		return
	self._quick_resume_lock = Game.QuickResumeLock.UNLOCKED
	self.quick_resume_unlocked.emit()

# Brings the player back to the game from dialogs and pause. Returns true when the player is back in the game.
func _quick_resume() -> bool:
	var is_locked: bool = self.is_quick_resume_locked()
	if is_locked:
		return false
	var dialogs_closed: bool = %DialogManager.auto_close_dialogs( 0.3 )
	if !dialogs_closed:
		return false
	if self.fiiish_pause_manager != null:
		var pause_manager: PauseManager = self.fiiish_pause_manager.get_pause_manager()
		pause_manager.request_player_resume()
	return true

# Returns true when the event is the quick resume input.
func _is_quick_resume_input( event: InputEvent ) -> bool:
	match self._active_action_set:
		"MenuControls":
			pass
		_:
			return false
	return event.is_action_pressed( "Menu_GotoSwim" )

# Handles the input while waiting for the start. Returns true when the event was handled.
func _unhandled_input_waiting_for_start( event: InputEvent ) -> bool:
	var is_quick_resume_input: bool = self._is_quick_resume_input( event )
	if is_quick_resume_input:
		self._quick_resume()
		return true
	if !event.is_action_pressed( "Swim_Dive" ):
		return false
	match self._active_action_set:
		"MenuControls":
			return true
		_:
			pass
	self._goto_state_swimming()
	return true

# Handles the input while swimming. Returns true when the event was handled.
func _unhandled_input_swimming( event: InputEvent ) -> bool:
	var is_quick_resume_input: bool = self._is_quick_resume_input( event )
	if is_quick_resume_input:
		self._quick_resume()
		return true
	if !event.is_action_pressed( "Dev_Swim_JumpToNextZone" ):
		return false
	var is_developer: bool = Platform.is_developer()
	if !is_developer:
		return false
	self._taint_run( RunTaintIds.Id.ZONE_SKIP )
	self.game_manager.jump_to_next_zone()
	return false

# Handles the input on the game over screen. Returns true when the event was handled.
func _unhandled_input_game_over( event: InputEvent ) -> bool:
	var is_quick_resume_input: bool = self._is_quick_resume_input( event )
	if !is_quick_resume_input:
		return false
	var is_resumed: bool = self._quick_resume()
	if is_resumed:
		self._goto_state_preparing_for_start()
	return true

# Handles the input in the initial state. Returns true when the event was handled.
func _unhandled_input_initial( event: InputEvent ) -> bool:
	return self._is_quick_resume_input( event )

# Handles the input while preparing for the start. Returns true when the event was handled.
func _unhandled_input_preparing_for_start( event: InputEvent ) -> bool:
	return self._is_quick_resume_input( event )

# Handles the input on the result screen. Returns true when the event was handled.
func _unhandled_input_result( event: InputEvent ) -> bool:
	return self._is_quick_resume_input( event )

# Handles the input while dead. Returns true when the event was handled.
func _unhandled_input_dead( event: InputEvent ) -> bool:
	return self._is_quick_resume_input( event )

# Handles the input while dead with automatic respawn. Returns true when the event was handled.
func _unhandled_input_dead_autorespawn( event: InputEvent ) -> bool:
	return self._is_quick_resume_input( event )

# Handles the input while the swim is aborted. Returns true when the event was handled.
func _unhandled_input_abort_swim( event: InputEvent ) -> bool:
	return self._is_quick_resume_input( event )

func _unhandled_input(event: InputEvent) -> void:
	if !self._is_in_zone_editor:
		var is_handled: bool = false
		match self._state:
			Game.State.INITIAL:
				is_handled = self._unhandled_input_initial( event )
			Game.State.PREPARING_FOR_START:
				is_handled = self._unhandled_input_preparing_for_start( event )
			Game.State.WAITING_FOR_START:
				is_handled = self._unhandled_input_waiting_for_start( event )
			Game.State.SWIMMING:
				is_handled = self._unhandled_input_swimming( event )
			Game.State.RESULT:
				is_handled = self._unhandled_input_result( event )
			Game.State.DEAD:
				is_handled = self._unhandled_input_dead( event )
			Game.State.DEAD_AUTORESPAWN:
				is_handled = self._unhandled_input_dead_autorespawn( event )
			Game.State.GAME_OVER:
				is_handled = self._unhandled_input_game_over( event )
			Game.State.ABORT_SWIM:
				is_handled = self._unhandled_input_abort_swim( event )
		if is_handled:
			return

	# What the Elf?!
	%GameSubViewport.push_input( event )

func select_zone( filename: String ) -> void:
	%ZoneEditorManager.select_zone( filename )

func reload_zone( ) -> void:
	%ZoneEditorManager.reload_zone( )

func save_zone( ) -> void:
	%ZoneEditorManager.save_zone( )

func select_save_zone( filename: String ) -> void:
	%ZoneEditorManager.select_save_zone( filename )

func _on_zone_editor_tool_selected( tool_id: ZoneEditorToolIds.Id ) -> void:
	self.zone_editor_manager.on_tool_selected( tool_id )
	
func _on_zone_editor_undo_pressed() -> void:
	self.zone_editor_manager.on_undo_pressed()
	
func _on_zone_editor_redo_pressed() -> void:
	self.zone_editor_manager.on_redo_pressed()
	
func zone_editor_command_history_size() -> int:
	return self.zone_editor_manager.command_history_size()

func _on_zone_editor_spawn_entity_changed( id: EntityId.Id ) -> void:
	self.zone_editor_manager.on_spawn_entity_changed( id )

func is_in_kids_mode() -> bool:
	return self._settings.is_kids_mode_enabled()

func _enter_kidsmode( clean_player: bool ) -> void:
	if self._is_in_zone_editor:
		self.close_zone_editor()
	# NEW PAUSE SYSTEM: Ensure game is unpaused
	if fiiish_pause_manager != null:
		fiiish_pause_manager.get_pause_manager().request_player_resume()
	self.abort_swim()
	self._settings.enable_kids_mode()
	self._settings.save()
	if clean_player:
		self._player = Player.new()
	self._player.reset_achievements()
	self._player.save_with_suffix( KIDS_MODE_SUFFIX )
	Events.broadcast_player_changed( self._player )
	Events.broadcast_global_message("KidsMode Enabled")
	Events.broadcast_kids_mode_changed( true )
	Events.broadcast_settings_changed()
	%DialogManager.close_dialog( DialogIds.Id.SETTING_DIALOG, 0.3 )
	
func enter_kidsmode_with_upgrades() -> void:
	self._enter_kidsmode( false )

func enter_kidsmode_with_fresh_game() -> void:
	self._enter_kidsmode( true )

func leave_kids_mode() -> void:
	# NEW PAUSE SYSTEM: Ensure game is unpaused
	if fiiish_pause_manager != null:
		fiiish_pause_manager.get_pause_manager().request_player_resume()
	self.abort_swim()
	self._settings.disable_kids_mode()
	self._settings.save()
	self._player = Player.load()
	Events.broadcast_player_changed( self._player )

	Events.broadcast_global_message("KidsMode Disabled")
	Events.broadcast_kids_mode_changed( false )
	Events.broadcast_settings_changed()

func abort_swim() -> void:
	self._goto_state_abort_swim()
	self.fish_manager.kill_all_fishes()
	
	
