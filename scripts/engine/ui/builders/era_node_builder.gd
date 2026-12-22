@abstract class_name AbstractEraNodeBuilder extends AbstractViewBuilder
## Era 链式 builder 基类。
## 
## [method build] 直接返回 Godot 节点，不经过数据字典。[br]
## 容器 builder 用 [method _build_child_nodes] 递归建子树，叶子 builder 直接造自己的行部件。
## 
## [b]on_build 与属性回调[/b]：每个 builder 在自己的 [method build] 结尾对自己的产物节点调[br]
## [method AbstractViewBuilder.apply_properties]，任何层级都生效。[br]
## 回调执行时节点可能还没进场景树，所以回调里只改纯属性或保存节点引用，[br]
## 不要读主题、字体和子节点。

## 是否已被消费。经 [code]Era.show / Era.screen / Era.flet[/code] 提交，[br]
## 或作为孩子挂进父 builder，都算消费。从未消费的 builder 在删除时推一条警告。
var _consumed := false

## 孩子是否自己指定过横向尺寸行为。容器用它决定要不要套自己的默认值。
var _expand_set := false


## 这一份 builder 是否已经被消费。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var builder := Era.text("你好")
## Era.show(builder)
## var used: bool = builder.is_consumed()
## [/codeblock]
func is_consumed() -> bool:
	return _consumed


## 消费标记，递归孩子也算。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## builder._mark_consumed()
## [/codeblock]
func _mark_consumed() -> void:
	_consumed = true
	for child in child_builders:
		if child != null and child.has_method("_mark_consumed"):
			child._mark_consumed()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and not _consumed:
		push_warning("Era：有 builder 从未提交就被丢弃——Era.text/btn/… 只是描述，要用 Era.show/screen/flet 提交")


## 把一份或一组 builder 挂成自己的孩子。
## 
## [param children]： 单个 builder，或 builder 数组，收法与 [method Era.screen] 相同。[br]
## 数组元素逐个挂入，[code]null[/code] 跳过。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var grid := Era.grid(2)
## grid.child(Era.btn("确定", 1))
## grid.child([Era.toggle("选项", 2), Era.cell("说明")])
## Era.show(grid)
## [/codeblock]
func child(children):
	if children == null:
		return self
	if children is Array:
		for one in children:
			child(one)
		return self
	if children is Object and children.has_method("_mark_consumed"):
		children._mark_consumed()
	return super(children)


## 把每个孩子造成节点并挂进 [param parent]，返回按建造顺序的节点数组。
## 
## [param parent]： 接收孩子的容器节点。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var box := HBoxContainer.new()
## _build_child_nodes(box)
## [/codeblock]
func _build_child_nodes(parent: Node) -> Array[Node]:
	var nodes: Array[Node] = []
	for index in child_builders.size():
		var child_builder: Variant = child_builders[index]
		if child_builder == null:
			push_warning("Era：容器里有空的 builder 孩子，已跳过")
			continue
		var node: Variant = child_builder.build()
		if node == null:
			continue
		parent.add_child(node)
		nodes.append(node)
	return nodes


## 横向尺寸行为，直接用 Godot 的 [enum Control.SizeFlags]。
## 
## [param flags]： [code]Control.SIZE_EXPAND_FILL[/code]、[code]Control.SIZE_SHRINK_BEGIN[/code] 等。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.box().h_size(Control.SIZE_EXPAND_FILL)
## [/codeblock]
func h_size(flags: int):
	property_setters.append(func(v: Control): v.size_flags_horizontal = flags)
	return self


## 纵向尺寸行为，直接用 Godot 的 [enum Control.SizeFlags]。
## 
## [param flags]： [code]Control.SIZE_EXPAND_FILL[/code]、[code]Control.SIZE_SHRINK_BEGIN[/code] 等。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.box().v_size(Control.SIZE_EXPAND_FILL)
## [/codeblock]
func v_size(flags: int):
	property_setters.append(func(v: Control): v.size_flags_vertical = flags)
	return self


## 最大尺寸，[param width] 或 [param height] 传 [code]-1[/code] 表示不限制。
## 
## [param width]： 最大宽度。
## 
## [param height]： 最大高度。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.cell("很长的一段话").max_size(390, -1)
## [/codeblock]
func max_size(width: float, height: float):
	property_setters.append(func(v: Control): v.custom_maximum_size = Vector2(width, height))
	return self


## 锚点，四个值都是 0 到 1 的比例。
## 
## [param left]： 左锚点。
## 
## [param top]： 上锚点。
## 
## [param right]： 右锚点。
## 
## [param bottom]： 下锚点。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.panels().anchors(0.0, 0.0, 0.5, 1.0)
## [/codeblock]
func anchors(left: float, top: float, right: float, bottom: float):
	property_setters.append(func(v: Control):
		v.anchor_left = left
		v.anchor_top = top
		v.anchor_right = right
		v.anchor_bottom = bottom
	)
	return self


## 偏移量，配合 [method anchors] 使用。
## 
## [param left]： 左偏移。
## 
## [param top]： 上偏移。
## 
## [param right]： 右偏移。
## 
## [param bottom]： 下偏移。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.panels().anchors(0.0, 0.0, 0.5, 1.0).offsets(0.0, 0.0, 960.0, 0.0)
## [/codeblock]
func offsets(left: float, top: float, right: float, bottom: float):
	property_setters.append(func(v: Control):
		v.offset_left = left
		v.offset_top = top
		v.offset_right = right
		v.offset_bottom = bottom
	)
	return self
