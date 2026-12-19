class_name Language
extends RefCounted
## 本地化语言。
##
## 枚举值与 C# 版一致并会写入设置存档，因此新增语言只能追加在末尾。

enum Value {
	UNSPECIFIED = 0,
	AFRIKAANS,
	ALBANIAN,
	ARABIC,
	BASQUE,
	BELARUSIAN,
	BULGARIAN,
	CATALAN,
	CHINESE_SIMPLIFIED,
	CHINESE_TRADITIONAL,
	CROATIAN,
	CZECH,
	DANISH,
	DUTCH,
	ENGLISH,
	ESTONIAN,
	FAROESE,
	FINNISH,
	FRENCH,
	GEORGIAN,
	GERMAN,
	GREEK,
	HEBREW,
	HUNGARIAN,
	ICELANDIC,
	INDONESIAN,
	ITALIAN,
	JAPANESE,
	KOREAN,
	LATVIAN,
	LITHUANIAN,
	MACEDONIAN,
	MALAYALAM,
	NORWEGIAN,
	PERSIAN,
	POLISH,
	PORTUGUESE_BRAZIL,
	PORTUGUESE_PORTUGAL,
	ROMANIAN,
	RUSSIAN,
	SERBO_CROATIAN,
	SERBIAN_CYRILLIC,
	SERBIAN_LATIN,
	SLOVAK,
	SLOVENIAN,
	SPANISH,
	SWEDISH,
	THAI,
	TURKISH,
	UKRAINIAN,
	VIETNAMESE,
}

## 与枚举值一一对应的名称，本地化文件名沿用这些名称。
const NAMES: Array[String] = [
	"Unspecified",
	"Afrikaans",
	"Albanian",
	"Arabic",
	"Basque",
	"Belarusian",
	"Bulgarian",
	"Catalan",
	"ChineseSimplified",
	"ChineseTraditional",
	"Croatian",
	"Czech",
	"Danish",
	"Dutch",
	"English",
	"Estonian",
	"Faroese",
	"Finnish",
	"French",
	"Georgian",
	"German",
	"Greek",
	"Hebrew",
	"Hungarian",
	"Icelandic",
	"Indonesian",
	"Italian",
	"Japanese",
	"Korean",
	"Latvian",
	"Lithuanian",
	"Macedonian",
	"Malayalam",
	"Norwegian",
	"Persian",
	"Polish",
	"PortugueseBrazil",
	"PortuguesePortugal",
	"Romanian",
	"Russian",
	"SerboCroatian",
	"SerbianCyrillic",
	"SerbianLatin",
	"Slovak",
	"Slovenian",
	"Spanish",
	"Swedish",
	"Thai",
	"Turkish",
	"Ukrainian",
	"Vietnamese",
]

const LOCALES: Array[String] = [
	"en",
	"af",
	"sq",
	"ar",
	"eu",
	"be",
	"bg",
	"ca",
	"zh_CN",
	"zh_TW",
	"hr",
	"cs",
	"da",
	"nl",
	"en",
	"et",
	"fo",
	"fi",
	"fr",
	"ka",
	"de",
	"el",
	"he",
	"hu",
	"is",
	"id",
	"it",
	"ja",
	"ko",
	"lv",
	"lt",
	"mk",
	"ml",
	"no",
	"fa",
	"pl",
	"pt_BR",
	"pt_PT",
	"ro",
	"ru",
	"sr",
	"sr",
	"sr",
	"sk",
	"sl",
	"es",
	"sv",
	"th",
	"tr",
	"uk",
	"vi",
]

## 语言代码到语言值的映射，区域代码另由 from_locale 处理。
const LOCALE_LANGUAGES: Dictionary = {
	"af": Value.AFRIKAANS,
	"sq": Value.ALBANIAN,
	"ar": Value.ARABIC,
	"eu": Value.BASQUE,
	"be": Value.BELARUSIAN,
	"bg": Value.BULGARIAN,
	"ca": Value.CATALAN,
	"hr": Value.CROATIAN,
	"sh": Value.CROATIAN,
	"cs": Value.CZECH,
	"da": Value.DANISH,
	"nl": Value.DUTCH,
	"en": Value.ENGLISH,
	"et": Value.ESTONIAN,
	"fo": Value.FAROESE,
	"fi": Value.FINNISH,
	"fr": Value.FRENCH,
	"ka": Value.GEORGIAN,
	"de": Value.GERMAN,
	"el": Value.GREEK,
	"he": Value.HEBREW,
	"hu": Value.HUNGARIAN,
	"is": Value.ICELANDIC,
	"id": Value.INDONESIAN,
	"it": Value.ITALIAN,
	"ja": Value.JAPANESE,
	"ko": Value.KOREAN,
	"lv": Value.LATVIAN,
	"lt": Value.LITHUANIAN,
	"mk": Value.MACEDONIAN,
	"ml": Value.MALAYALAM,
	"no": Value.NORWEGIAN,
	"fa": Value.PERSIAN,
	"pl": Value.POLISH,
	"ro": Value.ROMANIAN,
	"ru": Value.RUSSIAN,
	"sr": Value.SERBO_CROATIAN,
	"sk": Value.SLOVAK,
	"sl": Value.SLOVENIAN,
	"es": Value.SPANISH,
	"sv": Value.SWEDISH,
	"th": Value.THAI,
	"tr": Value.TURKISH,
	"uk": Value.UKRAINIAN,
	"vi": Value.VIETNAMESE,
}


## 获取语言名称，值非法时返回空字符串。
static func get_language_name(value: int) -> String:
	if value < 0 or value >= NAMES.size():
		return ""
	return NAMES[value]


## 按名称查找语言，找不到时返回 UNSPECIFIED。
static func from_language_name(value: String) -> int:
	for i in NAMES.size():
		if NAMES[i] == value:
			return i
	return Value.UNSPECIFIED


## 获取语言对应的 Godot locale，未映射的语言回退到英语。
static func get_locale(value: int) -> String:
	if value < 0 or value >= LOCALES.size():
		return "en"
	return LOCALES[value]


## 按 Godot locale 查找语言，未映射的语言回退到英语。
static func from_locale(locale: String) -> int:
	if locale.is_empty():
		return Value.ENGLISH

	var separator := locale.find("_")
	if separator < 0:
		separator = locale.find("-")

	var language_code := locale.substr(0, separator) if separator > 0 else locale
	var region_code := locale.substr(separator + 1) if separator >= 0 and locale.length() > separator + 1 else ""

	match language_code.to_lower():
		"zh":
			match region_code.to_lower():
				"tw", "hant", "hk", "mo":
					return Value.CHINESE_TRADITIONAL
				_:
					return Value.CHINESE_SIMPLIFIED
		"pt":
			return Value.PORTUGUESE_BRAZIL if region_code.to_lower() == "br" else Value.PORTUGUESE_PORTUGAL

	return LOCALE_LANGUAGES.get(language_code.to_lower(), Value.ENGLISH)
