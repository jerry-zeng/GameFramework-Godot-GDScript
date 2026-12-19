class_name SceneHelperBase
extends Node
## 场景辅助器基类，抽象场景实例化与释放操作，便于替换实现。


## 实例化场景资源，返回场景实例，失败时返回 null。
func instantiate_scene(_scene_asset: Variant) -> Variant:
	push_error("Scene helper must override instantiate_scene.")
	return null


## 释放场景实例。
func release_scene(_scene_asset: Variant, _scene_instance: Variant) -> void:
	push_error("Scene helper must override release_scene.")
