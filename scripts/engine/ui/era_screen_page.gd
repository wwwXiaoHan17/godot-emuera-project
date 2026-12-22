class_name EraScreenPage
extends Control
## 挂载式页面。
##
## 属于 UI 页面层，其他整块特殊页面继承它。
##
## 特殊页面比如角色创建这类整块画面，会做成普通的 [code].tscn[/code]。[br]
## 引擎用 [code]Era.show_screen()[/code] 把它插进壳的页面槽，不换场景。
##
## 页面做好后发出 [signal finished]，把数据交回内容脚本，例如：
## [codeblock]
## finished.emit({"display_name": "小灯", "age": 18})
## [/codeblock]

## 页面完成时发出，[param result] 由页面决定，通常是 Dictionary。
signal finished(result)


## 页面进入场景树之前由 [method Era.show_screen] 调用，页面只使用这里传入的数据。
##
## [param _data]： [method Era.show_screen] 交过来的数据字典。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## func configure(data: Dictionary) -> void:
##     $Title.text = str(data.get("title", ""))
## [/codeblock]
func configure(_data: Dictionary) -> void:
	pass
