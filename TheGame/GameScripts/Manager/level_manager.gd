class_name LevelManager
extends SingletonNode
## 关卡管理器，负责加载关卡场景、生成怪物波次与退出关卡。

var cat: CatEntity
var wave_index: int = 0
var level: String = ""

var _main_form: MainForm
var _level_config: LevelConfig
var _scene: Node
var _line_2d: Line2D


static func get_instance() -> LevelManager:
	return SingletonNode.get_or_create(LevelManager) as LevelManager


var timer: int:
	get:
		return 15 * mini(_level_config.waves.size(), 1)


func start_level(p_level: String) -> void:
	var loading: Variant = await UIExtension.open_loading_ui_form_async(GF.ui())

	_level_config = _find_level_config(p_level)
	_scene = await GF.scene().load_scene_async(_level_config.map)

	var spawn_point := _scene.get_node("SpawnPoint") as Node2D
	_line_2d = _scene.get_node("Line2D") as Line2D

	cat = await EntityExtension.show_entity_async_by_id(GF.entity(), EntityId.CAT) as CatEntity
	cat.global_position = spawn_point.global_position

	start_wave()
	level = p_level

	_main_form = await UIExtension.open_ui_form_async_by_id(GF.ui(), UIFormId.MAIN_FORM) as MainForm

	GF.data_node().set_data("MainForm", _main_form.serial_id)
	GF.data_node().set_data("Scene", _level_config.map)

	# 加载完成时显式收掉加载遮罩，遮罩全程覆盖场景/实体/主界面加载
	if loading != null:
		loading.close_loading()


func start_wave(p_wave_index: int = 0) -> void:
	wave_index = mini(p_wave_index, _level_config.waves.size() - 1)

	# C# 版为 Random.Next(5, min(5, 波次数 - 1))，上界不大于 5，实际恒为 5。
	var points_count := 5
	var wave := _level_config.waves[wave_index]

	for i in points_count:
		var point := _line_2d.points[randi() % _line_2d.points.size()]
		for j in wave.num:
			var enemy := await EntityExtension.show_entity_async_by_id(GF.entity(), EntityId.ANGER) as AngerEntity
			if enemy == null:
				continue
			enemy.global_position = point
			enemy.set_target(cat)


func next_wave() -> void:
	wave_index += 1
	start_wave(wave_index)


func exit_game() -> void:
	GF.ui().close_ui_form(_main_form)
	UIExtension.open_ui_form_by_id(GF.ui(), UIFormId.MENU_FORM)
	GF.entity().hide_all_loaded_entities()
	NodePool.release_all()
	GF.scene().unload_scene(_level_config.map)


func _find_level_config(p_level: String) -> LevelConfig:
	var table := ConfigSystem.get_tables().tb_level_config
	if table != null:
		for config: LevelConfig in table.data_list:
			if config.level == p_level:
				return config

	Log.error("[LevelManager] 找不到关卡配置: %s" % p_level)
	return null
