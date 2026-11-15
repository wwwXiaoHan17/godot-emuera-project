class_name GameSnapshot
extends RefCounted
## GameSnapshot, 存档快照（DTO）
##
## 运行时状态的真源是 [GameModel]（QFramework Model 层）；本类只是存档载体：
## [method GameModel.to_snapshot] 取数、[method GameModel.apply_snapshot] 回灌。
## JSON schema 不变（[SaveUtility] 负责序列化）。
## [br][br]
## 角色自己的数据在 [Character] 的组件里；读人用 [code]EraApp.game_model.find_character()[/code]：
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## var 生命 := 女儿.get_component(LifeComponent) as LifeComponent
## 生命.hurt(10)
## [/codeblock]

## 多角色：角色表（id → Character）；所有角色数据都从这里取。
var character_book: CharacterBook = CharacterBook.new()

## 游戏天数；从 1 开始。
var day: int = 1

## 全局非角色变量容器（对标 Emuera 的 FLAG）：键为英文变量名，值为整数。
var flags: Dictionary[StringName, int] = {}
