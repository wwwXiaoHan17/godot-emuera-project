class_name EraCharacterComponent
extends Resource
## 角色组件基类。
##
## 一个角色由单个或多个 [EraCharacterComponent] 组合而成。[br]
## 组件只管理自己的数据，不引用 Character、不直接打印、不连 UI。
##
## 数据变了发 [signal component_changed]，[br]
## 由内容脚本决定怎么显示，使用 Era 的“变更后重打印”方式。
##
## 存档口径统一“白名单 fields 轨”：[method to_fields] / [method apply_fields][br]
## 只处理 [constant FIELD_WHITELIST] 里的字段类型；容器值做深拷贝，含 Object 元素的[br]
## 容器整字段拒收。Object 深拷贝后仍是同一引用，会共享实例。跳过坏字段时 push_warning。

## 组件字段变化时发出。[param what] 是变化的字段名，例如 &"value"。
signal component_changed(what: StringName)

## 组件字段值变化时发出。这是事件链的源头，带前后值。[br]
## [param component] 是发件组件自身。[param field] 是字段名，例如 &"value"。
## [param old_value] / [param new_value] 是变更前后的值。[br]
## 由 [Character] 经 [CharacterBook] 逐层转发到 [GameModel.character_changed_event]。
##
## 命名说明：不叫 [code]changed[/code]，因为 [Resource] 基类已占用该信号名，重定义会报错。
signal field_changed(component: EraCharacterComponent, field: StringName, old_value: Variant, new_value: Variant)

## 允许进存档的字段类型；清单外的成员直接跳过。
const FIELD_WHITELIST := [
	TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME,
	TYPE_VECTOR2, TYPE_VECTOR2I, TYPE_VECTOR3, TYPE_COLOR, TYPE_RECT2,
	TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY,
	TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY,
	TYPE_ARRAY, TYPE_DICTIONARY,
]

## 组件的界面显示名，例如“生命”。不参与查找、替换或程序 ID。
@export var display_name: String = ""


## 返回组件的界面显示名，空串时回退到脚本类名。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 组件 := FlagTableComponent.new()
## var 名称 := 组件.get_display_name()
## [/codeblock]
func get_display_name() -> String:
	if not display_name.is_empty():
		return display_name
	var script: Script = get_script()
	if script != null and not script.get_global_name().is_empty():
		return script.get_global_name()
	return "EraCharacterComponent"


## 返回组件的类型身份，默认是自身脚本。
##
## 子类可以覆盖本方法让多个组件共用同一身份，替换时不会并存。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 组件 := FlagTableComponent.new()
## var 身份 := 组件.component_type()
## [/codeblock]
func component_type() -> Script:
	return get_script()


## 把脚本成员收成纯数据字典，只收 [constant FIELD_WHITELIST] 内的类型，容器做深拷贝。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 标记 := FlagTableComponent.new()
## 标记.set_flag(&"trust", 10)
## var 字段 := 标记.to_fields()
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 容器含 Object 元素时整字段跳过并 push_warning，嵌套的 Object 也算，[code]duplicate(true)[/code] 复制后仍是同一引用。[/i][/color]
func to_fields() -> Dictionary:
	var out := {}
	var script: Script = get_script()
	if script == null:
		return out
	for prop in script.get_script_property_list():
		if (int(prop.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var label := String(prop["name"])
		var value: Variant = get(label)
		if not FIELD_WHITELIST.has(typeof(value)):
			continue
		if value is Array or value is Dictionary:
			if _has_object_element(value):
				push_warning("%s.to_fields：字段「%s」的容器含 Object 元素（会共享引用），整字段跳过" % [_debug_name(), label])
				continue
			out[label] = value.duplicate(true)
		else:
			out[label] = value
	return out


## 把纯数据字典按白名单写回脚本成员，未知字段和类型不符的条目跳过。
##
## [param fields]： 字段名到值的字典，键可以是 String 或 StringName。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 标记 := FlagTableComponent.new()
## 标记.apply_fields({"display_name": "标记", "values": {&"trust": 10}})
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： typed 容器先预检元素类型，混入坏元素就整字段跳过并 push_warning，落值走 assign 或 merge 逐元素写入，因为整体 set 会静默丢弃。[/i][/color]
func apply_fields(fields: Dictionary) -> void:
	for field_name in fields:
		var label := String(field_name)
		var value: Variant = fields[field_name]
		if not FIELD_WHITELIST.has(typeof(value)):
			push_warning("%s.apply_fields：字段「%s」类型 %s 不在白名单，已跳过" % [_debug_name(), label, type_string(typeof(value))])
			continue
		var prop := _find_member(label)
		if prop.is_empty():
			push_warning("%s.apply_fields：未知字段「%s」，已跳过" % [_debug_name(), label])
			continue
		var declared := int(prop.get("type", TYPE_NIL))
		if declared != TYPE_NIL and typeof(value) != declared \
				and not (declared == TYPE_STRING_NAME and typeof(value) == TYPE_STRING):
			push_warning("%s.apply_fields：字段「%s」声明类型 %s，来值是 %s，已跳过" % [
				_debug_name(), label, type_string(declared), type_string(typeof(value))
			])
			continue
		if declared == TYPE_ARRAY and value is Array and _is_typed_container(prop):
			if not _elements_ok(value, String(prop.get("hint_string", ""))):
				push_warning("%s.apply_fields：字段「%s」的元素类型不符，已整字段跳过" % [_debug_name(), label])
				continue
			var target_array: Array = get(label)
			target_array.assign(value)
			continue
		if declared == TYPE_DICTIONARY and value is Dictionary and _is_typed_container(prop):
			var descriptors := String(prop.get("hint_string", "")).split(";")
			var key_descriptor := descriptors[0] if descriptors.size() > 0 else ""
			var value_descriptor := descriptors[1] if descriptors.size() > 1 else ""
			if not _entries_ok(value, key_descriptor, value_descriptor):
				push_warning("%s.apply_fields：字段「%s」的键/值类型不符，已整字段跳过" % [_debug_name(), label])
				continue
			var target_dict: Dictionary = get(label)
			target_dict.clear()
			target_dict.merge(value, true)
			continue
		if declared == TYPE_STRING_NAME and value is String:
			set(label, StringName(value))
		else:
			set(label, value)


## 按字段名写一个值，返回 [code]{ok: bool, reason: String}[/code]，供调试面板使用。
##
## [param field_name]： 字段名。
##
## [param value]： 新值，字段与类型规则和 [method apply_fields] 相同。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## var 生命 := 女儿.get_component(HealthComponent) as HealthComponent
## var 结果 := 生命.set_field_value(&"value", 50)
## if not bool(结果["ok"]):
##     push_warning(String(结果["reason"]))
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 写成功且值实际变化时会发 [signal field_changed]，事件链照常广播。[/i][/color]
##
## [color=red][i]✗Error: 类型不在白名单、字段不存在或声明类型不符时返回 [code]ok=false[/code]，原因在 [code]reason[/code]。[/i][/color]
func set_field_value(field_name: StringName, value: Variant) -> Dictionary:
	var label := String(field_name)
	if not FIELD_WHITELIST.has(typeof(value)):
		return {"ok": false, "reason": "类型 %s 不在白名单" % type_string(typeof(value))}
	var prop := _find_member(label)
	if prop.is_empty():
		return {"ok": false, "reason": "未知字段「%s」" % label}
	var declared := int(prop.get("type", TYPE_NIL))
	if declared != TYPE_NIL and typeof(value) != declared \
			and not (declared == TYPE_STRING_NAME and typeof(value) == TYPE_STRING):
		return {
			"ok": false,
			"reason": "字段「%s」声明类型 %s，来值是 %s" % [
				label, type_string(declared), type_string(typeof(value))
			],
		}
	var old_value: Variant = get(label)
	if declared == TYPE_ARRAY and value is Array and _is_typed_container(prop):
		if not _elements_ok(value, String(prop.get("hint_string", ""))):
			return {"ok": false, "reason": "字段「%s」元素类型不符" % label}
		var target_array: Array = get(label)
		target_array.assign(value)
	elif declared == TYPE_DICTIONARY and value is Dictionary and _is_typed_container(prop):
		var descriptors := String(prop.get("hint_string", "")).split(";")
		var key_descriptor := descriptors[0] if descriptors.size() > 0 else ""
		var value_descriptor := descriptors[1] if descriptors.size() > 1 else ""
		if not _entries_ok(value, key_descriptor, value_descriptor):
			return {"ok": false, "reason": "字段「%s」键/值类型不符" % label}
		var target_dict: Dictionary = get(label)
		target_dict.clear()
		target_dict.merge(value, true)
	elif declared == TYPE_STRING_NAME and value is String:
		set(label, StringName(value))
	else:
		set(label, value)
	var new_value: Variant = get(label)
	if new_value != old_value:
		_emit_changed(field_name, old_value, new_value)
	return {"ok": true, "reason": ""}


func _find_member(member: String) -> Dictionary:
	var script: Script = get_script()
	if script == null:
		return {}
	for prop in script.get_script_property_list():
		if String(prop.get("name")) == member \
				and (int(prop.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			return prop
	return {}


## 按类名取全局脚本类；不是全局脚本类时返回 null。
##
## 只在回填 typed 脚本类容器时走这条冷路径，例如 Array[RelationEntry]，不做缓存。[br]
## 本项目 4.8-dev7 对脚本级 static var 有静默崩溃嫌疑，避免使用。
func _global_class_script(class_name_: String) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if String(entry.get("class", "")) == class_name_:
			return load(String(entry.get("path", ""))) as Script
	return null


## 容器里是否有 Object 元素，嵌套也算。Object 经 duplicate 仍是同一引用，不能进存档。
func _has_object_element(value: Variant) -> bool:
	if value is Object:
		return true
	if value is Array:
		for element in value:
			if _has_object_element(element):
				return true
	if value is Dictionary:
		for key in value:
			if key is Object or _has_object_element(value[key]):
				return true
	return false


## 属性是否是 typed 容器，例如 Array[X] 或 Dictionary[K,V]。
##
## 判据是 hint_string 非空，例如 "21:" / "24/17:RelationEntry" / "21:;1:"。[br]
## 4.8-dev7 里 typed 容器的 hint 编号与 PROPERTY_HINT_ARRAY_TYPE 常量对不上，[br]
## 按常量判会漏；hint_string 只在 typed 时非空。
func _is_typed_container(prop: Dictionary) -> bool:
	return int(prop.get("type", TYPE_NIL)) in [TYPE_ARRAY, TYPE_DICTIONARY] \
			and String(prop.get("hint_string", "")) != ""


## typed 容器的元素描述符是否匹配元素值，例如 "21:"、"24/17:RelationEntry"。[br]
## String 与 StringName 互相视为可转换。assign/merge 落值时由引擎转换。
func _element_ok(element: Variant, descriptor: String) -> bool:
	var parts := descriptor.split(":")
	if parts.is_empty():
		return false
	var class_name_ := parts[1] if parts.size() > 1 else ""
	if class_name_ != "":
		if element == null:
			return true  # typed 容器允许空元素
		var script := _global_class_script(class_name_)
		if script != null:
			return is_instance_of(element, script)
		return element is Object and ClassDB.is_parent_class(element.get_class(), class_name_)
	var declared := int(parts[0])
	if element == null:
		return false  # 值类型的 typed 容器不留 null
	var actual := typeof(element)
	if actual == declared:
		return true
	if declared in [TYPE_STRING, TYPE_STRING_NAME] and actual in [TYPE_STRING, TYPE_STRING_NAME]:
		return true
	if declared == TYPE_FLOAT and actual == TYPE_INT:
		return true
	return false


## typed Array 的全部元素是否匹配元素描述符。
func _elements_ok(value: Array, descriptor: String) -> bool:
	for element in value:
		if not _element_ok(element, descriptor):
			return false
	return true


## typed Dictionary 的全部键/值是否匹配键/值描述符。
func _entries_ok(value: Dictionary, key_descriptor: String, value_descriptor: String) -> bool:
	for key in value:
		if not _element_ok(key, key_descriptor) or not _element_ok(value[key], value_descriptor):
			return false
	return true


## 警告里的组件名：脚本全局名，回退 resource_path。
func _debug_name() -> String:
	var script: Script = get_script()
	if script == null:
		return "EraCharacterComponent"
	if script.get_global_name() != "":
		return script.get_global_name()
	return script.resource_path if script.resource_path != "" else "EraCharacterComponent"


## 组件内部改完数据后调用。
##
## 不要在外面直接 emit，采用统一出口。
func _mark_changed(what: StringName) -> void:
	component_changed.emit(what)


## 组件字段值变化的统一出口。这是受保护方法，会发 [signal field_changed] 并带上前后值。
##
## 子类改值方法先存旧值、落新值，再调本方法；与 [method _mark_changed][br]
## 并行不悖。旧信号保留兼容，新信号走事件链。
func _emit_changed(field: StringName, old_value: Variant, new_value: Variant) -> void:
	field_changed.emit(self, field, old_value, new_value)


## 返回组件需要跨实例共享的静态资源引用，默认空字典。
##
## 这些引用不进 JSON，[method to_fields] 不会收，但 [method Character.spawn] 会复制到新实例。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## class PortraitComponent extends EraCharacterComponent:
##     var portrait: Texture2D
##     func to_static_refs() -> Dictionary:
##         return {"portrait": portrait}
## [/codeblock]
func to_static_refs() -> Dictionary:
	return {}


## 把 [method to_static_refs] 产出的引用装回组件，默认没有静态引用。
##
## [param _refs]： [method to_static_refs] 产出的字典。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## class PortraitComponent extends EraCharacterComponent:
##     var portrait: Texture2D
##     func apply_static_refs(refs: Dictionary) -> void:
##         portrait = refs.get("portrait") as Texture2D
## [/codeblock]
func apply_static_refs(_refs: Dictionary) -> void:
	pass


## 复制一个独立组件给 spawn 用，先复制白名单字段，再复制静态引用，子类可以覆盖它处理嵌套数据。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 原组件 := FlagTableComponent.new()
## 原组件.set_flag(&"trust", 10)
## var 副本 := 原组件.duplicate_for_spawn() as FlagTableComponent
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 脚本没有 [code]resource_path[/code] 时 push_warning 并返回 null，运行时拼的脚本和内部类都属于这种情况。[/i][/color]
##
## [color=red][i]✗Error: 缺脚本或脚本没有 [code]resource_path[/code] 时返回 null。[/i][/color]
func duplicate_for_spawn() -> EraCharacterComponent:
	var script: Script = get_script()
	if script == null or script.resource_path == "":
		push_warning("%s：脚本缺 resource_path，duplicate_for_spawn 返回 null" % _debug_name())
		return null
	var copy := script.new() as EraCharacterComponent
	if copy == null:
		return null
	copy.apply_fields(to_fields())
	copy.apply_static_refs(to_static_refs())
	return copy
