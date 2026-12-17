class_name FiiishDialog
extends Dialog

enum Backdrop {
	TINTED_BLOCKER,
	NONE,
}

const BACKDROP_COLOR: Color = Color( 0.0902, 0.661877, 0.82, 0.25098 )

@export var backdrop: FiiishDialog.Backdrop = Backdrop.TINTED_BLOCKER

var _fader: OmgCanvasItemAlphaFader = null
var _backdrop_rect: ColorRect = null

func _ready() -> void:
	_fader = get_node_or_null("Fader") as OmgCanvasItemAlphaFader
	if _fader != null:
		_fader.fading_in.connect(_on_fader_fading_in)
		_fader.faded_in.connect(opened)
		_fader.fading_out.connect(_on_fader_fading_out)
		_fader.faded_out.connect(closed)

# Adds a full screen tint behind the content of the dialog that takes the mouse while the dialog can be interacted with.
func _add_tinted_blocker() -> void:
	var rect: ColorRect = ColorRect.new()
	rect.name = "Backdrop"
	rect.color = self.BACKDROP_COLOR
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.add_child( rect )
	self.move_child( rect, 0 )
	self._backdrop_rect = rect
	self.state_changed.connect( self._on_state_changed_update_backdrop )

func _on_state_changed_update_backdrop( _new_state: Dialog.State, _old_state: Dialog.State ) -> void:
	var interactable: bool = self.is_interactable()
	if interactable:
		self._backdrop_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	else:
		self._backdrop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

# Hook: adds the backdrop and lets the fader start faded out.
func _initialise() -> void:
	match self.backdrop:
		Backdrop.TINTED_BLOCKER:
			self._add_tinted_blocker()
		Backdrop.NONE:
			pass
	var fader: OmgCanvasItemAlphaFader = self.get_node_or_null( "Fader" ) as OmgCanvasItemAlphaFader
	if fader == null:
		return
	fader.start_state = OmgCanvasItemAlphaFader.StartState.FADED_OUT

func _on_fader_fading_in(_duration: float) -> void:
	opening()

func _on_fader_fading_out(_duration: float) -> void:
	closing()

func open(duration: float) -> void:
	fade_in(duration)

func close(duration: float) -> void:
	fade_out(duration)

func fade_in(duration: float) -> void:
	if _fader != null:
		_fader.fade_in(duration)
	else:
		self.opening()
		self.modulate.a = 1.0
		self.opened()

func fade_out(duration: float) -> void:
	if _fader != null:
		_fader.fade_out(duration)
	else:
		self.closing()
		self.modulate.a = 0.0
		self.closed()
	
