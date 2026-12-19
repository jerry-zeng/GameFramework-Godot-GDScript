class_name GF
extends RefCounted
## 框架组件访问门面，带缓存。

static var _cache: Dictionary = {}
static var _archive: ArchiveSystem


static func get_component(component_class: GDScript) -> GameFrameworkComponent:
	if _cache.has(component_class):
		return _cache[component_class]

	var component := GameEntry.get_component(component_class)
	if component != null:
		_cache[component_class] = component
	return component


static func clear_cache() -> void:
	_cache.clear()
	_archive = null


static func base() -> BaseComponent:
	return get_component(BaseComponent) as BaseComponent


static func event() -> EventComponent:
	return get_component(EventComponent) as EventComponent


static func fsm() -> FsmComponent:
	return get_component(FsmComponent) as FsmComponent


static func procedure() -> ProcedureComponent:
	return get_component(ProcedureComponent) as ProcedureComponent


static func setting() -> SettingComponent:
	return get_component(SettingComponent) as SettingComponent


static func data_node() -> DataNodeComponent:
	return get_component(DataNodeComponent) as DataNodeComponent


static func object_pool() -> ObjectPoolComponent:
	return get_component(ObjectPoolComponent) as ObjectPoolComponent


static func web_request() -> WebRequestComponent:
	return get_component(WebRequestComponent) as WebRequestComponent


static func download() -> DownloadComponent:
	return get_component(DownloadComponent) as DownloadComponent


static func resource() -> ResourceComponent:
	return get_component(ResourceComponent) as ResourceComponent


static func localization() -> LocalizationComponent:
	return get_component(LocalizationComponent) as LocalizationComponent


static func scene() -> SceneComponent:
	return get_component(SceneComponent) as SceneComponent


static func entity() -> EntityComponent:
	return get_component(EntityComponent) as EntityComponent


static func ui() -> UIComponent:
	return get_component(UIComponent) as UIComponent


static func sound() -> SoundComponent:
	return get_component(SoundComponent) as SoundComponent


static func debugger() -> DebuggerComponent:
	return get_component(DebuggerComponent) as DebuggerComponent


## 存档系统，不是框架组件，首次访问时创建。
static func archive() -> ArchiveSystem:
	if _archive == null:
		var setting := ResourceLoader.load(ResourcesCollectionConstant.Resources_ArchiveSetting) as ArchiveSetting
		if setting == null:
			Log.fatal("[GF] 加载存档配置失败: %s" % ResourcesCollectionConstant.Resources_ArchiveSetting)
			return null

		_archive = ArchiveSystem.new(GameCatalogue, GameData, setting)

	return _archive
