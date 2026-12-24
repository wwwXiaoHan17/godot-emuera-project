class_name CharacterTable
extends Resource
## 运行时角色表。
##
## 保存当前对局里已登场的角色实例和主角编号，按角色编号 [member Character.id] 查找。[br]
## 静态原型名册请用 [CharacterRoster]，原型复制实例用 [method Character.spawn]。

signal protagonist_changed(new_id: StringName)

@export var characters: Array[Character] = []
@export var protagonist_id: StringName = &"player"


## 加入角色，同编号旧角色会被替换。
##
## [param character]： 要加入的角色。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## table.add(daughter)
## [/codeblock]
func add(character: Character) -> Character:
	if character == null:
		return null
	remove(character.id)
	characters.append(character)
	return character


## 按编号移除角色并返回它，找不到时返回 null。
##
## [param id]： 角色编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## table.remove(&"daughter")
## [/codeblock]
func remove(id: StringName) -> Character:
	for index in characters.size():
		var character := characters[index]
		if character != null and character.id == id:
			characters.remove_at(index)
			return character
	return null


## 按编号查找角色，查无返回 null。
##
## [param id]： 角色编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(table.find(&"daughter"))
## [/codeblock]
func find(id: StringName) -> Character:
	for character in characters:
		if character != null and character.id == id:
			return character
	return null


## 改绑主角，角色存在时才生效。
##
## [param id]： 新主角的角色编号。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## table.set_protagonist(&"player")
## [/codeblock]
func set_protagonist(id: StringName) -> void:
	if find(id) == null:
		push_warning("CharacterTable.set_protagonist：角色「%s」不存在" % id)
		return
	if protagonist_id == id:
		return
	protagonist_id = id
	protagonist_changed.emit(id)
