class_name GameModel
extends AbstractModel
## 游戏数据模型。
##
## 挂在 QFramework 的 Model 层，保存天数、全局标记、角色表和当前交互对象。[br]
## 角色规则与角色操作统一由 [CharacterSystem] 处理，天数与全局标记通过对应 Command 修改。

const NAME: String = "GameModel"

var day: int = 1
var flags: Dictionary[StringName, int] = {}
var character_table: CharacterTable = CharacterTable.new()
var current_target: Character

## 玩家主角编号，实时读角色表。
var protagonist_id: StringName:
	get:
		return character_table.protagonist_id if character_table != null else &""

var day_changed: EasyEvent = EasyEvent.new()
var flags_changed: EasyEvent = EasyEvent.new()
var character_table_changed: EasyEvent = EasyEvent.new()
var target_changed: EasyEvent = EasyEvent.new()


func get_model_name() -> String:
	return NAME


func init() -> void:
	pass


### 设置天数并发出通知。
###
### [param value]： 新的天数。
###
### [color=skyblue]✪ExampleCode：[/color]
### [codeblock]
### game_model.set_day(3)
### [/codeblock]
#func _set_day(value: int) -> void:
#	day = value
#	day_changed.trigger(day)


### 增加天数。
###
### [param count]： 增加的天数，默认 1。
###
### [color=skyblue]✪ExampleCode：[/color]
### [codeblock]
### game_model.add_day()
### [/codeblock]
#func _add_day(count: int = 1) -> void:
#	_set_day(day + count)


### 写全局整数标记并发出通知。
###
### [param key]： 标记名。
###
### [param value]： 整数值。
###
### [color=skyblue]✪ExampleCode：[/color]
### [codeblock]
### game_model.set_flag(&"quest_started", 1)
### [/codeblock]
#func _set_flag(key: StringName, value: int) -> void:
#	flags[key] = value
#	flags_changed.trigger(key)


### 读取全局整数标记。
###
### [param key]： 标记名。
###
### [param default]： 未设置时的回退值。
###
### [color=skyblue]✪ExampleCode：[/color]
### [codeblock]
### print(game_model.get_flag(&"quest_started"))
### [/codeblock]
#func _get_flag(key: StringName, default: int = 0) -> int:
#	return int(flags.get(key, default))


### 删除全局标记并发出通知。
###
### [param key]： 标记名。
###
### [color=skyblue]✪ExampleCode：[/color]
### [codeblock]
### game_model.remove_flag(&"quest_started")
### [/codeblock]
#func _remove_flag(key: StringName) -> void:
#	flags.erase(key)
#	flags_changed.trigger(key)
