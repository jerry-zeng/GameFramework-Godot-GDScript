class_name GameEntry
extends GodotComponent
## 游戏框架入口组件，持有全部框架组件并驱动核心层轮询。

enum ShutdownType {
    NONE,
    RESTART,
    QUIT,
}

static var _components: Array[GameFrameworkComponent] = []
static var _base_component: BaseComponent
static var _shutdown := false

var _procedure_started := false


func on_init() -> void:
    # 重启后场景重载，需要重置静态状态。
    _shutdown = false
    GF.clear_cache()


func on_update(delta: float) -> void:
    if _shutdown:
        return

    if not _procedure_started:
        var procedure_component := get_component(ProcedureComponent) as ProcedureComponent
        if procedure_component != null:
            procedure_component.start_procedure()
            _procedure_started = true

    var elapse_seconds := delta
    var real_elapse_seconds := delta / Engine.time_scale if Engine.time_scale > 0.0 else 0.0
    GameFrameworkEntry.update(elapse_seconds, real_elapse_seconds)


static func get_component(component_class: GDScript) -> GameFrameworkComponent:
    for component in _components:
        if component.get_script() == component_class:
            return component
    return null


static func register_component(component: GameFrameworkComponent) -> void:
    if component == null:
        push_error("[GGF] Game Framework component is invalid.")
        return

    var component_class: Variant = component.get_script()
    for existing in _components:
        if existing.get_script() == component_class:
            push_error("[GGF] Game Framework component type '%s' is already exist." % component_class)
            return

    _components.append(component)

    if component is BaseComponent:
        _base_component = component


static func shutdown(shutdown_type: ShutdownType) -> void:
    print("[GGF] Shutdown Game Framework (%s)..." % ShutdownType.keys()[shutdown_type])

    if _base_component != null:
        _base_component.shutdown_framework()
        _base_component = null
    _components.clear()

    _shutdown = true
    if shutdown_type == ShutdownType.NONE:
        return

    var scene_tree := Engine.get_main_loop() as SceneTree
    if shutdown_type == ShutdownType.RESTART:
        scene_tree.reload_current_scene()
    elif shutdown_type == ShutdownType.QUIT:
        scene_tree.quit()
