class_name PerformanceWaterfallPanel
extends PerformanceMonitor_ViewControl

const UPDATE_INTERVAL: int = 60
var _frame_counter: int = 0

func _process( _delta: float ) -> void:
	self._frame_counter += 1
	if self._frame_counter < UPDATE_INTERVAL:
		return

	self._frame_counter = 0

	var _pa = PerformanceArea.new( "DeveloperOverlay/UpdateWaterfall" )
	self.update_display()
