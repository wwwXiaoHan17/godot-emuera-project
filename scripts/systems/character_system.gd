class_name CharacterSystem extends AbstractSystem
## 角色系统。
##
## 挂在 QFramework 的 System 层，提供角色只读查询、名册离线装配和口上演出的统一调度。[br]
## 角色数据保存在 [GameModel] 中，修改 [GameModel] 字段由对应 Command 执行；口上演出方法供 Command 调用，界面 Node 不直接调用。

const NAME: String = "CharacterSystem"
const ROSTER: CharacterRoster = preload("res://scripts/game/characters/character_roster.tres")


func get_system_name() -> String:
	return NAME


func init() -> void:
	pass


## 取当前挂载的角色表，只读不修改数据。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var table := character_system.get_character_table()
## [/codeblock]
func get_character_table() -> CharacterTable:
	var game_model := get_model(GameModel.NAME) as GameModel
	if game_model == null:
		return null
	return game_model.character_table


## 按名册资源离线复制一份新的角色表，不修改 [GameModel] 中当前挂载的数据。
##
## [param roster]： 角色原型名册，不传时使用内置名册。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var table := character_system.build_table()
## [/codeblock]
func build_table(roster: CharacterRoster = null) -> CharacterTable:
	var table := CharacterTable.new()
	var source_roster := roster if roster != null else ROSTER
	if source_roster == null:
		return table
	for prototype in source_roster.characters:
		if prototype == null:
			continue
		table.add(prototype.spawn(prototype.id))
	return table


## 按编号查找当前角色表中的角色，查无或角色表为空时返回 null。
##
## [param id]： 角色编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var asuna := character_system.find(&"Asuna")
## [/codeblock]
func find(id: StringName) -> Character:
	var character_table := get_character_table()
	if character_table == null:
		return null
	return character_table.find(id)


## 取当前主角角色，按角色表的 [member CharacterTable.protagonist_id] 实时查找。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var protagonist := character_system.get_protagonist()
## [/codeblock]
func get_protagonist() -> Character:
	var character_table := get_character_table()
	if character_table == null:
		return null
	return character_table.find(character_table.protagonist_id)


## 取当前交互目标，对应 Emuera 的 TARGET，可为 null。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var current := character_system.get_target()
## [/codeblock]
func get_target() -> Character:
	var game_model := get_model(GameModel.NAME) as GameModel
	if game_model == null:
		return null
	return game_model.current_target


## 执行指定角色的早上口上，演出期间临时将交互目标切到该角色，结束后恢复原目标。
##
## [param id]： 说话角色的编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await character_system.play_kojo_morning(&"Asuna")
## [/codeblock]
##
## [color=#98FB98][i]ⓘNotice：本方法供 Command 调用，临时切换目标属于演出内部步骤，外部持久修改目标请使用 SetTargetCommand。[/i][/color]
##
## [color=yellow][i]⚠︎Warning： 本方法是协程，口上内部可能等待玩家输入，调用时请使用 await。[/i][/color]
func play_kojo_morning(id: StringName) -> void:
	var character := find(id)
	var kojo: AbstractKojoComponent = null
	if character == null:
		push_warning("CharacterSystem.play_kojo_morning：角色「%s」不存在" % id)
		return
	kojo = character.get_component(AbstractKojoComponent) as AbstractKojoComponent
	if kojo == null:
		push_warning("CharacterSystem.play_kojo_morning：角色「%s」没有口上组件" % id)
		return
	await _run_with_target(character, kojo.kojo_function_morning)


## 执行指定角色的对话口上，演出期间临时将交互目标切到该角色，结束后恢复原目标。
##
## [param id]： 说话角色的编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await character_system.play_kojo_talk(&"Asuna")
## [/codeblock]
##
## [color=#98FB98][i]ⓘNotice：本方法供 Command 调用，临时切换目标属于演出内部步骤，外部持久修改目标请使用 SetTargetCommand。[/i][/color]
##
## [color=yellow][i]⚠︎Warning： 本方法是协程，口上内部可能等待玩家输入，调用时请使用 await。[/i][/color]
func play_kojo_talk(id: StringName) -> void:
	var character := find(id)
	var kojo: AbstractKojoComponent = null
	if character == null:
		push_warning("CharacterSystem.play_kojo_talk：角色「%s」不存在" % id)
		return
	kojo = character.get_component(AbstractKojoComponent) as AbstractKojoComponent
	if kojo == null:
		push_warning("CharacterSystem.play_kojo_talk：角色「%s」没有口上组件" % id)
		return
	await _run_with_target(character, kojo.kojo_function_talk)


func _run_with_target(character: Character, action: Callable) -> void:
	var game_model := get_model(GameModel.NAME) as GameModel
	var previous_target := get_target()
	if game_model != null and game_model.current_target != character:
		game_model.current_target = character
		game_model.target_changed.trigger(game_model.current_target)
	await action.call()
	if game_model != null and game_model.current_target != previous_target:
		game_model.current_target = previous_target
		game_model.target_changed.trigger(game_model.current_target)
