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

# Keeps the focus away from the dialog while it closes.
func _on_state_changed_update_focus( new_state: Dialog.State, _old_state: Dialog.State ) -> void:
	match new_state:
		Dialog.State.CLOSING:
			self._release_own_focus()
			self._start_refusing_focus()
		Dialog.State.CLOSED:
			self._stop_refusing_focus()
		Dialog.State.OPENING:
			self._stop_refusing_focus()
		Dialog.State.OPEN:
			self._stop_refusing_focus()
		Dialog.State.UNINITIALISED:
			self._stop_refusing_focus()
		_:
			pass

# Releases the focus when a control of the dialog has it.
func _release_own_focus() -> void:
	var viewport: Viewport = self.get_viewport()
	if viewport == null:
		return
	var focus_owner: Control = viewport.gui_get_focus_owner()
	if focus_owner == null:
		return
	var is_own: bool = self.is_ancestor_of( focus_owner )
	if !is_own:
		return
	focus_owner.release_focus()

# Starts releasing the focus whenever it arrives on a control of the dialog.
func _start_refusing_focus() -> void:
	var viewport: Viewport = self.get_viewport()
	if viewport == null:
		return
	var is_refusing: bool = viewport.gui_focus_changed.is_connected( self._on_gui_focus_changed_refuse_focus )
	if is_refusing:
		return
	viewport.gui_focus_changed.connect( self._on_gui_focus_changed_refuse_focus )

# Stops releasing the focus that arrives on a control of the dialog.
func _stop_refusing_focus() -> void:
	var viewport: Viewport = self.get_viewport()
	if viewport == null:
		return
	var is_refusing: bool = viewport.gui_focus_changed.is_connected( self._on_gui_focus_changed_refuse_focus )
	if !is_refusing:
		return
	viewport.gui_focus_changed.disconnect( self._on_gui_focus_changed_refuse_focus )

func _on_gui_focus_changed_refuse_focus( control: Control ) -> void:
	var is_own: bool = self.is_ancestor_of( control )
	if !is_own:
		return
	control.release_focus()

# Hook: adds the backdrop and lets the fader start faded out.
func _initialise() -> void:
	match self.backdrop:
		Backdrop.TINTED_BLOCKER:
			self._add_tinted_blocker()
		Backdrop.NONE:
			pass
	self.state_changed.connect( self._on_state_changed_update_focus )
	self._fader = self.get_node_or_null( "Fader" ) as OmgCanvasItemAlphaFader
	if self._fader == null:
		return
	self._fader.start_state = OmgCanvasItemAlphaFader.StartState.FADED_OUT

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
		self.visible = true
		self.modulate.a = 1.0
		self.opened()

func fade_out(duration: float) -> void:
	if _fader != null:
		_fader.fade_out(duration)
	else:
		self.closing()
		self.modulate.a = 0.0
		self.visible = false
		self.closed()
	
