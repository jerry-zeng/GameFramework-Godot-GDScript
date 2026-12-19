class_name ProcedurePrelode
extends ProcedureBase
## 预加载流程：创建实体组、界面组、声音组，加载本地化与存档后进入游戏流程。

const LOAD_FLAG_KEYS: Array[String] = ["Localization", "UIGroup", "EntityGroup", "SoundGroup"]

var _load_flags: Dictionary = {}


func on_enter(fsm: Fsm) -> void:
	super.on_enter(fsm)

	_load_entity_group()
	_load_localization()
	_load_ui_group()
	_load_sound_group()

	NodePool.get_instance()

	await UIExtension.open_loading_ui_form_async(GF.ui())

	var archive := GF.archive()
	if archive == null:
		# 存档加载异常时收掉加载遮罩，避免永久挂住；正常路径由 ProcedureGame 在主菜单打开后关闭
		GFLog.fatal("[ProcedurePrelode] 存档系统不可用。")
		if LoadingForm.current != null:
			LoadingForm.current.close_loading()
		return

	archive.load()

	if not _is_load_all():
		GFLog.warning("[ProcedurePrelode] 部分模块加载失败，继续进入游戏。")

	change_state(fsm, ProcedureGame)


func _load_localization() -> void:
	_load_flags[LOAD_FLAG_KEYS[0]] = false

	if not GF.base().enable_editor_res_load:
		GF.localization().language = GF.setting().get_int("Language", Language.Value.ENGLISH) as Language.Value
	else:
		var editor_language := GF.base().editor_language
		GF.localization().language = editor_language if editor_language != Language.Value.UNSPECIFIED else GF.localization().system_language
		GFLog.info("[ProcedurePrelode] Editor res load enabled, set language to SystemLanguage: %s." % Language.get_language_name(GF.localization().language))

	_load_flags[LOAD_FLAG_KEYS[0]] = true


func _load_ui_group() -> void:
	_load_flags[LOAD_FLAG_KEYS[1]] = false

	var group_res := GF.ui().ui_group_res
	if group_res == null:
		GFLog.fatal("[ProcedurePrelode] 界面组配置缺失。")
		return

	for group in group_res.groups:
		if not GF.ui().add_ui_group(group.name, group.depth):
			GFLog.warning("Add UI group '%s' failure." % group.name)
			return

	_load_flags[LOAD_FLAG_KEYS[1]] = true


func _load_entity_group() -> void:
	_load_flags[LOAD_FLAG_KEYS[2]] = false

	var group_res := GF.entity().entity_group_res
	if group_res == null:
		GFLog.fatal("[ProcedurePrelode] 实体组配置缺失。")
		return

	for group in group_res.entity_groups:
		if not GF.entity().add_entity_group(group.name, group.release_interval, group.capacity, group.expire_time, group.priority):
			GFLog.warning("Add Entity group '%s' failure." % group.name)
			return

	_load_flags[LOAD_FLAG_KEYS[2]] = true


func _load_sound_group() -> void:
	_load_flags[LOAD_FLAG_KEYS[3]] = false

	var group_res := GF.sound().sound_group_res
	if group_res == null:
		GFLog.fatal("[ProcedurePrelode] 声音组配置缺失。")
		return

	for group in group_res.sound_groups:
		if not GF.sound().add_sound_group(group.name, group.agent_counts, group.avoid_being_replaced_by_same_priority):
			GFLog.warning("Add Sound group '%s' failure." % group.name)
			return

	SoundExtension.set_volume(GF.sound(), SoundComponent.DEFAULT_MUSIC_GROUP, GF.setting().get_float(SoundComponent.DEFAULT_MUSIC_GROUP, 1.0))
	SoundExtension.set_volume(GF.sound(), SoundComponent.DEFAULT_SFX_GROUP, GF.setting().get_float(SoundComponent.DEFAULT_SFX_GROUP, 1.0))
	SoundExtension.set_volume(GF.sound(), SoundComponent.DEFAULT_UI_GROUP, GF.setting().get_float(SoundComponent.DEFAULT_UI_GROUP, 1.0))

	_load_flags[LOAD_FLAG_KEYS[3]] = true


func _is_load_all() -> bool:
	for key in LOAD_FLAG_KEYS:
		if not _load_flags.get(key, false):
			return false

	return true
