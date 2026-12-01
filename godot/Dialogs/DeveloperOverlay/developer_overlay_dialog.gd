class_name DeveloperOverlayDialog
extends FiiishDialog

@onready var debug_rich_text_label: RichTextLabel = %DebugRichTextLabel
@onready var buttons_rich_text_label: RichTextLabel = %ButtonsRichTextLabel
@onready var entity_stats_rich_text_label: RichTextLabel = %EntityStatsRichTextLabel

var _debug_lines: Array[ String ] = []
var _buttons: Dictionary[ String, bool ] = {}

func _ready() -> void:
	Events.developer_message.connect( _on_developer_message )
	

func _on_developer_message( msg: DeveloperMessage ) -> void:
	print( msg )
	if msg is DeveloperMessageDebug:
		var dbg = msg as DeveloperMessageDebug
		print_rich("[color=orange]Debug: %s[/color]" % dbg.text)
		self._debug_lines.push_back( dbg.text )
		self._update_debug()
	elif msg is DeveloperMessageButtonChange:
		var btn = msg as DeveloperMessageButtonChange
		# print_rich("[color=orange]Debug: %s[/color]" % msg.to_string())
		self._buttons[ btn.name ] = btn.pressed
		self._update_buttons()
	else:
		self._debug_lines.push_back( "Unhandled DeveloperMessage %s" % msg.to_string() )
		print_rich("[color=red]Debug: %s[/color]" % msg.to_string())
		self._update_debug()
		pass
		
func _update_buttons() -> void:
	if self.buttons_rich_text_label != null:
		var button_lines = []
		for n in self._buttons:
			var p = self._buttons[ n ]
			button_lines.push_back( "%d <- %s" % [ int(p), n ])
		var joined = "\n".join(button_lines)
		self.buttons_rich_text_label.text = joined
	
func _update_debug() -> void:
	while self._debug_lines.size() > 20:
		self._debug_lines.pop_front()
	if self.debug_rich_text_label != null:
		var joined = "\n".join(_debug_lines)
		self.debug_rich_text_label.text = joined

func _process(_delta: float) -> void:
	_update_entity_stats()

func _update_entity_stats() -> void:
	if self.entity_stats_rich_text_label == null:
		return
	if self._dialog_manager == null:
		return
	if self._dialog_manager.game == null:
		return

	var game_manager = self._dialog_manager.game.game_manager
	if game_manager == null:
		return

	var stats = game_manager.entity_stats
	var stats_dict = stats.to_dict()
	if !stats_dict.is_empty():
		self.entity_stats_rich_text_label.text = str(stats)
