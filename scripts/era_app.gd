class_name EraAppArchitecture
extends Architecture
## EraAppArchitecture, Era 的 QFramework 架构（Autoload 短名 EraApp）
##
## QF 官方挂法：架构本身是 Autoload（短名 EraApp），类名 XxxArchitecture。
## 内容 / 测试统一从 [code]EraApp[/code] 取数：
## [codeblock]
## var game := EraApp.game_model
## var kojo := EraApp.kojo_system
## await EraApp.send_command(SetDayCommand.new(3))
## [/codeblock]
## 注册 [GameModel] / [KojoSystem] / [SaveUtility] / [CharacterUtility]。

## 类型化访问器：读态走这两个入口。
var game_model: GameModel:
	get:
		return get_model(GameModel.NAME) as GameModel

var kojo_system: KojoSystem:
	get:
		return get_system(KojoSystem.NAME) as KojoSystem


func init() -> void:
	register_model(GameModel.new())
	register_system(KojoSystem.new())
	register_utility(SaveUtility.new())
	register_utility(CharacterUtility.new())
