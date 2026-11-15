class_name CharacterUtility
extends AbstractUtility
## CharacterUtility, 角色装配工具（QFramework Utility 层）
##
## 原 [CharacterSetup.ensure] 的实现迁入（语义不变）：角色表里没有的角色从
## [code].tres[/code] 原型 spawn 出来，保证任何一屏都能按 id 拿到角色。
## 注册名 [code]"Character"[/code]，经 [code]EraArchitecture.instance.get_utility(CharacterUtility.NAME)[/code] 取用；
## [CharacterSetup] 保留为静态兼容壳转发到这里。

const PLAYER_PROTO := preload("res://scripts/content/characters/prototypes/玩家.tres")
const DAUGHTER_PROTO := preload("res://scripts/content/characters/prototypes/女儿.tres")
const MAID_PROTO := preload("res://scripts/content/characters/prototypes/女仆.tres")


## QF Utility 注册名。
const NAME: String = "CharacterUtility"


func get_utility_name() -> String:
	return NAME


func init() -> void:
	pass


## 确保角色表里有玩家/女儿/女仆；返回同一个角色表（新建时由调用方写回
## [code]GameModel.set_character_book[/code]，即 new_game 里的 [code]Era.set_character_book[/code]）。
## 已存在的书不碰 protagonist_id：主角换绑由内容层决定，装配工具不把默认值打回去。
func ensure(book: CharacterBook) -> CharacterBook:
	var target := book if book != null else CharacterBook.new()
	if book == null:
		# 只有新建的书才设默认主角（CharacterBook.new() 本身也默认 player，这里显式声明意图）。
		target.protagonist_id = &"player"
	if target.find(&"player") == null:
		target.add(PLAYER_PROTO.spawn(&"player"))
	if target.find(&"daughter") == null:
		target.add(DAUGHTER_PROTO.spawn(&"daughter"))
	if target.find(&"maid") == null:
		target.add(MAID_PROTO.spawn(&"maid"))
	return target
