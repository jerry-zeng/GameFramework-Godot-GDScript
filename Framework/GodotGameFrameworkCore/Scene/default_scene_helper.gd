class_name DefaultSceneHelper
extends SceneHelperBase
## 默认场景辅助器，基于 PackedScene 实例化与 Node 释放。


func instantiate_scene(scene_asset: Variant) -> Variant:
	var packed_scene := scene_asset as PackedScene
	if packed_scene == null:
		GFLog.warning("Scene asset is not a PackedScene: %s." % scene_asset)
		return null

	return packed_scene.instantiate()


func release_scene(_scene_asset: Variant, scene_instance: Variant) -> void:
	var node := scene_instance as Node
	if node != null:
		node.queue_free()
