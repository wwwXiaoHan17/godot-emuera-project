class_name Character
extends Resource
## 角色宿主类。
##
## 角色 [Character] 由基础身份和可选组件 [EraCharacterComponent] 组成。[br]
## 基础身份包括 registry_str、名字和默认称呼。关系数据放在可选的 [RelationComponent] 里。[br]
## 组件是 Resource，不是 Node：文本 Era 没有每帧需求，Resource 可 Inspector 编辑、[br]
## 可存档、headless 可测。
##
## 原型 vs 实例：同一个 .tres 原型可以 [method spawn] 出多个运行时实例；[br]
## spawn 通过 [method EraCharacterComponent.duplicate_for_spawn] 重建组件，不依赖[br]
## [method Resource.duplicate] 的嵌套复制行为。

@export var registry_str: StringName = &""
@export var display_name: String = ""
## 默认称呼。别人没给你设称呼时使用。
@export var call_name: String = ""
## 组件列表。运行时只能经 [method add_component] / [method remove_component] 变更。[br]
## 直接改数组不会重建类型索引。.tres 原型可以在编辑器里预先装配。
@export var components: Array[EraCharacterComponent] = []
## 原型标记。它只是语义标记，spawn 出来的实例为 false。
@export var is_prototype := false


## 运行时类型索引，以 Script 身份为键、组件为值。懒构建，不导出。[br]
## 同时收录组件实际脚本和它的基类脚本，所以 get_component(HealthComponent) 能找到子类。
var _type_index: Dictionary[Script, EraCharacterComponent] = {}
var _index_dirty := true

## 组件字段值变化时转发。这是事件链的中段，由 [method add_component] 接上、[br]
## [method remove_component] 断开的组件 [signal EraCharacterComponent.field_changed] 汇聚而来，[br]
## 再由 [CharacterBook.character_changed] 继续向上转发到 GameModel。
signal component_changed(character: Character, component: EraCharacterComponent, field: StringName, old_value: Variant, new_value: Variant)

## 身份字段变化时发出，字段包括显示名和称呼。[br]
## 它由 [CharacterBook.character_changed] 同一条链转发，转发后载荷的 component 为 [code]null[/code]。
signal identity_changed(character: Character, field: StringName, old_value: String, new_value: String)


# ---------- 组件 ----------

## 给角色加一个组件，同类组件按 [method EraCharacterComponent.component_type] 替换旧的，返回加入的组件。
##
## [param component]： 要加入的组件实例。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := Character.new()
## 女儿.registry_str = &"daughter"
## var 关系 := RelationComponent.new()
## 关系.set_relation_to(&"player", 50)
## 女儿.add_component(关系)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 同类旧组件会被替换并断开事件连接，旧实例不再被角色持有。[/i][/color]
##
## [color=red][i]✗Error: 传入 null 或组件没有有效的类型身份时返回 null。[/i][/color]
func add_component(component: EraCharacterComponent) -> EraCharacterComponent:
	if component == null:
		return null
	_ensure_index()
	var identity: Script = component.component_type()
	if identity == null:
		return null
	var old: EraCharacterComponent = _type_index.get(identity, null)
	if old != null:
		components.erase(old)
		old.field_changed.disconnect(_on_component_changed)
	components.append(component)
	_wire_component(component)
	_rebuild_index()
	return component


## 按脚本类型找组件，支持继承，例如 [code]character.get_component(HealthComponent)[/code]。
##
## [param type]： 组件脚本类型，可以传基类。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## var 生命 := 女儿.get_component(HealthComponent) as HealthComponent
## [/codeblock]
##
## [color=red][i]✗Error: [param type] 为 null 或角色没装这个类型的组件时返回 null。[/i][/color]
func get_component(type: Script) -> EraCharacterComponent:
	if type == null:
		return null
	_ensure_index()
	return _type_index.get(type, null)

## 判断角色是否装有 [param type] 类型的组件。
##
## [param type]： 组件脚本类型，可以传基类。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## if 女儿.has_component(RelationComponent):
##     Era.show(Era.text("女儿有关系组件"))
## [/codeblock]
func has_component(type: Script) -> bool:
	return get_component(type) != null


## 取 [param type] 的现有组件，没有就新建一个装上去，供内容层免判空使用。
##
## [param type]： 组件脚本类型，必须是 [EraCharacterComponent] 的子类。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## var 标记 := 女儿.get_or_add(FlagTableComponent) as FlagTableComponent
## 标记.set_flag(&"trust", 5)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： [param type] 不是 [EraCharacterComponent] 子类时只 push_warning 并返回 null，不会装到角色上。[/i][/color]
##
## [color=red][i]✗Error: [param type] 为 null 或不是组件子类时返回 null。[/i][/color]
func get_or_add(type: Script) -> EraCharacterComponent:
	if type == null:
		return null
	var existing := get_component(type)
	if existing != null:
		return existing
	var component := type.new() as EraCharacterComponent
	if component == null:
		push_warning("Character.get_or_add：「%s」不是 EraCharacterComponent 子类，已忽略" % _script_name(type))
		return null
	return add_component(component)


## 按类型身份删除组件，没有这个组件时什么都不做。
##
## [param type]： 组件脚本类型，按 [method EraCharacterComponent.component_type] 匹配。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## 女儿.remove_component(RelationComponent)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 找不到组件时静默返回，不推警告也不发信号，调用前可先用 [method has_component] 判断。[/i][/color]
func remove_component(type: Script) -> void:
	if type == null:
		return
	_ensure_index()
	var component_item: EraCharacterComponent = _type_index.get(type, null)
	if component_item == null:
		return
	component_item.field_changed.disconnect(_on_component_changed)
	components.erase(component_item)
	_rebuild_index()


# ---------- 身份字段写方法 ----------

## 改角色的显示名，值实际变化时发 [signal identity_changed]。
##
## [param value]： 新的显示名。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## 女儿.set_display_name("阿丽丝")
## [/codeblock]
func set_display_name(value: String) -> void:
	if display_name == value:
		return
	var old_value := display_name
	display_name = value
	identity_changed.emit(self, &"display_name", old_value, value)


## 改角色的默认称呼，值实际变化时发 [signal identity_changed]。
##
## [param value]： 新的默认称呼。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## 女儿.set_callname("小丽丝")
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 这是角色自己的默认称呼，我对别人的定向称呼走 [method RelationComponent.set_callname_for]。[/i][/color]
func set_callname(value: String) -> void:
	if call_name == value:
		return
	var old_value := call_name
	call_name = value
	identity_changed.emit(self, &"call_name", old_value, value)


# ---------- 名字回退 ----------

## 返回显示时我对 [param other] 的称呼，依次尝试定向称呼、对方默认称呼、对方真名，最后回退到 [code]"-"[/code]。
##
## [param other]： 要称呼的角色。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 玩家 := EraApp.game_model.player()
## var 女儿 := EraApp.game_model.find_character(&"daughter")
## var 称呼 := 女儿.name_for(玩家)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： [param other] 为 null 时直接返回 [code]"-"[/code]，不会报错。[/i][/color]
func name_for(other: Character) -> String:
	if other == null:
		return "-"
	var relation_component := get_component(RelationComponent) as RelationComponent
	if relation_component != null:
		var custom := relation_component.callname_for(other.registry_str)
		if custom != "":
			return custom
	if other.call_name != "":
		return other.call_name
	if other.display_name != "":
		return other.display_name
	return "-"


# ---------- 原型 ----------

## 从原型复制一个运行时实例，组件与关系都是独立副本。
##
## [param new_id]： 新实例的角色 registry_str。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 原型 := preload("res://game/characters/character_resources/asuna_01.tres") as Character
## var 明日奈 := 原型.spawn(原型.registry_str)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 组件脚本缺 [code]resource_path[/code] 时该组件会被跳过并 push_warning，运行时拼的脚本和内部类都会这样。[/i][/color]
func spawn(new_id: StringName) -> Character:
	var instance := Character.new()
	instance.registry_str = new_id
	instance.display_name = display_name
	instance.call_name = call_name
	instance.is_prototype = false

	for component_item in components:
		if component_item == null:
			continue
		var copy := component_item.duplicate_for_spawn()
		if copy == null:
			push_warning("spawn：组件「%s」复制失败（脚本缺 resource_path），已跳过" % _script_name(component_item.get_script()))
			continue
		instance.add_component(copy)

	return instance


# ════════════════════════════════════════════════════════════════════════════════════════
# 内部
# ════════════════════════════════════════════════════════════════════════════════════════

func _ensure_index() -> void:
	if not _index_dirty:
		return
	_rebuild_index()


## 重建类型索引。identity 槽与基类槽统一采用“后者胜”，按数组顺序后写覆盖。
##
## 与 [method add_component] 的同类替换语义对齐。直接在编辑器里给 .tres 装配了同[br]
## identity 的多个组件时，索引、替换、spawn 投影都认定数组里靠后的那个生效，[br]
## 不再出现 identity 槽指后者、基类槽指前者的失配。
func _rebuild_index() -> void:
	_type_index.clear()
	for component_item in components:
		if component_item == null:
			continue
		# 收录实际脚本及基类，支持按基础类型查找子类；一律后写覆盖。
		var script: Script = component_item.get_script()
		while script != null:
			_type_index[script] = component_item
			script = script.get_base_script()
		# 类型身份可能与实际脚本不同（如子类继承基类身份），最后写保证后者胜。
		var identity: Script = component_item.component_type()
		if identity != null:
			_type_index[identity] = component_item
	_index_dirty = false


func _script_name(script: Script) -> String:
	if script == null:
		return "<无脚本>"
	if script.get_global_name() != "":
		return script.get_global_name()
	return script.resource_path if script.resource_path != "" else "<匿名脚本>"


# ---------- 组件变更事件链 ----------

## 把组件的 [signal EraCharacterComponent.field_changed] 接到本角色，重复连接有守卫。
func _wire_component(component: EraCharacterComponent) -> void:
	if component == null or component.field_changed.is_connected(_on_component_changed):
		return
	component.field_changed.connect(_on_component_changed)


## 组件字段值变化的汇聚点：补上发件角色后转发 [signal component_changed]。
func _on_component_changed(component: EraCharacterComponent, field: StringName, old_value: Variant, new_value: Variant) -> void:
	component_changed.emit(self, component, field, old_value, new_value)
