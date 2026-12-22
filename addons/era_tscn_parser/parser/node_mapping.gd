class_name EraTscnNodeMapping
extends RefCounted
## .tscn 节点类型到 Era 链式入口的映射表。
## 
## 不在表里的类型一律当作不支持，解析整份拒绝。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var factory: String = EraTscnNodeMapping.factory_for(node)
## [/codeblock]

## 节点类型对应的 Era 工厂名。
const FACTORY_BY_CLASS := {
	"Control": "panels",
	"MarginContainer": "margin",
	"CenterContainer": "center",
	"PanelContainer": "box",
	"VBoxContainer": "vbox",
	"HBoxContainer": "hbox",
	"GridContainer": "grid",
	"ScrollContainer": "scroll",
	"TabContainer": "tabs",
	"Label": "cell",
	"RichTextLabel": "text",
	"Button": "btn",
	"TextureRect": "image",
	"HSeparator": "rule",
}

## 明确不支持的常见类型，报错时给一句替代建议。
const UNSUPPORTED_HINTS := {
	"Sprite2D": "Era 链式层没有精灵 builder，请改成 TextureRect 或手工处理",
	"ColorRect": "Era 链式层没有纯色块 builder，请改成 PanelContainer 或手工处理",
	"AnimationPlayer": "动画不属于 UI 结构，请移到脚本里",
	"Timer": "定时器不属于 UI 结构，请移到脚本里",
	"AudioStreamPlayer": "音频不属于 UI 结构，请移到脚本里",
}


## 这个节点类型对应的 Era 工厂名。
## 
## [param node]： 要查的节点。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var factory: String = EraTscnNodeMapping.factory_for(label_node)
## [/codeblock]
## 
## [color=red][i]✗Error: 不支持的节点类型返回空字符串。[/i][/color]
static func factory_for(node: Node) -> String:
	return str(FACTORY_BY_CLASS.get(node.get_class(), ""))


## 这个节点类型有没有对应的 Era 入口。
## 
## [param node]： 要查的节点。
static func is_supported(node: Node) -> bool:
	return not factory_for(node).is_empty()


## 不支持时给操作者看的原因。
## 
## [param node]： 要查的节点。
static func reason_for(node: Node) -> String:
	var node_class := node.get_class()
	if UNSUPPORTED_HINTS.has(node_class):
		return str(UNSUPPORTED_HINTS[node_class])
	return "Era 链式层没有对应的 builder，请改成受支持的节点类型或手工处理"
