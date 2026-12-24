class_name Character
extends Resource
## 角色宿主类。
##
## 角色由基础身份和可选组件 [CharacterComponent] 组成。[br]
## 原型可以通过 [method spawn] 复制出独立的运行时实例。

@export var id: StringName = &""
@export var display_name: String = ""
@export var call_name: String = ""
@export var components: Array[CharacterComponent] = []


## 添加组件，同类身份的旧组件会被替换，返回加入的组件。
##
## [param component]： 要加入的组件实例。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## character.add_component(HealthComponent.new())
## [/codeblock]
func add_component(component: CharacterComponent) -> CharacterComponent:
	if component == null:
		return null
	var identity: Script = component.get_component_type()
	for index in components.size():
		var existing := components[index]
		if existing != null and existing.get_component_type() == identity:
			components[index] = component
			return component
	components.append(component)
	return component


## 按类型查找组件，支持传入基类类型查找子类组件。
##
## [param type]： 组件脚本类型。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var life := character.get_component(HealthComponent) as HealthComponent
## [/codeblock]
func get_component(type: Script) -> CharacterComponent:
	if type == null:
		return null
	for component_item in components:
		if component_item != null and is_instance_of(component_item, type):
			return component_item
	return null


## 判断角色是否装有指定类型的组件。
##
## [param type]： 组件脚本类型。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(character.has_component(HealthComponent))
## [/codeblock]
func has_component(type: Script) -> bool:
	return get_component(type) != null


## 取指定类型的现有组件，没有就新建一个装上。
##
## [param type]： 必须是 CharacterComponent 子类的脚本。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var flags := character.get_or_add(CharacterFlagComponent) as CharacterFlagComponent
## [/codeblock] 
func get_or_add(type: Script) -> CharacterComponent:
	var existing := get_component(type)
	if existing != null:
		return existing
	if type == null or not type.can_instantiate():
		return null
	var instance: Variant = type.new()
	if not (instance is CharacterComponent):
		push_warning("Character.get_or_add：目标脚本不是 CharacterComponent 子类")
		return null
	return add_component(instance)


## 移除指定类型的组件。
##
## [param type]： 组件脚本类型。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## character.remove_component(RelationComponent)
## [/codeblock]
func remove_component(type: Script) -> void:
	var existing := get_component(type)
	if existing != null:
		components.erase(existing)


## 修改显示名。
##
## [param value]： 新的显示名。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## character.set_display_name("阿丽丝")
## [/codeblock]
func set_display_name(value: String) -> void:
	display_name = value


## 修改默认称呼。
##
## [param value]： 新的默认称呼。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## character.set_call_name("小丽丝")
## [/codeblock]
func set_call_name(value: String) -> void:
	call_name = value


## 返回本角色对 [param other] 的称呼，依次回退定向称呼、对方默认称呼、对方真名和横线。
##
## [param other]： 要称呼的角色。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(daughter.get_name_for(player))
## [/codeblock]
func get_name_for(other: Character) -> String:
	if other == null:
		return "-"
	var relation := get_component(RelationComponent) as RelationComponent
	if relation != null:
		var custom := relation.get_call_name(other.id)
		if custom != "":
			return custom
	if other.call_name != "":
		return other.call_name
	if other.display_name != "":
		return other.display_name
	return "-"


## 从当前原型复制一个独立的运行时角色实例。
##
## [param new_id]： 新实例的角色编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var instance := prototype.spawn(&"asuna_01")
## [/codeblock]
func spawn(new_id: StringName) -> Character:
	var instance := Character.new()
	instance.id = new_id
	instance.display_name = display_name
	instance.call_name = call_name
	for component_item in components:
		if component_item == null:
			continue
		var copy := component_item.duplicate_for_spawn()
		if copy != null:
			instance.add_component(copy)
	return instance
