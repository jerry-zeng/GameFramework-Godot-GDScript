class_name ResourceMode
extends RefCounted
## 资源模式。

enum Mode {
	## 单机模式，所有资源打包在主包内。
	PACKAGE = 1,
	## 热更模式，使用自定义热更包。
	UPDATABLE = 2,
}
