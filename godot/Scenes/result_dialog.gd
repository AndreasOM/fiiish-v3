@tool

class_name ResultDialog
extends FiiishDialog

enum AnimationStep {
	NONE,
	START_COINS,
	STOP_COINS,
	DISTANCE_START,
	DISTANCE_STOP,
}

@export var game: Game = null

@export var coinsResultRow: ResultRow = null
@export var distanceResultRow: ResultRow = null
@export var bestDistanceResultRow: ResultRow = null
@export var totalDistanceResultRow: ResultRow = null

@export_tool_button("Prepare Demo Results") var prepare_demo_results_action = _prepare_demo_results
@export_tool_button("Prepare High Demo Results") var prepare_high_demo_results_action = _prepare_high_demo_results

@export var animation_step: AnimationStep = AnimationStep.NONE  : set = _set_animation_step
@export var anim_coin_percentage: float = 0.0
@export var anim_distance_percentage: float = 0.0

@onready var animation_player: AnimationPlayer = %AnimationPlayer
@onready var full_h_box_container: HBoxContainer = %FullHBoxContainer
@onready var play_h_box_container: HBoxContainer = %PlayHBoxContainer
@onready var play_button: FiiishUI_ToggleButton = %PlayButton
@onready var run_taint_stamp: Control = %RunTaintStamp
@onready var run_taint_reasons_label: Label = %RunTaintReasonsLabel
@onready var skill_upgrade_button: TextureButton = %SkillUpgradeButton
@onready var leaderboard_button: TextureButton = %LeaderboardButton
@onready var achievement_button: TextureButton = %AchievementButton

var _start_coins: int = 0
var _new_coins: int = 0

var _start_distance: int = 0
var _new_distance: int = 0

var _best_distance: int = 0
	
var _was_best_distance: bool = false

var _nothing_focused_for_frames: int = 0

func _set_animation_step( step: AnimationStep ) -> void:
	var sound_manager := self.game.get_sound_manager()
	if sound_manager == null:
		return
	match step:
		AnimationStep.START_COINS:
			sound_manager.trigger_effect( SoundEffects.Id.PICKED_COIN_LOOP )
			pass
		AnimationStep.STOP_COINS:
			sound_manager.fade_out_effect( SoundEffects.Id.PICKED_COIN_LOOP, 0.3 )
			pass
		AnimationStep.DISTANCE_START:
			sound_manager.trigger_effect( SoundEffects.Id.DISTANCE_COUNT_LOOP )
		AnimationStep.DISTANCE_STOP:
			sound_manager.fade_out_effect( SoundEffects.Id.DISTANCE_COUNT_LOOP, 0.3 )
		_:
			pass
	animation_step = step
	
func _ready() -> void:
	super._ready()
	self.id = DialogIds.Id.RESULT_DIALOG
	coinsResultRow.clear()
	distanceResultRow.clear()
	bestDistanceResultRow.clear()
	totalDistanceResultRow.clear()
	Events.dialog_closed.connect( _on_dialog_closed )
	# Events.game_paused_v1.connect( _on_game_paused )  # OLD SYSTEM - DISABLED
	# Events.pause_state_changed.connect( _on_pause_state_changed )

#func _on_pause_state_changed( pause_state: PauseManager.PauseState, reason: PauseManager.PauseReason ) -> void:
#	return

func _on_dialog_closed( id: DialogIds.Id ) -> void:
	match id:
		DialogIds.Id.SKILL_UPGRADE_DIALOG:
			self.skill_upgrade_button.grab_focus.call_deferred()
		DialogIds.Id.ACHIEVEMENTS_DIALOG:
			self.achievement_button.grab_focus.call_deferred()
		DialogIds.Id.LEADERBOARD_DIALOG:
			self.leaderboard_button.grab_focus.call_deferred()
		_:
			pass

func set_game( g: Game) -> void:
	self.game = g
	self.game.quick_resume_unlocked.connect( self._on_quick_resume_unlocked )

func _on_quick_resume_unlocked() -> void:
	self.play_button.goto_b()

func _process(_delta: float) -> void:
	if !Engine.is_editor_hint():
		var focus = get_viewport().gui_get_focus_owner()
		if focus == null:
			self._nothing_focused_for_frames += 1
			if self._nothing_focused_for_frames > 15:
				print("No focus!")
				self.play_button.grab_focus.call_deferred()
		else:
			self._nothing_focused_for_frames = 0

	var total_coins = _start_coins + self.anim_coin_percentage * _new_coins
	coinsResultRow.set_total( "%d" % total_coins )
	var current_coins = ( 1.0 - self.anim_coin_percentage ) * _new_coins
	if current_coins > 0:
		coinsResultRow.set_current( "%d" % current_coins )
	else:
		coinsResultRow.set_current("")

	var distance = self.anim_distance_percentage * _new_distance
	distanceResultRow.set_total( "%d m" % distance )
	var current_distance = ( 1.0 - self.anim_distance_percentage ) * _new_distance
	if current_distance > 0:
		distanceResultRow.set_current( "%d m" % current_distance )
	else:
		distanceResultRow.set_current("")

	var total_distance = _start_distance + self.anim_distance_percentage * _new_distance
	totalDistanceResultRow.set_total( "%d m" % total_distance )
	
	var bestDistance = max(distance, _best_distance)
	bestDistanceResultRow.set_total("%d m" % bestDistance)
	
	var best = distance >= bestDistance && _was_best_distance
	distanceResultRow.was_best = best
	bestDistanceResultRow.was_best = best

func _prepare_results() -> void:
	var player = game.get_player()
	var coins = player.last_coins()
	var distance = player.last_distance()
	var first_ranks = player.get_first_ranks_on_last_leaderboard_update()
	var start_coins = player.coins() - coins;
	var start_distance = player.total_distance() - distance;
	_best_distance = player.prev_best_distance();
	
	self._prepare_results_from(
		coins,
		distance,
		first_ranks,
		start_coins,
		start_distance,
	)

func _prepare_results_from(
	coins: int,
	distance: int,
	first_ranks:Array[ LeaderboardTypes.Type ],
	start_coins: int,
	start_distance: int,
) -> void:
	self._start_coins = start_coins
	self._new_coins = coins
	
	self._start_distance = start_distance
	self._new_distance = distance

	_was_best_distance = first_ranks.has( LeaderboardTypes.Type.LOCAL_DISTANCE )

	var duration = 4.0*log( max( 1, coins, distance ) )/log(10)+1.3
	var anim_duration = 3.0
	var speed = anim_duration / duration
	
	# print("Duration: %f %s" % [ duration, speed ] )
	self.animation_player.play( "CountUp" , -1.0, speed, false )

	return

	
# :TODO: decide if we need this?!
#	coinsResultRow.clear()
#	distanceResultRow.clear()
#	bestDistanceResultRow.clear()
#	totalDistanceResultRow.clear()
	
	
func _prepare_demo_results() -> void:
	var coins = 50
	var distance = 60
	var first_ranks: Array[ LeaderboardTypes.Type ] = [ LeaderboardTypes.Type.LOCAL_DISTANCE ]
	
	var start_coins = 100
	var start_distance = 1000
	_best_distance = 20;
	
	self._prepare_results_from(
		coins,
		distance,
		first_ranks,
		start_coins,
		start_distance,
	)

func _prepare_high_demo_results() -> void:
	var coins = 500
	var distance = 60000
	var first_ranks: Array[ LeaderboardTypes.Type ] = [ LeaderboardTypes.Type.LOCAL_DISTANCE ]
	
	var start_coins = 10
	var start_distance = 100
	_best_distance = 10000;
	
	self._prepare_results_from(
		coins,
		distance,
		first_ranks,
		start_coins,
		start_distance,
	)

func close( duration: float) -> void:
	var sound_manager := self.game.get_sound_manager()
	if sound_manager != null:
		sound_manager.fade_out_effect( SoundEffects.Id.PICKED_COIN_LOOP, 0.3 )
		sound_manager.fade_out_effect( SoundEffects.Id.DISTANCE_COUNT_LOOP, 0.3 )
	super.close( duration )

func open( duration: float) -> void:
	_prepare_results()
	self._update_run_taint_stamp()
	if self.game.is_quick_resume_locked():
		self.play_button.goto_a()
	else:
		self.play_button.goto_b()
	self._update_button_container()
	super.open( duration )
	
# Stamps a run that does not count for the leaderboards as unranked, with the reasons.
func _update_run_taint_stamp() -> void:
	if !self.game.is_run_tainted():
		self.run_taint_stamp.visible = false
		return
	var taints = self.game.get_run_taints()
	var descriptions = taints.map( RunTaintIds.get_description_for_id )
	var description_list = ", ".join( descriptions )
	self.run_taint_reasons_label.text = description_list
	self.run_taint_stamp.visible = true

func _update_button_container() -> void:
	if self._dialog_manager.game.is_in_kids_mode():
		self.full_h_box_container.visible = false
		self.play_h_box_container.visible = true
	else:
		self.full_h_box_container.visible = true
		# self.play_h_box_container.visible = false
		self.play_h_box_container.visible = true
		
	self.play_button.grab_focus.call_deferred()

func _on_skill_upgrade_button_pressed() -> void:
	_dialog_manager.open_dialog( DialogIds.Id.SKILL_UPGRADE_DIALOG, 0.3 )

func _on_leaderboard_button_pressed() -> void:
	_dialog_manager.open_dialog( DialogIds.Id.LEADERBOARD_DIALOG, 0.3 )


func _on_achievement_button_pressed() -> void:
	_dialog_manager.open_dialog( DialogIds.Id.ACHIEVEMENTS_DIALOG, 0.3 )

func _on_play_button_toggle_requested( _state: FiiishUI_ToggleButton.ToggleState ) -> void:
	var event = InputEventAction.new()
	event.action = "Menu_GotoSwim"
	event.pressed = true
	Input.parse_input_event(event)
	var release_event: InputEventAction = InputEventAction.new()
	release_event.action = "Menu_GotoSwim"
	release_event.pressed = false
	Input.parse_input_event( release_event )
