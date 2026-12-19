class_name GTween
extends RefCounted
## 基于 Godot Tween 的补间动画封装。
##
## C# 版是 Node2D / Control 两套重载的扩展方法，GDScript 没有重载，
## 这里统一接收 Node 并按属性名补间，Node2D 与 Control 都适用。

const PROP_SCALE := "scale"
const PROP_POSITION := "position"
const PROP_GLOBAL_POSITION := "global_position"
const PROP_ROTATION := "rotation"
const PROP_MODULATE := "modulate"


## 单向缩放到目标值。
static func do_scale(node: Node, target_scale: Vector2, duration: float = 1.0) -> Tween:
	var tween := node.create_tween()
	tween.set_trans(Tween.TRANS_EXPO)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(node, PROP_SCALE, target_scale, duration)
	return tween


## 脉冲效果：缩放到目标值再缩回来。
static func do_punch_scale(node: Node, punch_scale: Vector2, duration: float = 1.0) -> Tween:
	var tween := node.create_tween()
	var original_scale: Vector2 = node.get(PROP_SCALE)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, PROP_SCALE, punch_scale, duration / 2.0)
	tween.tween_property(node, PROP_SCALE, original_scale, duration / 2.0)
	return tween


## 移动到目标位置（本地坐标）。
static func do_local_move(node: Node, target_pos: Vector2, duration: float = 1.0) -> Tween:
	var tween := node.create_tween()
	tween.set_trans(Tween.TRANS_EXPO)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(node, PROP_POSITION, target_pos, duration)
	return tween


## 移动到目标位置（全局坐标）。
static func do_move(node: Node, target_pos: Vector2, duration: float = 1.0) -> Tween:
	var tween := node.create_tween()
	tween.set_trans(Tween.TRANS_EXPO)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(node, PROP_GLOBAL_POSITION, target_pos, duration)
	return tween


## 旋转到目标角度。
static func do_rotate(node: Node, target_rotation: float, duration: float = 1.0) -> Tween:
	var tween := node.create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(node, PROP_ROTATION, target_rotation, duration)
	return tween


## 颜色闪烁/渐变。
static func do_color(node: Node, target_color: Color, duration: float = 1.0) -> Tween:
	var tween := node.create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, PROP_MODULATE, target_color, duration)
	return tween


## 延时执行回调。
static func delay(node: Node, delay_seconds: float, callback: Callable = Callable()) -> Tween:
	var tween := node.create_tween()
	tween.tween_interval(delay_seconds)
	if callback.is_valid():
		tween.tween_callback(callback)
	return tween
