class_name GameState
extends Resource
## GameState, 游戏状态（存档快照类型）
##
## 运行时状态已迁入 [GameModel]（QFramework Model 层）；本 Resource 降级为
## **存档快照载体**：[method GameModel.to_snapshot] 取数、
## [method GameModel.apply_snapshot] 回灌。字段同名、零新增
## （JSON schema 不变，[SaveManager] 存档口径不受影响）。
## 角色自己的数据在 [Character] 的组件里；事件里拿人用入参 context：
## [codeblock]
## var 女儿 := EraArchitecture.instance.game_model.find_character(&"daughter")
## var 生命 := 女儿.get_component(LifeComponent) as LifeComponent
## 生命.hurt(10)
## [/codeblock]

## 多角色：角色表（id → Character）；所有角色数据都从这里取。
@export var character_book: CharacterBook = CharacterBook.new()

## 游戏天数；从 1 开始。随 [SaveManager] 存档往返。
@export var day: int = 1

## 全局非角色变量容器（对标 Emuera 的 FLAG）：键为英文变量名，值为整数，随存档往返。
## 角色侧标记用 [FlagTableComponent]，不放在这里。
## [codeblock]
## var game := EraArchitecture.instance.game_model as GameModel
## game.set_flag(&"gold", 100)
## [/codeblock]
@export var flags: Dictionary[StringName, int] = {}
