class_name CharacterUtility
extends AbstractUtility
## 角色装配工具。
##
## 挂在 QFramework 的 Utility 层，按角色名册资源装配初始角色表。

const NAME: String = "CharacterUtility"
const ROSTER := preload("res://scripts/game/characters/character_roster.tres")


func get_utility_name() -> String:
	return NAME


func init() -> void:
	pass


## 按名册资源装配一份新的角色表。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.game_model.set_character_table(EraApp.character_utility.build_table())
## [/codeblock]
func build_table() -> CharacterTable:
	var table := CharacterTable.new()
	for prototype in ROSTER.characters:
		if prototype == null:
			continue
		table.add(prototype.spawn(prototype.id))
	return table
