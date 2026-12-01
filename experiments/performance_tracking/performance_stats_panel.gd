class_name PerformanceStatsPanel
extends RichTextLabel

const UPDATE_INTERVAL: int = 60
var _frame_counter: int = 0

func _process( _delta: float ) -> void:
	self._frame_counter += 1
	if self._frame_counter < UPDATE_INTERVAL:
		return

	self._frame_counter = 0
	self._update_stats()

# Fills the label with one line of stats per performance area, sorted by area name.
func _update_stats() -> void:
	var _pa = PerformanceArea.new( "DeveloperOverlay/UpdatePerfStats" )

	var all_stats = PerformanceMonitor.get_all_stats()
	if all_stats.is_empty():
		return

	var area_names = PerformanceMonitor.get_all_area_names()
	area_names.sort()

	var lines: Array[ String ] = []
	for area_name in area_names:
		var stats = all_stats[ area_name ]
		if stats != null:
			var line = str( stats )
			lines.push_back( line )

	self.text = "\n".join( lines )
