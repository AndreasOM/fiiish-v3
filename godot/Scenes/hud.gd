extends Control

@export var game: Game = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	%DemoContainer.visible = FeatureTags.has_feature("demo")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if self.game !=	null:
		var game_manager = self.game.get_game_manager()
		if game_manager != null:
			var coins = game_manager.coins()
			%CoinValueLabel.text = "%d" % coins
			var distance = game_manager.distance_in_m()
			%DistanceValueLabel.text = "%dm" % distance
	%RunTaintOverlay.visible = self._is_tainted_run_going_on()

# Returns true while the fish swims in a run that does not count for the leaderboards.
func _is_tainted_run_going_on() -> bool:
	if self.game == null:
		return false
	var state = self.game.get_state()
	match state:
		Game.State.INITIAL:
			return false
		Game.State.PREPARING_FOR_START:
			return false
		Game.State.WAITING_FOR_START:
			return false
		Game.State.SWIMMING:
			return self.game.is_run_tainted()
		Game.State.RESULT:
			return false
		Game.State.DEAD:
			return false
		Game.State.DEAD_AUTORESPAWN:
			return false
		Game.State.GAME_OVER:
			return false
		Game.State.ABORT_SWIM:
			return false
	return false
