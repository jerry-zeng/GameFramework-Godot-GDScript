class_name SoundComponent
extends GameFrameworkComponent
## 声音组件。

const DEFAULT_MUSIC_GROUP := "Music"
const DEFAULT_SFX_GROUP := "SFX"
const DEFAULT_UI_GROUP := "UI"

@export var sound_helper: Script = DefaultSoundHelper
@export var sound_group_helper: Script = DefaultSoundGroupHelper
@export var sound_agent_helper: Script = DefaultSoundAgentHelper
@export var enable_play_sound_success_event := true
@export var enable_play_sound_failure_event := true
@export var enable_play_sound_update_event := false
@export var sound_group_res: SoundGroupRes

var _sound_manager: SoundManager
var _event_component: EventComponent


func on_init() -> void:
	super.on_init()
	_sound_manager = GameFrameworkEntry.get_module(SoundManager) as SoundManager
	if _sound_manager == null:
		GFLog.fatal("Sound manager is invalid.")
		return

	_event_component = GameEntry.get_component(EventComponent) as EventComponent
	if _event_component == null:
		GFLog.fatal("Event component is invalid.")
		return

	if enable_play_sound_success_event:
		_sound_manager.play_sound_success.connect(_on_play_sound_success)
	_sound_manager.play_sound_failure.connect(_on_play_sound_failure)
	if enable_play_sound_update_event:
		_sound_manager.play_sound_update.connect(_on_play_sound_update)

	_sound_manager.set_resource_manager(GameFrameworkEntry.get_module(ResourceManager) as ResourceManager)

	var helper := sound_helper.new() as SoundHelperBase
	if helper == null:
		GFLog.fatal("Can not create sound helper.")
		return

	helper.name = GFScript.get_class_name(sound_helper)
	add_child(helper)
	_sound_manager.set_sound_helper(helper)


func on_exit_tree() -> void:
	if _sound_manager != null:
		if _sound_manager.play_sound_success.is_connected(_on_play_sound_success):
			_sound_manager.play_sound_success.disconnect(_on_play_sound_success)
		if _sound_manager.play_sound_failure.is_connected(_on_play_sound_failure):
			_sound_manager.play_sound_failure.disconnect(_on_play_sound_failure)
		if _sound_manager.play_sound_update.is_connected(_on_play_sound_update):
			_sound_manager.play_sound_update.disconnect(_on_play_sound_update)
		_sound_manager = null

	super.on_exit_tree()


var sound_group_count: int:
	get:
		return _sound_manager.sound_group_count


func has_sound_group(sound_group_name: String) -> bool:
	return _sound_manager.has_sound_group(sound_group_name)


func get_sound_group(sound_group_name: String) -> SoundGroup:
	return _sound_manager.get_sound_group(sound_group_name)


func get_all_sound_groups() -> Array:
	return _sound_manager.get_all_sound_groups()


func add_sound_group(sound_group_name: String, agent_count: int, avoid_being_replaced_by_same_priority: bool = false) -> bool:
	if sound_group_name.is_empty():
		GFLog.error("[SoundComponent] Sound group name is invalid.")
		return false

	if _sound_manager.has_sound_group(sound_group_name):
		GFLog.warning("Sound group '%s' already exists." % sound_group_name)
		return false

	if agent_count <= 0:
		GFLog.error("Agent count must be > 0.")
		return false

	var group_helper := sound_group_helper.new() as SoundGroupHelperBase
	if group_helper == null:
		GFLog.fatal("Can not create sound group helper.")
		return false

	group_helper.name = "Sound Group - %s" % sound_group_name
	add_child(group_helper)

	if not _sound_manager.add_sound_group(sound_group_name, avoid_being_replaced_by_same_priority, false, 1.0, group_helper):
		remove_child(group_helper)
		group_helper.queue_free()
		return false

	for i in agent_count:
		var agent_helper := sound_agent_helper.new() as SoundAgentHelperBase
		if agent_helper == null:
			GFLog.error("Can not create sound agent helper.")
			continue

		agent_helper.name = "Agent Helper %d" % i
		match sound_group_name:
			DEFAULT_MUSIC_GROUP:
				agent_helper.process_mode = Node.PROCESS_MODE_ALWAYS
				agent_helper.bus = DEFAULT_MUSIC_GROUP
			DEFAULT_SFX_GROUP:
				agent_helper.bus = DEFAULT_SFX_GROUP
			DEFAULT_UI_GROUP:
				agent_helper.bus = DEFAULT_UI_GROUP

		group_helper.add_child(agent_helper)
		_sound_manager.add_sound_agent_helper(sound_group_name, agent_helper)

	return true


## 播放声音，返回序列编号。
func play_sound(
	sound_asset_name: String,
	sound_group_name: String,
	priority: int = SoundManager.DEFAULT_PRIORITY,
	play_sound_params: PlaySoundParams = null,
	user_data: Variant = null
) -> int:
	return _sound_manager.play_sound(sound_asset_name, sound_group_name, priority, play_sound_params, user_data)


func stop_sound(serial_id: int, fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> bool:
	return _sound_manager.stop_sound(serial_id, fade_out_seconds)


func stop_all_loaded_sounds(fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> void:
	_sound_manager.stop_all_loaded_sounds(fade_out_seconds)


func stop_all_loading_sounds() -> void:
	_sound_manager.stop_all_loading_sounds()


func pause_sound(serial_id: int, fade_out_seconds: float = PlaySoundParams.DEFAULT_FADE_OUT_SECONDS) -> void:
	_sound_manager.pause_sound(serial_id, fade_out_seconds)


func resume_sound(serial_id: int, fade_in_seconds: float = PlaySoundParams.DEFAULT_FADE_IN_SECONDS) -> void:
	_sound_manager.resume_sound(serial_id, fade_in_seconds)


func is_loading_sound(serial_id: int) -> bool:
	return _sound_manager.is_loading_sound(serial_id)


func get_all_loading_sound_serial_ids() -> Array[int]:
	return _sound_manager.get_all_loading_sound_serial_ids()


func set_sound_group_volume(sound_group_name: String, volume: float) -> void:
	var group := _sound_manager.get_sound_group(sound_group_name)
	if group == null:
		GFLog.warning("Sound group '%s' not found." % sound_group_name)
		return

	group.volume = volume


func set_sound_group_mute(sound_group_name: String, mute: bool) -> void:
	var group := _sound_manager.get_sound_group(sound_group_name)
	if group == null:
		GFLog.warning("Sound group '%s' not found." % sound_group_name)
		return

	group.mute = mute


func _on_play_sound_success(e: PlaySoundSuccessEventArgs) -> void:
	_event_component.fire(self, e)


func _on_play_sound_failure(e: PlaySoundFailureEventArgs) -> void:
	GFLog.warning("Play sound failure, asset '%s', group '%s', msg '%s'." % [
		e.sound_asset_name,
		e.sound_group_name,
		e.error_message
	])

	if enable_play_sound_failure_event:
		_event_component.fire(self, e)


func _on_play_sound_update(e: PlaySoundUpdateEventArgs) -> void:
	_event_component.fire(self, e)
