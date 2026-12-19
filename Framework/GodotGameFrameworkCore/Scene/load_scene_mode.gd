class_name LoadSceneMode
extends RefCounted
## 场景加载方式。

enum Mode {
	## 卸载所有已加载场景后再加载。
	SINGLE,
	## 保留已加载场景。
	ADDITIVE,
}
