class_name DataNodeComponent
extends GameFrameworkComponent
## 数据结点组件。

var _data_node_manager: DataNodeManager


var root: DataNode:
    get:
        return _data_node_manager.root


func on_init() -> void:
    super.on_init()
    _data_node_manager = GameFrameworkEntry.get_module(DataNodeManager) as DataNodeManager
    if _data_node_manager == null:
        GFLog.fatal("Data node manager is invalid.")


func get_data(path: String, node: DataNode = null) -> Variant:
    return _data_node_manager.get_data(path, node)


func set_data(path: String, data: Variant, node: DataNode = null) -> void:
    _data_node_manager.set_data(path, data, node)


func get_data_node(path: String, node: DataNode = null) -> DataNode:
    return _data_node_manager.get_data_node(path, node)


func get_or_add_data_node(path: String, node: DataNode = null) -> DataNode:
    return _data_node_manager.get_or_add_data_node(path, node)


func remove_node(path: String, node: DataNode = null) -> void:
    _data_node_manager.remove_node(path, node)


func clear() -> void:
    _data_node_manager.clear()
