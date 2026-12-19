class_name StringExtension
extends RefCounted
## 字符串工具。


## 给文本包裹 BBCode 颜色标签，color 不带 # 时自动补上。
static func color_string(value: Variant, color: Variant) -> String:
	var html: String = color.to_html() if color is Color else str(color)
	if not html.contains("#"):
		html = "#" + html
	return "[color=%s]%s[/color]" % [html, value]


## 按行切分文本，兼容 \r\n 换行。
static func split_lines(text: String) -> PackedStringArray:
	var lines := PackedStringArray()
	for line in text.split("\n"):
		lines.append(line.trim_suffix("\r"))
	return lines


static func format_bytes(bytes: int) -> String:
	if bytes < 1024:
		return "%dB" % bytes
	if bytes < 1024 * 1024:
		return "%.1fKB" % (bytes / 1024.0)
	if bytes < 1024 * 1024 * 1024:
		return "%.1fMB" % (bytes / (1024.0 * 1024))
	return "%.2fGB" % (bytes / (1024.0 * 1024 * 1024))
