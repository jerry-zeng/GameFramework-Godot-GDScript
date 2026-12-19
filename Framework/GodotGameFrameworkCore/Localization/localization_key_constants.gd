class_name LocalizationKeyConstants
extends RefCounted
## 本地化键常量。

const MONSTER_SURVIVER := "MonsterSurviver"
const MOVE_RULE := "MoveRule"
const START_GAME := "StartGame"

const MAIN_FORM_SCORE := "MainForm.Score"
const MAIN_FORM_TIMER := "MainForm.Timer"

const SETTING_FORM_EFFECT := "SettingForm.Effect"
const SETTING_FORM_MUSIC := "SettingForm.Music"
const SETTING_FORM_SETTING := "SettingForm.Setting"

## 全部本地化键（去重、升序）。
const ALL: Array[String] = [
	"MainForm.Score",
	"MainForm.Timer",
	"MonsterSurviver",
	"MoveRule",
	"SettingForm.Effect",
	"SettingForm.Music",
	"SettingForm.Setting",
	"StartGame",
]
