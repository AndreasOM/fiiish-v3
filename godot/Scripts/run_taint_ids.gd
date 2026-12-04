class_name RunTaintIds

## Reasons why a run does not count for the leaderboards.
enum Id {
	CHEAT = 1,
	USER_ZONE = 2,
	ZONE_SKIP = 3,
}

static func get_name_for_id( id: RunTaintIds.Id ) -> String:
	match id:
		RunTaintIds.Id.CHEAT:
			return "CHEAT"
		RunTaintIds.Id.USER_ZONE:
			return "USER_ZONE"
		RunTaintIds.Id.ZONE_SKIP:
			return "ZONE_SKIP"
		_:
			return "[UNKNOWN]"
