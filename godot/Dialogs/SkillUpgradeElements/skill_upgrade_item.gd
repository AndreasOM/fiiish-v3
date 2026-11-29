extends VBoxContainer
class_name SkillUpgradeItem

@export var title: String
@export var current: int = 0
@export var unlockable: int = 0
@export var maximum: int = 0
@export var demo_maximum: int = 0
@export var unlock_price: int = 0 : set = set_unlock_price

@export var skill_id: SkillIds.Id = SkillIds.Id.NONE

signal skill_buy_triggered
signal maxed_button_pressed( skill_id: SkillIds.Id )
signal maxed_button_expired( skill_id: SkillIds.Id, had_focus: bool )

var button = preload("res://Dialogs/SkillUpgradeElements/skill_upgrade_item_button.tscn")

@onready var skill_name_label: Label = %SkillNameLabel
@onready var scroll_container: ScrollContainer = %ScrollContainer
@onready var scroll_container_hbox_container: HBoxContainer = %ScrollContainer/HBoxContainer
@onready var cost_label: Label = %CostLabel
@onready var skill_point_icon: TextureRect = %SkillPointIcon
@onready var skill_upgrade_item_h_box_container: HBoxContainer = %SkillUpgradeItemHBoxContainer

var active_button: SkillUpgradeItemButton = null
var _maxed_button: SkillUpgradeItemButton = null
var _maxed_button_time_left: float = 0.0
var _is_maxed_button_active: bool = false
var _is_maxed_button_held: bool = false
var _current_scroll_horizontal: float = 0.0

func _ready() -> void:
	self.skill_name_label.text = title
	self._current_scroll_horizontal = float(scroll_container.scroll_horizontal)
	
	_create_buttons()

func _create_buttons() -> void:
	var p = self.skill_upgrade_item_h_box_container
	for o in p.get_children():
		var suib = o as SkillUpgradeItemButton
		if suib != null:
			p.remove_child( suib )
			suib.queue_free()
			
	self.active_button = null

	for i in range(0,maximum):
		var b = button.instantiate()
		b.set_id( i+1 )
		b.connect("on_pressed", _on_button_pressed)
		b.name = "%s.%d" % [ self.name, i+1 ]
		p.add_child(b)

	# One more button behind the levels, shown while the skill is maxed. Active only for a moment right after maxing.
	self._maxed_button = self.button.instantiate()
	self._maxed_button.set_id( self.maximum + 1 )
	self._maxed_button.on_pressed.connect( self._on_button_pressed )
	self._maxed_button.focus_exited.connect( self._on_maxed_button_focus_exited )
	self._maxed_button.name = "%s.max" % [ self.name ]
	self._maxed_button.visible = false
	p.add_child( self._maxed_button )

func _on_button_pressed( i: int ) -> void:
	print( "pressed %d" % i)
	if i > self.maximum:
		self.maxed_button_pressed.emit( self.skill_id )
		return
	skill_buy_triggered.emit( skill_id, i )
	# :HACK:
	# set_current( i )
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process( delta: float ) -> void:
	var tx = float( 0 + current * 64 + 32 + 32 )

	self._current_scroll_horizontal = lerp( self._current_scroll_horizontal, tx, 0.08 )
	self.scroll_container.scroll_horizontal = int( self._current_scroll_horizontal )

	if self._is_maxed_button_active:
		self._maxed_button_time_left = max( 0.0, self._maxed_button_time_left - delta )
		if self._maxed_button_time_left <= 0.0 && !self._is_maxed_button_held:
			self._expire_maxed_button()

func _update_states() -> void:
	self.active_button = null
	var p = self.skill_upgrade_item_h_box_container
	var i = 0
	var is_demo = FeatureTags.has_feature("demo")
	for o in p.get_children():
		var suib = o as SkillUpgradeItemButton
		if suib == self._maxed_button:
			continue
		if suib != null:
			if i < current:
				suib.set_state_enabled()
#			elif is_demo && i == self.demo_maximum:
#				suib.set_state_demo_disabled()
			elif i < unlockable:
				if is_demo && i >= self.demo_maximum:
					suib.set_state_demo_disabled()
				else:
					suib.set_state_unlockable()
				self.active_button = suib
			else:
				suib.set_state_disabled()
				
			i += 1

	if self._maxed_button != null:
		var is_maxed = self.maximum > 0 && self.maximum <= self.current
		self._maxed_button.visible = is_maxed
		if is_maxed && self._is_maxed_button_active:
			self._maxed_button.set_state_maxed()
			self.active_button = self._maxed_button
		else:
			self._is_maxed_button_active = false
			self._is_maxed_button_held = false
			self._maxed_button_time_left = 0.0
			self._maxed_button.set_state_maxed_inactive()

	# A maxed skill has nothing left to focus.
	if self.maximum <= self.current:
		self.focus_mode = Control.FOCUS_NONE
	else:
		self.focus_mode = Control.FOCUS_ALL
	
func set_unlockable( v: int ) -> void:
	unlockable = v
	_update_states()
	
func set_current( v: int) -> void:
	current = v
	_update_states()

func setMaximum( v: int) -> void:
	maximum = v
	_update_states()

func set_demo_maximum( v: int ) -> void:
	demo_maximum = v
	_update_states()

func set_unlock_price( p: int ) -> void:
	unlock_price = p
	if unlock_price < 0:
		self.cost_label.text = ""
		self.cost_label.visible = false
		self.skill_point_icon.visible = false
	else:
		self.cost_label.text = "%d" % self.unlock_price
		self.cost_label.visible = true
		self.skill_point_icon.visible = true

	
func prepare_fade_in() -> void:
	self.scroll_container.scroll_horizontal = 0


func _on_focus_entered() -> void:
	var p = self.skill_upgrade_item_h_box_container
	if p.get_child_count() < self.current:
		# should not happen
		return
	var focused: Control = p.get_child( self.current )
	if focused == null:
		return
		
	focused.grab_focus.call_deferred()

func can_focus() -> bool:
	var p = self.skill_upgrade_item_h_box_container
	if p.get_child_count() < self.current:
		# should not happen
		return false
	
	if self.maximum <= self.current:
		return false
		
	return true

## Makes the maxed button active for the given time. Does nothing unless the skill is maxed.
func activate_maxed_button( seconds: float ) -> void:
	self._is_maxed_button_active = true
	self._is_maxed_button_held = false
	self._maxed_button_time_left = seconds
	self._update_states()

## Makes the maxed button inactive without moving the focus.
func deactivate_maxed_button() -> void:
	if !self._is_maxed_button_active:
		return
	self._is_maxed_button_active = false
	self._update_states()

## Keeps the maxed button active past its time, until release_maxed_button().
func hold_maxed_button() -> void:
	self._is_maxed_button_held = true

## Ends the hold, the maxed button turns inactive once its time is over.
func release_maxed_button() -> void:
	self._is_maxed_button_held = false

## Returns how long the maxed button stays active at least, 0.0 when it is inactive.
func get_maxed_button_time_left() -> float:
	return self._maxed_button_time_left

func _expire_maxed_button() -> void:
	var had_focus = self._maxed_button.has_focus()
	self._is_maxed_button_active = false
	self._update_states()
	self.maxed_button_expired.emit( self.skill_id, had_focus )

func _on_maxed_button_focus_exited() -> void:
	if self._is_maxed_button_active:
		self._on_maxed_button_focus_lost.call_deferred()

func _on_maxed_button_focus_lost() -> void:
	if !self._is_maxed_button_active:
		return
	if self._maxed_button.has_focus():
		return
	# The focus was moved away on purpose, the button has nothing left to say.
	self._expire_maxed_button()
