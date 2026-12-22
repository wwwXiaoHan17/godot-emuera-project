extends Architecture
## Era 的 QFramework 架构。
##
## Autoload 短名是 EraApp。[br]
## QF 官方挂法：架构本身是 Autoload，短名 EraApp，类名为 XxxArchitecture。[br]
## 内容 / 测试统一从 [code]EraApp[/code] 取数：
## [codeblock]
## var game := EraApp.game_model
## var book := EraApp.character_utility.ensure(null)
## EraApp.game_model.set_character_book(book)
## [/codeblock]
## 注册 [GameModel] / [SaveUtility] / [CharacterUtility]，调试构建额外注册 [DebugSystem]。

## 类型化访问器：读态走这几个入口。
var game_model: GameModel:
	get:
		return get_model(GameModel.NAME) as GameModel

var save_utility: SaveUtility:
	get:
		return get_utility(SaveUtility.NAME) as SaveUtility

var character_utility: CharacterUtility:
	get:
		return get_utility(CharacterUtility.NAME) as CharacterUtility

## DEBUG 系统。只在调试构建注册，release 里为 null。
var debug_system: DebugSystem:
	get:
		return get_system(DebugSystem.NAME) as DebugSystem


## 注册架构需要的 Model、System 和 Utility。
##
## 由框架在 [code]EraApp[/code] 进入场景树后自动调用，业务代码不要自己调。[br]
## 注册 [GameModel] 以及 [SaveUtility] 与 [CharacterUtility]，调试构建额外注册 [DebugSystem]。
##
## [color=yellow][i]⚠︎Warning： 重复调用会换上新实例，已注册对象上的状态随之丢失。[/i][/color]
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## # 由 QF 架构在注册后自动调用，业务代码不需要手动调。
## [/codeblock]
func init() -> void:
	register_model(GameModel.new())
	register_utility(SaveUtility.new())
	register_utility(CharacterUtility.new())
	
	if OS.is_debug_build():
		register_system(DebugSystem.new())
