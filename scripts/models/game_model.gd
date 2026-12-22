class_name GameModel
extends AbstractModel
## 游戏状态模型。
##
## 属于 QFramework Model 层。
##
## 原 [GameSnapshot] 的字段迁入这里，字段同名、语义不变。字段包括天数、全局标记、角色表和主角 id。[br]
## [GameSnapshot] Resource 降级为 [b]存档快照类型[/b]：[method to_snapshot] 取数，[br]
## [method apply_snapshot] 回灌。JSON schema 只增不改，新字段有默认值，旧档可以载入。
##
## 每个写方法只发自己的强类型 EasyEvent，遵循 QFramework 的写法，没有整模型大字典事件。[br]
## 订阅方只 [b]标脏[/b]，例如面板联动，在下一次渲染循环消费新值，[br]
## 绝不在挂起的 [code]await[/code] 里重入渲染。[br]
## [member current_target] 是运行时交互字段，不进存档快照。

## QF 模型注册名。get_model 和调用点统一用常量，不写裸字符串。
const NAME: String = "GameModel"

## 当前交互对象，对标 Emuera 的 TARGET。运行时字段，不进存档快照。
var current_target: Character

## 游戏天数。从 1 开始，随存档往返。
var day: int = 1

## 全局非角色变量容器，对标 Emuera 的 FLAG。键为英文变量名，值为整数。[br]
## 角色侧标记用 [FlagTableComponent]，不放在这里。
var flags: Dictionary[StringName, int] = {}

## 多角色：角色表以 id 为键，值为 Character。所有角色数据都从这里取。
var character_book: CharacterBook = CharacterBook.new()

## 玩家主角 id。跟随 [member character_book] 的主角绑定[br]
## [method set_character_book] / [method apply_snapshot] 时同步刷新。
var protagonist_id: StringName = &"player"

## 天数变化：载荷 [code]int[/code]。
var day_changed: EasyEvent = EasyEvent.new()

## 全局标记变化：载荷是 [code]Dictionary[/code]，内容为 [code]{key, value}[/code] 或 [code]{key, removed=true}[/code]。
var flags_changed: EasyEvent = EasyEvent.new()

## 整表挂载角色簿：载荷 [code]CharacterBook[/code]。
var character_book_changed: EasyEvent = EasyEvent.new()

## 读档回灌：载荷 [code]GameSnapshot[/code]。
var snapshot_applied: EasyEvent = EasyEvent.new()

## 当前交互对象变化：载荷 [code]Character[/code]，可为 null。
var target_changed: EasyEvent = EasyEvent.new()

## 主角改绑：载荷 [code]StringName[/code]。
var protagonist_changed: EasyEvent = EasyEvent.new()

## 角色组件字段值变更广播。这是事件链的终点，使用独立事件，不混用。[br]
## 订阅当前 [member character_book].character_changed 后触发，载荷[br]
## [code]{character_id, component, field, old, new}[/code]。[br]
## [method set_character_book] / [method apply_snapshot] 换书时重订新书。
var character_changed_event: EasyEvent = EasyEvent.new()


## 取 QFramework 模型注册名。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var model_name := EraApp.game_model.get_model_name()
## [/codeblock]
func get_model_name() -> String:
	return NAME


## QFramework 模型初始化。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## # 由 QF 架构在注册模型时自动调用，不需要手动调。
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 重复调用会重复连接角色簿信号，通常只由框架调用一次。[/i][/color]
func init() -> void:
	_bind_book()


## 设置天数，发 [member day_changed]，载荷是新天数。
##
## [param value]： 新的天数。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.game_model.set_day(3)
## [/codeblock]
func set_day(value: int) -> void:
	day = value
	day_changed.trigger(day)


## 天数前进若干天。
##
## [param count]： 前进的天数，默认 1。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.game_model.add_day()
## EraApp.game_model.add_day(7)
## [/codeblock]
##
## 广播方式与 [method set_day] 相同。
func add_day(count: int = 1) -> void:
	set_day(day + count)


## 写一个全局标记，发 [member flags_changed]。
##
## [param key]： 标记名，英文。
##
## [param value]： 整数值。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.game_model.set_flag(&"quest_started", 1)
## [/codeblock]
##
## 载荷是 [code]{key, value}[/code]。
func set_flag(key: StringName, value: int) -> void:
	flags[key] = value
	flags_changed.trigger({"key": key, "value": value})


## 删除一个全局标记，发 [member flags_changed]。
##
## [param key]： 要删除的标记名。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.game_model.remove_flag(&"quest_started")
## [/codeblock]
##
## 载荷是 [code]{key, removed=true}[/code]。
func remove_flag(key: StringName) -> void:
	flags.erase(key)
	flags_changed.trigger({"key": key, "removed": true})


## 整表挂载角色簿，这是引擎装配和读档入口。
##
## [param book]： 要挂载的角色簿。传 [code]null[/code] 会被忽略。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var book := CharacterBook.new()
## EraApp.game_model.set_character_book(book)
## [/codeblock]
##
## 同步主角 id，发 [member character_book_changed]。换书时把角色簿信号重订到新书；[br]
## 主角变了再发 [member protagonist_changed]。
func set_character_book(book: CharacterBook) -> void:
	if book == null:
		return
	_unbind_book()
	var old_protagonist := protagonist_id
	character_book = book
	protagonist_id = book.protagonist_id
	_bind_book()
	if protagonist_id != old_protagonist:
		protagonist_changed.trigger(protagonist_id)
	character_book_changed.trigger(character_book)


## 存档快照：字段同名填回 [GameSnapshot]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var snapshot := EraApp.game_model.to_snapshot()
## [/codeblock]
##
## GameSnapshot 没有新增字段，主角 id 随角色簿走。[br]
## [member flags] 存副本，快照与模型互不影响。[member character_book] 存引用。
func to_snapshot() -> GameSnapshot:
	var snapshot: GameSnapshot = GameSnapshot.new()
	snapshot.day = day
	snapshot.flags = flags.duplicate()
	snapshot.character_book = character_book
	return snapshot


## 读档回灌：从快照恢复全部字段。
##
## [param snapshot]： 要回灌的快照。传 [code]null[/code] 会被忽略。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var loaded: Dictionary = EraApp.save_utility.load_into_model(1, EraApp.game_model)
## EraApp.game_model.apply_snapshot(loaded.state)
## [/codeblock]
##
## flags 是模型自有副本。发 [member snapshot_applied] 让订阅方整屏刷新。[br]
## 换书时重订角色簿信号；主角变了发 [member protagonist_changed]。[br]
## [member current_target] 是运行时字段，读档后清空，不残留旧角色簿里的对象。
func apply_snapshot(snapshot: GameSnapshot) -> void:
	if snapshot == null:
		return
	var had_target := current_target != null
	current_target = null
	if had_target:
		target_changed.trigger(null)
	day = snapshot.day
	flags = snapshot.flags.duplicate()
	_unbind_book()
	var old_protagonist := protagonist_id
	character_book = snapshot.character_book
	protagonist_id = snapshot.character_book.protagonist_id
	_bind_book()
	if protagonist_id != old_protagonist:
		protagonist_changed.trigger(protagonist_id)
	snapshot_applied.trigger(snapshot)


## 取当前主角，按角色簿的 [code]protagonist_id[/code] 实时查。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var player := EraApp.game_model.player()
## if player != null:
##     Era.show(Era.text(player.display_name))
## [/codeblock]
##
## 真源是角色簿，查无此人返回 null。[br]
## [member protagonist_id] 是镜像字段，随角色簿的 [signal CharacterBook.protagonist_changed] 同步。
func player() -> Character:
	if character_book == null:
		return null
	return character_book.find(character_book.protagonist_id)


## 改绑主角。
##
## [param id]： 新主角的角色 id。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.game_model.set_protagonist(&"daughter")
## [/codeblock]
##
## 写到角色簿真源，并发出 [signal CharacterBook.protagonist_changed]。[br]
## 模型的 [member protagonist_id] 镜像随之同步。角色不存在时角色簿会警告并保持原值。
##
## [color=yellow][i]⚠︎Warning： 角色簿为空时只 push_warning，不会改绑。[/i][/color]
func set_protagonist(id: StringName) -> void:
	if character_book == null:
		push_warning("GameModel.set_protagonist：角色簿为空")
		return
	character_book.set_protagonist(id)


## 按 id 查角色。
##
## [param character_id]： 角色 id。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var daughter := EraApp.game_model.find_character(&"daughter")
## [/codeblock]
##
## 查无此人或角色簿为空时返回 null。
func find_character(character_id: StringName) -> Character:
	if character_book == null:
		return null
		
	return character_book.find(character_id)


## 设置当前交互对象，对标 Emuera 的 TARGET。
##
## [param character]： 新的交互对象，可以为 null。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraApp.game_model.set_target(daughter)
## EraApp.game_model.set_target(null)
## [/codeblock]
##
## 发 [member target_changed]，载荷是角色，可为 null。
func set_target(character: Character) -> void:
	current_target = character
	target_changed.trigger(current_target)


# ---------- 组件变更事件链 ----------

## 角色簿改绑主角后，同步模型镜像字段并发 [member protagonist_changed]。内容侧统一用 [method set_protagonist] 写。
func _on_book_protagonist_changed(_old_id: StringName, new_id: StringName) -> void:
	protagonist_id = new_id
	protagonist_changed.trigger(new_id)

## 把当前角色簿的 [signal CharacterBook.character_changed] 接到本模型，重复连接有守卫。
func _bind_book() -> void:
	if character_book == null:
		return
	if not character_book.character_changed.is_connected(_on_book_character_changed):
		character_book.character_changed.connect(_on_book_character_changed)
	if not character_book.protagonist_changed.is_connected(_on_book_protagonist_changed):
		character_book.protagonist_changed.connect(_on_book_protagonist_changed)


## 换书前断开旧书的转发连接。没接上时是空操作。
func _unbind_book() -> void:
	if character_book == null:
		return
	if character_book.character_changed.is_connected(_on_book_character_changed):
		character_book.character_changed.disconnect(_on_book_character_changed)
	if character_book.protagonist_changed.is_connected(_on_book_protagonist_changed):
		character_book.protagonist_changed.disconnect(_on_book_protagonist_changed)


## 角色组件字段值变化时，组装 [member character_changed_event] 的载荷。
func _on_book_character_changed(character: Character, component: EraCharacterComponent, field: StringName, old_value: Variant, new_value: Variant) -> void:
	character_changed_event.trigger({
		"character_id": character.registry_str,
		"component": component,
		"field": field,
		"old": old_value,
		"new": new_value,
	})
