class_name ButtonTr
extends Button
## 按钮文本本地化，语言切换时自动刷新文本。

@export var string_key: String = ""


func _ready() -> void:
	GF.event().subscribe(OnLanagueChangeEventArgs.ID, _on_language_changed)


func _exit_tree() -> void:
	GF.event().unsubscribe(OnLanagueChangeEventArgs.ID, _on_language_changed)


func set_localization_value() -> void:
	text = GF.localization().get_string(string_key)


func _on_language_changed(_sender: Variant, _e: GameEventArgs) -> void:
	set_localization_value()
