class_name CharacterUtility
extends AbstractUtility
## 角色装配工具。
##
## 属于 QFramework Utility 层。[br]
## 角色表资源 [EraCharacterRoster] 是角色的登记处，在编辑器里拖拽维护。[br]
## 装配后保证任何一屏都能按 id 拿到角色。[br]
## 注册名是 [code]CharacterUtility.NAME[/code]，经 [code]EraApp.character_utility[/code] 取用。


## QF Utility 注册名。
const NAME: String = "CharacterUtility"

## 角色表资源，装着所有要进游戏的角色原型。
const ROSTER := preload("res://game/characters/era_character_roster.tres")


## 取 QF 注册名，固定返回 [constant NAME]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var utility := EraApp.character_utility
## var name := utility.get_utility_name()
## [/codeblock]
func get_utility_name() -> String:
	return NAME


## 初始化工具。
##
## 由框架在注册后自动调用，这里没有要准备的东西。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## # 由 QF 架构在注册后自动调用，业务代码不需要手动调。
## [/codeblock]
func init() -> void:
	pass

## 确保角色表里有角色表资源登记的角色，返回装配好的角色表。
##
## [param book]： 要装配的角色表，传 [code]null[/code] 时新建一本。
##
## 资源里有、表里没有的角色，从原型 [method Character.spawn] 复制一份装进表。[br]
## 已存在的角色不碰，也不把 [code]protagonist_id[/code] 打回去，主角换绑由内容层决定。[br]
## 新建的书会把主角设成 [code]player[/code]，传进来的书不改主角。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var book: CharacterBook = EraApp.character_utility.ensure(null)
## EraApp.game_model.set_character_book(book)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 新建的角色表要调用方写回 [method GameModel.set_character_book]，否则装配结果不会生效。[br]角色表资源里的空条目只 push_warning 并跳过。[/i][/color]
func ensure(book: CharacterBook) -> CharacterBook:
	var target := book if book != null else CharacterBook.new()
	if book == null:
		# 只有新建的书才设默认主角（CharacterBook.new() 本身也默认 player，这里显式声明意图）。
		target.protagonist_id = &"player"

	for prototype in ROSTER.characters:
		if prototype == null:
			push_warning("CharacterUtility：角色表资源里有空条目，已跳过")
			continue
		if target.find(prototype.registry_str) != null:
			continue
		target.add(prototype.spawn(prototype.registry_str))

	return target
