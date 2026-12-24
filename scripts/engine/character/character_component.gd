class_name CharacterComponent
extends Resource
## 角色组件基类。
##
## 组件只保存自己的数据，通过 [signal field_changed] 通知数值变化。[br]
## 存档只读写基础类型和不含对象引用的容器，使用 [method to_fields] 与 [method apply_fields]。

## 组件字段实际变化时发出，[param field] 是字段名。
signal field_changed(field: StringName)

## 组件在界面上的显示名。
@export var display_name: String = ""


## 取界面显示名，未填写时回退到脚本类名。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(HealthComponent.new().get_display_name())
## [/codeblock]
func get_display_name() -> String:
	if not display_name.is_empty():
		return display_name
	var script: Script = get_script()
	if script != null and not script.get_global_name().is_empty():
		return script.get_global_name()
	return "CharacterComponent"


## 返回组件的类型身份，默认是自身脚本。子类可覆盖让同类共用同一身份。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(HealthComponent.new().get_component_type())
## [/codeblock]
func get_component_type() -> Script:
	return get_script()


## 导出纯数据字段字典，跳过对象引用和含对象元素的容器。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(HealthComponent.new().to_fields())
## [/codeblock]
func to_fields() -> Dictionary:
	var out := {}
	for prop in get_property_list():
		if (int(prop.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var label := String(prop["name"])
		var value: Variant = get(label)
		if _is_plain_value(value):
			out[label] = value.duplicate(true) if value is Array or value is Dictionary else value
	return out


## 写回字段字典，未识别字段和类型不符的条目直接跳过。
##
## [param fields]： 字段名到值的字典。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## HealthComponent.new().apply_fields({"value": 50})
## [/codeblock]
func apply_fields(fields: Dictionary) -> void:
	for key in fields:
		var label := String(key)
		var prop := _find_member(label)
		if prop.is_empty():
			continue
		var value: Variant = fields[key]
		var declared := int(prop.get("type", TYPE_NIL))
		if declared == TYPE_ARRAY and value is Array:
			var target: Array = get(label)
			target.assign(value)
		elif declared == TYPE_DICTIONARY and value is Dictionary:
			var target_dict: Dictionary = get(label)
			target_dict.clear()
			target_dict.merge(value, true)
		elif declared == TYPE_STRING_NAME and value is String:
			set(label, StringName(value))
		elif declared == TYPE_INT and value is float:
			set(label, int(value))
		elif declared != TYPE_NIL and typeof(value) == declared:
			set(label, value)


## 复制一个独立组件供新角色实例使用。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(HealthComponent.new().duplicate_for_spawn())
## [/codeblock]
func duplicate_for_spawn() -> CharacterComponent:
	var script: Script = get_script()
	if script == null:
		return null
	var copy := script.new() as CharacterComponent
	if copy == null:
		return null
	copy.apply_fields(to_fields())
	return copy


## 子类在字段值实际变化后调用，统一发出 [signal field_changed]。
##
## [param field]： 发生变化的字段名。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## _notify(&"value")
## [/codeblock]
func _notify(field: StringName) -> void:
	field_changed.emit(field)


func _find_member(member: String) -> Dictionary:
	for prop in get_property_list():
		if String(prop.get("name", "")) == member \
				and (int(prop.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			return prop
	return {}


func _is_plain_value(value: Variant) -> bool:
	if value is Object or value == null:
		return false
	if value is Array:
		for item in value:
			if not _is_plain_value(item):
				return false
		return true
	if value is Dictionary:
		for key in value:
			if not _is_plain_value(key) or not _is_plain_value(value[key]):
				return false
		return true
	return true
