class_name FiiishConfirmationDialog
extends FiiishDialog

enum Mode {
	CANCEL_CONFIRM,
	CANCEL,
	CONFIRM,
	NONE,
}

signal confirmed
signal cancelled

@onready var description_label: RichTextLabel = %DescriptionLabel

@export var mode: Mode = Mode.NONE : set = set_mode
# @onready var cancel_texture_button: TextureButton = %CancelTextureButton
# @onready var confirm_texture_button: TextureButton = %ConfirmTextureButton

var _grabbed_initial_focus: bool = false
var _cancel_texture_button: TextureButton = null
var _confirm_texture_button: TextureButton = null
var _confirm_delay_left: float = 0.0

func _ready() -> void:
	super._ready()
	_cancel_texture_button = get_node_or_null("%CancelTextureButton") as TextureButton
	_confirm_texture_button = get_node_or_null("%ConfirmTextureButton") as TextureButton
	
	self._update_buttons()
	if OS.get_name() != "HTML5":
		self.description_label.connect("meta_clicked", _on_meta_clicked)

func _process( delta: float ) -> void:
	if self._confirm_delay_left > 0.0:
		self._confirm_delay_left -= delta
		if self._confirm_delay_left <= 0.0:
			self._update_confirm_delay()

func _on_meta_clicked(meta) -> void:
	OS.shell_open(meta)

# Refuses to be closed with all dialogs while it asks a question, lets itself be closed otherwise.
func get_auto_close() -> Dialog.AutoClose:
	match self.mode:
		Mode.CANCEL_CONFIRM:
			return Dialog.AutoClose.REFUSE
		Mode.CANCEL:
			return Dialog.AutoClose.CLOSE
		Mode.CONFIRM:
			return Dialog.AutoClose.CLOSE
		Mode.NONE:
			return Dialog.AutoClose.CLOSE
		_:
			return Dialog.AutoClose.REFUSE

func cancel() -> bool:
	var cancellable = false
	match self.mode:
		Mode.CANCEL:
			cancellable = true
		Mode.CANCEL_CONFIRM:
			cancellable = true
		# yes, confirm only dialogs can be confirmed via cancel
		Mode.CONFIRM:
			if self._confirm_delay_left > 0.0:
				return true
			self.confirmed.emit()
			self.close( 0.3 )
			return true
			
	if cancellable:
		self.cancelled.emit()
		self.close( 0.3 )
		return true
	else:
		return false

func confirm() -> bool:
	var confirmable = false
	match self.mode:
		Mode.CONFIRM:
			confirmable = true
		Mode.CANCEL_CONFIRM:
			confirmable = false # true
			
	if confirmable:
		if self._confirm_delay_left > 0.0:
			return true
		self.confirmed.emit()
		self.close( 0.3 )
		return true
	else:
		return false

func _on_cancel_button_pressed() -> void:
	cancelled.emit()
	close( 0.3 )


func _on_confirm_button_pressed() -> void:
	if self._confirm_delay_left > 0.0:
		return
	confirmed.emit()
	close( 0.3 )
	
func set_title( title: String) -> void:
	%TitleLabel.text = title

func set_description( description: String) -> void:
	%DescriptionLabel.text = description

## Makes the confirm button inactive for the given time. The dialog can not be confirmed until then.
func set_confirm_delay( seconds: float ) -> void:
	self._confirm_delay_left = seconds
	self._update_confirm_delay()

func _update_confirm_delay() -> void:
	if self._confirm_texture_button == null:
		return
	self._confirm_texture_button.disabled = self._confirm_delay_left > 0.0

func set_mode( _mode: Mode):
	mode = _mode
	self._update_buttons()
		
func _update_buttons() -> void:
	if self._cancel_texture_button == null:
		return
	if self._confirm_texture_button == null:
		return
		
	match self.mode:
		Mode.CANCEL:
			self._cancel_texture_button.visible = true
			self._confirm_texture_button.visible = false
		Mode.CONFIRM:
			self._cancel_texture_button.visible = false
			self._confirm_texture_button.visible = true
		Mode.CANCEL_CONFIRM:
			self._cancel_texture_button.visible = true
			self._confirm_texture_button.visible = true
			if !self._grabbed_initial_focus:
				self._grabbed_initial_focus = true
				self._cancel_texture_button.grab_focus.call_deferred()
