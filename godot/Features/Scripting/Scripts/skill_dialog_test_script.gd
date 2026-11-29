class_name SkillDialogTestScript
extends Node

# Sets up a manual test of the skill dialog, runs inside the real game like the other scripts.
#
# Launch parameters, like the other scripts:
#   --script:"SkillDialogTest"
# From a terminal, with the editor binary:
#   godot --path godot -- --script:SkillDialogTest
#
# Uses a fresh throwaway player with enough skill points to buy every level of every skill,
# plays a short run, kills the fish and opens the skill dialog on top of the result dialog.
# The game keeps running after that.

const RUN_SECONDS: float = 1.0
const RESULT_SECONDS: float = 1.0

func run( script_manager: ScriptManager ) -> bool:
	print( "SkillDialogTest - run()" )
	script_manager.use_throwaway_player( ScriptManager.ThrowawayPlayerStart.FRESH )
	var skill_points = self._get_price_for_all_skills( script_manager )
	script_manager.give_player_skill_points( skill_points )

	await script_manager.wait_for_game_state( Game.State.WAITING_FOR_START )
	script_manager.swim_down()
	await script_manager.wait_for_game_state( Game.State.SWIMMING )
	await script_manager.wait_seconds( self.RUN_SECONDS )

	script_manager.kill_all_fishes()
	await script_manager.wait_for_game_state( Game.State.GAME_OVER )
	await script_manager.wait_seconds( self.RESULT_SECONDS )

	script_manager.open_dialog( DialogIds.Id.SKILL_UPGRADE_DIALOG )
	await script_manager.wait_until_dialog_open( DialogIds.Id.SKILL_UPGRADE_DIALOG )
	print( "SkillDialogTest - ready" )
	return true

func _get_price_for_all_skills( script_manager: ScriptManager ) -> int:
	var scm = script_manager.game.get_skill_config_manager()
	var total: int = 0
	for id in scm.get_skill_ids():
		var sc = scm.get_skill( id )
		if sc == null:
			continue
		for level in range( 1, sc.get_upgrade_levels() + 1 ):
			var price = scm.get_skill_price( id, level )
			if price > 0:
				total += price
	return total
