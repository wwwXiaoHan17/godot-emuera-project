class_name GameModel
extends AbstractModel
## GameModel, 游戏状态模型（QFramework Model 层）
##
## 原 [GameSnapshot] 的字段迁入这里（字段同名、语义不变）：天数 / 全局标记 / 角色表 / 主角 id。
## [GameSnapshot] Resource 降级为**存档快照类型**：[method to_snapshot] 取数、
## [method apply_snapshot] 回灌，JSON schema 零变化。
## [br][br]
## 每个写方法只发自己的强类型 EasyEvent（QF 07-07 写法），没有大字典 game_changed。
## 订阅方（面板联动等）只**标脏**、在下一次渲染循环消费新值，
## 绝不在挂起的 [code]await[/code] 里重入渲染。
## [member current_target] 是运行时交互字段，不进存档快照。

## QF 模型注册名（get_model / 调用点统一用常量，不写裸字符串）。
const NAME: String = "GameModel"

## 当前交互对象（对标 Emuera 的 TARGET）；运行时字段，不进存档快照。
var current_target: Character

## 游戏天数；从 1 开始，随存档往返。
var day: int = 1

## 全局非角色变量容器（对标 Emuera 的 FLAG）：键为英文变量名，值为整数。
## 角色侧标记用 [FlagTableComponent]，不放在这里。
var flags: Dictionary[StringName, int] = {}

## 多角色：角色表（id → Character）；所有角色数据都从这里取。
var character_book: CharacterBook = CharacterBook.new()

## 玩家主角 id。跟随 [member character_book] 的主角绑定
## （[method set_character_book] / [method apply_snapshot] 时同步刷新）。
var protagonist_id: StringName = &"player"

## 天数变化：载荷 [code]int[/code]。
var day_changed: EasyEvent = EasyEvent.new()

## 全局标记变化：载荷 [code]Dictionary[/code]（[code]{key, value}[/code] / [code]{key, removed=true}[/code]）。
var flags_changed: EasyEvent = EasyEvent.new()

## 整表挂载角色簿：载荷 [code]CharacterBook[/code]。
var character_book_changed: EasyEvent = EasyEvent.new()

## 读档回灌：载荷 [code]GameSnapshot[/code]。
var snapshot_applied: EasyEvent = EasyEvent.new()

## 当前交互对象变化：载荷 [code]Character[/code]（可为 null）。
var target_changed: EasyEvent = EasyEvent.new()

## 主角改绑：载荷 [code]StringName[/code]。
var protagonist_changed: EasyEvent = EasyEvent.new()

## 角色组件字段值变更广播（R2 事件链终点，独立事件、不混用）：
## 订阅当前 [member character_book].character_changed 后触发，载荷
## [code]{character_id, component, field, old, new}[/code]。
## [method set_character_book] / [method apply_snapshot] 换书时重订新书。
var character_changed_event: EasyEvent = EasyEvent.new()


func get_model_name() -> String:
	return NAME


func init() -> void:
	_bind_book()


## 设置天数，发 [member day_changed]（载荷新天数）。
func set_day(value: int) -> void:
	day = value
	day_changed.trigger(day)


## 天数前进 [param count] 天（默认 1）；广播同 [method set_day]。
func add_day(count: int = 1) -> void:
	set_day(day + count)


## 写一个全局标记，发 [member flags_changed]（载荷 [code]{key, value}[/code]）。
func set_flag(key: StringName, value: int) -> void:
	flags[key] = value
	flags_changed.trigger({"key": key, "value": value})


## 删除一个全局标记，发 [member flags_changed]（载荷 [code]{key, removed=true}[/code]）。
func remove_flag(key: StringName) -> void:
	flags.erase(key)
	flags_changed.trigger({"key": key, "removed": true})


## 整表挂载角色簿（引擎装配 / 读档入口），同步主角 id，发 [member character_book_changed]。
## 传 [code]null[/code] 忽略。换书时把角色簿信号重订到新书；主角变了再发 [member protagonist_changed]。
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


## 存档快照：字段同名填回 [GameSnapshot]（GameSnapshot 零新增字段；主角 id 随角色簿走）。
## [member flags] 存副本，快照与模型互不影响；[member character_book] 存引用。
func to_snapshot() -> GameSnapshot:
	var snapshot: GameSnapshot = GameSnapshot.new()
	snapshot.day = day
	snapshot.flags = flags.duplicate()
	snapshot.character_book = character_book
	return snapshot


## 读档回灌：从快照恢复全部字段（flags 为模型自有副本），发 [member snapshot_applied] 让订阅方整屏刷新。
## 传 [code]null[/code] 忽略。换书时重订角色簿信号；主角变了发 [member protagonist_changed]；
## [member current_target] 是运行时字段，读档后清空（不残留旧角色簿里的对象）。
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


## 当前主角：按角色簿的 [code]protagonist_id[/code] 实时取（真源是角色簿；查无此人返回 null）。
## [member protagonist_id] 是镜像字段，随角色簿的 [signal CharacterBook.protagonist_changed] 同步。
func player() -> Character:
	if character_book == null:
		return null
	return character_book.find(character_book.protagonist_id)


## 改绑主角：写到角色簿真源（发 [signal CharacterBook.protagonist_changed]），
## 模型的 [member protagonist_id] 镜像随之同步。角色不存在时角色簿会警告并保持原值。
func set_protagonist(id: StringName) -> void:
	if character_book == null:
		push_warning("GameModel.set_protagonist：角色簿为空")
		return
	character_book.set_protagonist(id)


## 按 id 查角色；查无此人 / 角色簿为空返回 null。
func find_character(id: StringName) -> Character:
	if character_book == null:
		return null
	return character_book.find(id)


## 设置当前交互对象（对标 Emuera 的 TARGET），发 [member target_changed]（载荷是角色，可为 null）。
func set_target(character: Character) -> void:
	current_target = character
	target_changed.trigger(current_target)


# ---------- 组件变更事件链 ----------

## 角色簿改绑主角 → 同步模型镜像字段并发 [member protagonist_changed]（内容侧统一用 [method set_protagonist] 写）。
func _on_book_protagonist_changed(_old_id: StringName, new_id: StringName) -> void:
	protagonist_id = new_id
	protagonist_changed.trigger(new_id)

## 把当前角色簿的 [signal CharacterBook.character_changed] 接到本模型（重复连接有守卫）。
func _bind_book() -> void:
	if character_book == null:
		return
	if not character_book.character_changed.is_connected(_on_book_character_changed):
		character_book.character_changed.connect(_on_book_character_changed)
	if not character_book.protagonist_changed.is_connected(_on_book_protagonist_changed):
		character_book.protagonist_changed.connect(_on_book_protagonist_changed)


## 换书前断开旧书的转发连接（没接上时是空操作）。
func _unbind_book() -> void:
	if character_book == null:
		return
	if character_book.character_changed.is_connected(_on_book_character_changed):
		character_book.character_changed.disconnect(_on_book_character_changed)
	if character_book.protagonist_changed.is_connected(_on_book_protagonist_changed):
		character_book.protagonist_changed.disconnect(_on_book_protagonist_changed)


## 角色组件字段值变化 → [member character_changed_event] 的载荷组装。
func _on_book_character_changed(character: Character, component: CharacterComponent, field: StringName, old_value: Variant, new_value: Variant) -> void:
	character_changed_event.trigger({
		"character_id": character.id,
		"component": component,
		"field": field,
		"old": old_value,
		"new": new_value,
	})
