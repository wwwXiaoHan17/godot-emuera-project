@abstract class_name AbstractEraEvent extends RefCounted
## 事件内容基类。
##
## 每个事件脚本继承本类并实现 [method run]，基本写法如下:
## [codeblock]
## class_name DayStartEvent extends AbstractEraEvent
##
## func run() -> GDScript:
##     var game := EraApp.game_model
##     Era.show(Era.text("第 %d 天" % game.day))
##     return TitleEvent   # 接着跑标题事件
##     return null         # 结束流程
## [/codeblock]
## 返回值只有两种：下一个事件的类，或者 [code]null[/code]。[br]
## 这里什么逻辑都不放，只规定形状。数据从 [GameModel] 或角色组件取，引擎不再打包上下文。

## 事件执行入口，返回下一个事件的类或 [code]null[/code]。
##
## 返回下一个事件的类时引擎接着跑它，返回 [code]null[/code] 结束流程。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## class_name MorningEvent extends AbstractEraEvent
##
## func run() -> GDScript:
##     Era.show(Era.text("早上好"))
##     return null
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 返回别的类型会 push_error 并结束流程。[/i][/color]
@abstract func run() -> GDScript
