class_name EraTscnToEra
extends RefCounted
## 把 .tscn 场景反向生成为 Era 链式 UI 代码。
## 
## 场景里出现映射表以外的节点类型时整份拒绝生成，并把每处问题记进 [member Result.errors]。[br]
## 属性值等于 Godot 默认值时跳过，不生成对应的链式调用。

const MAPPING := preload("res://addons/era_tscn_parser/parser/node_mapping.gd")
const INDENT := "\t"

## 输出形式。
enum Output {
	BUILD_FUNCTION,
	CHAIN_ONLY,
}

## 有些 builder 会给产物设一个和 Control 默认不同的尺寸标志，比对时要以产物为准。
## 
## 不写进这张表的工厂按 [Control] 自己的默认值算。[br]
## 键是工厂名，值里 h 是 size_flags_horizontal、v 是 size_flags_vertical。
const FACTORY_FLAG_DEFAULTS := {
	"hbox": {"h": 0, "v": 1},
	"image": {"h": 0, "v": 0},
	"panel": {"h": 0},
}


## 一次解析的结果。
class Result:
	## 是否成功。失败时代码为空。
	var ok := false
	## 生成的代码。
	var code := ""
	## 失败原因，每条是 {path, type, reason}。
	var errors: Array[Dictionary] = []
	## 推导出来的构建函数名。
	var function_name := ""


## 解析一个场景并生成 Era 链式代码。
## 
## [param path]： 场景路径，必须在 [code]res://[/code] 下并以 [code].tscn[/code] 结尾。
## 
## [param output]： 输出形式，见 [enum Output]。
## 
## [param function_name]： 生成的构建函数名。留空时按场景文件名自动推导。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var result: Variant = EraTscnToEra.new().parse("res://tests/scenes/panel_test.tscn")
## if result.ok:
##     print(result.code)
## [/codeblock]
## 
## [color=yellow][i]⚠︎Warning： 场景里有映射表以外的节点时整份拒绝，不会返回半份代码。[/i][/color]
func parse(path: String, output: int = Output.BUILD_FUNCTION, function_name: String = "") -> Result:
	var result := Result.new()
	if function_name.is_empty():
		result.function_name = function_name_for(path)
	else:
		result.function_name = function_name
	if path.is_empty() or not path.ends_with(".tscn"):
		result.errors.append({"path": path, "type": "", "reason": "只支持 .tscn 场景"})
		return result
	var packed: PackedScene = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		result.errors.append({"path": path, "type": "", "reason": "场景加载失败，确认路径在 res:// 下并且已导入"})
		return result
	var root_node: Node = packed.instantiate()
	if root_node == null:
		result.errors.append({"path": path, "type": "", "reason": "场景实例化失败"})
		return result
	_collect_errors(root_node, root_node, result.errors)
	if not result.errors.is_empty():
		root_node.free()
		return result
	var state := {"next_id": 1}
	var expression := _build_expression(root_node, state)
	root_node.free()
	result.ok = true
	if output == Output.CHAIN_ONLY:
		result.code = _indent_tail(expression, 1)
	else:
		result.code = _wrap(expression, result.function_name)
	return result


func _wrap(expression: String, function_name: String) -> String:
	var lines := expression.split("\n")
	var out := PackedStringArray()
	out.append("## 由 .tscn 反向生成，函数名取自场景文件名。")
	out.append("func %s() -> Control:" % function_name)
	# 链式调用跨行时要包在括号里，GDScript 才允许行首的点接着上一行。
	out.append("\tvar builder = (")
	out.append("\t\t" + lines[0])
	for index in range(1, lines.size()):
		out.append("\t\t" + lines[index])
	out.append("\t)")
	out.append("\treturn builder.build()")
	return "\n".join(out) + "\n"


func _collect_errors(node: Node, root: Node, errors: Array[Dictionary]) -> void:
	if not MAPPING.is_supported(node):
		errors.append({
			"path": _node_path(node, root),
			"type": node.get_class(),
			"reason": MAPPING.reason_for(node),
		})
	for child in node.get_children():
		_collect_errors(child, root, errors)


func _node_path(node: Node, root: Node) -> String:
	var parts: Array[String] = []
	var current: Node = node
	while current != null:
		parts.push_front(str(current.name))
		if current == root:
			break
		current = current.get_parent()
	return "/".join(parts)


func _build_expression(node: Node, state: Dictionary) -> String:
	var factory := MAPPING.factory_for(node)
	var parts: Array[String] = []
	parts.append("Era.%s(%s)" % [factory, _factory_args(node, factory, state)])
	for call in _property_calls(node, factory):
		parts.append(call)
	for child in node.get_children():
		if not (child is Control):
			continue
		if factory == "tabs":
			# TabContainer 的孩子本身就是一个个页签，标题取孩子节点名。
			var page := ".child(Era.tab(\"%s\").child(" % _escape(str(child.name))
			parts.append(page + _indent_tail(_build_expression(child, state), 1) + "))")
			continue
		parts.append(".child(" + _indent_tail(_build_expression(child, state), 1) + ")")
	var text := parts[0]
	for index in range(1, parts.size()):
		text += "\n" + parts[index]
	return text


func _indent_tail(text: String, depth: int) -> String:
	var lines := text.split("\n")
	if lines.size() <= 1:
		return text
	var pad := INDENT.repeat(depth)
	var out := PackedStringArray([lines[0]])
	for index in range(1, lines.size()):
		out.append(pad + lines[index])
	return "\n".join(out)


func _factory_args(node: Node, factory: String, state: Dictionary) -> String:
	match factory:
		"margin":
			return "%d, %d, %d, %d" % [
				_theme_constant(node, "margin_left", 0),
				_theme_constant(node, "margin_top", 0),
				_theme_constant(node, "margin_right", 0),
				_theme_constant(node, "margin_bottom", 0),
			]
		"vbox", "hbox":
			return str(_theme_constant(node, "separation", 4))
		"grid":
			var columns: Variant = node.get("columns")
			return str(int(columns)) if columns != null else "1"
		"cell", "text":
			return "\"%s\"" % _escape(str(node.get("text")))
		"btn":
			var button_id := int(state["next_id"])
			state["next_id"] = button_id + 1
			var alignment: Variant = node.get("alignment")
			var align_name := _alignment_name(int(alignment)) if alignment != null else "LEFT"
			return "\"%s\", %d, HORIZONTAL_ALIGNMENT_%s, true" % [
				_escape(str(node.get("text"))),
				button_id,
				align_name,
			]
		"image":
			return _texture_arg(node)
		"rule":
			return "\"─\""
		_:
			return ""


func _property_calls(node: Node, factory: String) -> Array[String]:
	var calls: Array[String] = []
	var default_node: Node = _default_instance(node.get_class())
	var default_control: Control = default_node as Control
	var control: Control = node as Control
	if control == null:
		if default_node != null:
			default_node.free()
		return calls

	var base_h: int = control.size_flags_horizontal if default_control == null else default_control.size_flags_horizontal
	var base_v: int = control.size_flags_vertical if default_control == null else default_control.size_flags_vertical
	if FACTORY_FLAG_DEFAULTS.has(factory):
		var entry: Dictionary = FACTORY_FLAG_DEFAULTS[factory]
		if entry.has("h"):
			base_h = int(entry["h"])
		if entry.has("v"):
			base_v = int(entry["v"])
	if control.size_flags_horizontal != base_h:
		calls.append(".h_size(%d)" % control.size_flags_horizontal)
	if control.size_flags_vertical != base_v:
		calls.append(".v_size(%d)" % control.size_flags_vertical)
	if default_control == null or control.custom_minimum_size != default_control.custom_minimum_size:
		calls.append(".min_size(%s, %s)" % [_num(control.custom_minimum_size.x), _num(control.custom_minimum_size.y)])
	if default_control == null or control.custom_maximum_size != default_control.custom_maximum_size:
		calls.append(".max_size(%s, %s)" % [_num(control.custom_maximum_size.x), _num(control.custom_maximum_size.y)])
	if default_control == null or not _same_rect(
		control.anchor_left, control.anchor_top, control.anchor_right, control.anchor_bottom,
		default_control.anchor_left, default_control.anchor_top, default_control.anchor_right, default_control.anchor_bottom
	):
		calls.append(".anchors(%s, %s, %s, %s)" % [
			_num(control.anchor_left), _num(control.anchor_top), _num(control.anchor_right), _num(control.anchor_bottom)
		])
	if default_control == null or not _same_rect(
		control.offset_left, control.offset_top, control.offset_right, control.offset_bottom,
		default_control.offset_left, default_control.offset_top, default_control.offset_right, default_control.offset_bottom
	):
		calls.append(".offsets(%s, %s, %s, %s)" % [
			_num(control.offset_left), _num(control.offset_top), _num(control.offset_right), _num(control.offset_bottom)
		])
	# 只有文字格 builder 有 autowrap 链式方法，别的工厂不生成这个调用。
	if factory == "cell":
		var autowrap: Variant = node.get("autowrap_mode")
		if autowrap != null and default_node != null:
			var default_autowrap: Variant = default_node.get("autowrap_mode")
			if default_autowrap == null or int(autowrap) != int(default_autowrap):
				calls.append(".autowrap(%d)" % int(autowrap))
	if not control.visible:
		calls.append(".hide()")
	if default_node != null:
		default_node.free()
	return calls


func _same_rect(
	left: float, top: float, right: float, bottom: float,
	default_left: float, default_top: float, default_right: float, default_bottom: float
) -> bool:
	return (
		is_equal_approx(left, default_left)
		and is_equal_approx(top, default_top)
		and is_equal_approx(right, default_right)
		and is_equal_approx(bottom, default_bottom)
	)


func _default_instance(node_class: String) -> Node:
	if not ClassDB.can_instantiate(node_class):
		return null
	return ClassDB.instantiate(node_class) as Node


func _theme_constant(node: Node, key: String, fallback: int) -> int:
	if not (node is Control):
		return fallback
	var control: Control = node
	if control.has_theme_constant_override(key):
		return control.get_theme_constant(key)
	return fallback


func _texture_arg(node: Node) -> String:
	var texture: Texture2D = node.get("texture")
	if texture == null or texture.resource_path.is_empty():
		return "null"
	return "preload(\"%s\")" % texture.resource_path


func _alignment_name(value: int) -> String:
	match value:
		HORIZONTAL_ALIGNMENT_CENTER:
			return "CENTER"
		HORIZONTAL_ALIGNMENT_RIGHT:
			return "RIGHT"
		_:
			return "LEFT"


func _num(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return "%.1f" % value


func _escape(text: String) -> String:
	return text.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")


## 把场景路径推导成构建函数名，例如 res://a/panel_test.tscn -> build_panel_test。
## 
## [param path]： 场景路径。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var name: String = EraTscnToEra.function_name_for("res://tests/scenes/panel_test.tscn")
## [/codeblock]
static func function_name_for(path: String) -> String:
	return "build_" + _snake_case(path.get_file().get_basename())


## 场景文件名推导构建函数名，只留小写字母数字和下划线。
static func _snake_case(raw: String) -> String:
	var out := ""
	for index in raw.length():
		var ch := raw[index].to_lower()
		var is_alpha := ch >= "a" and ch <= "z"
		var is_digit := ch >= "0" and ch <= "9"
		if is_alpha or is_digit:
			out += ch
		elif not out.is_empty() and not out.ends_with("_"):
			out += "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	out = out.trim_suffix("_")
	if out.is_empty():
		return "scene"
	return out
